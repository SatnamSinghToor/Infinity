-- Bring the chain's protect_order_money() up to the body that is live.
--
-- 20260920134834 is what the ledger says ran, but the function was later
-- edited in place on the project (when tips and the wallet-reversal
-- functions arrived) and that edit was never written down. A fresh database
-- built from the chain therefore let a customer change the tip on their own
-- order after placing it, and the server-side reversal functions could not
-- adjust money at all. This is the live body, verbatim in effect: it is a
-- no-op on the project and a fix everywhere else.
create or replace function public.protect_order_money()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  -- Set only by the server-side reversal functions, for the length of one
  -- transaction, after they have checked who is calling.
  if current_setting('duggu.server_side', true) = 'on' then
    return new;
  end if;

  if not public.is_admin()
     and auth.uid() is not null
     and (new.total_amount is distinct from old.total_amount
          or new.delivery_fee is distinct from old.delivery_fee
          or new.wallet_used is distinct from old.wallet_used
          or new.tip is distinct from old.tip
          or new.payment_status is distinct from old.payment_status
          or new.payment_id is distinct from old.payment_id
          or new.customer_id is distinct from old.customer_id) then
    raise exception 'Order amounts cannot be changed' using errcode = '42501';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_order_money on public.orders;
create trigger trg_protect_order_money
  before update on public.orders
  for each row execute function public.protect_order_money();
