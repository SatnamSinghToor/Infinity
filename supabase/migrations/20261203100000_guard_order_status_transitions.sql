-- Who may move an order to which status.
--
-- p_orders_update lets the customer, the seller and the rider UPDATE an
-- order row they are party to, and protect_order_money stops them touching
-- the amounts. Nothing stopped a customer from writing status = 'delivered'
-- on a COD order they never paid for, or 'cancelled' on one that was already
-- out with a rider, or from pointing delivery_id at anyone. This trigger
-- closes that: each role gets exactly the transitions the app offers it.
--
--   customer : pending | confirmed            -> cancelled
--   seller   : pending -> confirmed -> preparing -> ready_for_pickup,
--              and -> cancelled while not yet out for delivery
--   rider    : ready_for_pickup -> out_for_delivery (own run, or claiming an
--              unclaimed one by setting delivery_id to themselves)
--              out_for_delivery -> delivered (guard_delivery_completion still
--              requires the proof code + photo on top of this)
--   admin / service role / server functions : anything
--
-- Also: only a rider may change delivery_id, and only to claim an unclaimed
-- run or to release their own; seller_id, store_id and customer_id never
-- change through the API.
--
-- Only DIRECT writes through the API are judged. The server-side functions
-- (place_order, cancel_order, assign_nearest_delivery_partner, claim_orders,
-- complete_delivery_with_proof, release_run, ...) are SECURITY DEFINER, so
-- inside them current_user is the function owner rather than `authenticated`;
-- they pass straight through, as does anything that sets
-- `duggu.server_side = on` (protect_order_money's escape hatch). This is why
-- the trigger function itself is SECURITY INVOKER: it must see the caller's
-- role, not its own.

create or replace function public.guard_order_status()
returns trigger
language plpgsql
security invoker
set search_path = public, pg_temp
as $$
declare
  me uuid := auth.uid();
  v_is_customer boolean;
  v_is_seller   boolean;
  v_is_rider    boolean;
  v_claiming    boolean;
  v_allowed     boolean := false;
begin
  if current_setting('duggu.server_side', true) = 'on' then
    return new;
  end if;
  -- Not a direct API write: a SECURITY DEFINER function, the service role,
  -- cron, or a trigger chain started by one of those.
  if current_user not in ('authenticated', 'anon') then
    return new;
  end if;
  if me is null or public.is_admin() then
    return new;
  end if;

  -- Identity columns are never changed through the API.
  if new.customer_id is distinct from old.customer_id
     or new.seller_id is distinct from old.seller_id
     or new.store_id is distinct from old.store_id then
    raise exception 'ORDER_OWNER_LOCKED' using errcode = '42501';
  end if;

  v_is_customer := (old.customer_id = me);
  v_is_seller   := (old.seller_id = me) or public.is_store_owner(old.store_id);
  v_is_rider    := public.is_delivery_partner();
  v_claiming    := v_is_rider
                   and old.delivery_id is null
                   and new.delivery_id = me
                   and old.status = 'ready_for_pickup';

  -- delivery_id: a rider may claim an unclaimed run or drop their own
  -- (before it is out the door). Nobody else touches it.
  if new.delivery_id is distinct from old.delivery_id then
    if not (v_claiming
            or (v_is_rider and old.delivery_id = me and new.delivery_id is null
                and old.status = 'ready_for_pickup')) then
      raise exception 'DELIVERY_ASSIGNMENT_LOCKED' using errcode = '42501';
    end if;
  end if;

  if new.status is not distinct from old.status then
    return new;
  end if;

  if v_is_customer
     and old.status in ('pending', 'confirmed')
     and new.status = 'cancelled' then
    v_allowed := true;
  end if;

  if v_is_seller and (
       (old.status = 'pending'   and new.status in ('confirmed', 'cancelled'))
    or (old.status = 'confirmed' and new.status in ('preparing', 'cancelled'))
    or (old.status = 'preparing' and new.status in ('ready_for_pickup', 'cancelled'))
    or (old.status = 'ready_for_pickup' and new.status = 'cancelled')
  ) then
    v_allowed := true;
  end if;

  if v_is_rider and (
       (old.status = 'ready_for_pickup' and new.status = 'out_for_delivery'
        and (old.delivery_id = me or v_claiming))
    or (old.status = 'out_for_delivery' and new.status = 'delivered'
        and old.delivery_id = me)
  ) then
    v_allowed := true;
  end if;

  if not v_allowed then
    raise exception 'ORDER_STATUS_NOT_ALLOWED:% -> %', old.status, new.status
      using errcode = '42501';
  end if;

  return new;
end;
$$;

revoke all on function public.guard_order_status() from public, anon, authenticated;

drop trigger if exists trg_guard_order_status on public.orders;
drop trigger if exists aaa_trg_guard_order_status on public.orders;
-- "aaa_" so it fires before the notification / settlement / loyalty triggers
-- on the same table (Postgres runs same-event triggers in name order): a
-- refused transition must not have already produced a "Delivered" card.
create trigger aaa_trg_guard_order_status
  before update on public.orders
  for each row execute function public.guard_order_status();
