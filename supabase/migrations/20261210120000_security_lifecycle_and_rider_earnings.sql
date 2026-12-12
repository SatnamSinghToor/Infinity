-- Security, cancellation lifecycle, KYC gating and single-writer rider pay.
--
-- Forward-only: safe on a fresh replay of the chain and on the live project,
-- where several of these objects were patched by hand and never committed.
-- Nothing here edits an already-applied migration.

-- 
-- 0. Small catalog helper (live-only until now)
-- 
create or replace function public.infinity_has_column(p_table text, p_column text)
returns boolean
language sql stable security definer
set search_path = public, pg_temp
as $$
  select exists (
    select 1
    from pg_catalog.pg_attribute a
    join pg_catalog.pg_class c on c.oid = a.attrelid
    join pg_catalog.pg_namespace n on n.oid = c.relnamespace
    where n.nspname = 'public'
      and c.relname = lower(p_table)
      and a.attname = lower(p_column)
      and a.attnum > 0
      and not a.attisdropped
  );
$$;
revoke all on function public.infinity_has_column(text, text) from public, anon, authenticated;

-- Remove the live-only bigint place_order stub ("BEGIN NULL; END") that was
-- granted to authenticated, and the legacy 1-argument cancel_order overload
-- that makes PostgREST RPC resolution ambiguous against (uuid, text default).
do $$
begin
  if to_regprocedure('public.place_order(text,uuid,text,bigint,text,text,text,bigint,uuid)') is not null then
    execute 'revoke all on function public.place_order(text,uuid,text,bigint,text,text,text,bigint,uuid) from public, anon, authenticated';
    execute 'drop function public.place_order(text,uuid,text,bigint,text,text,text,bigint,uuid)';
  end if;
  if to_regprocedure('public.cancel_order(uuid)') is not null then
    execute 'revoke all on function public.cancel_order(uuid) from public, anon, authenticated';
    execute 'drop function public.cancel_order(uuid)';
  end if;
end $$;

-- 
-- 1. Wallet: positive amounts only, server-only writes, serialized balance
-- 
-- Live has 0 rows with amount <= 0. NOT VALID takes only SHARE UPDATE
-- EXCLUSIVE; VALIDATE then checks existing rows without blocking reads/writes.
alter table public.wallet_transactions
  drop constraint if exists wallet_transactions_amount_positive;
alter table public.wallet_transactions
  add constraint wallet_transactions_amount_positive check (amount > 0) not valid;
alter table public.wallet_transactions
  validate constraint wallet_transactions_amount_positive;

drop policy if exists "Users can debit own wallet" on public.wallet_transactions;
revoke insert, update, delete on public.wallet_transactions from public, anon, authenticated;
grant select on public.wallet_transactions to authenticated;
grant select, insert, update, delete on public.wallet_transactions to service_role;

create or replace function public._wallet_lock(p_user_id uuid)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  if p_user_id is not null then
    perform pg_advisory_xact_lock(hashtextextended(p_user_id::text, 914001));
  end if;
end;
$$;
revoke all on function public._wallet_lock(uuid) from public, anon, authenticated;

create or replace function public._wallet_balance(p_user_id uuid)
returns numeric
language sql stable security definer
set search_path = public, pg_temp
as $$
  select coalesce(sum(case when type = 'CREDIT' then amount else -amount end), 0)::numeric
  from public.wallet_transactions
  where user_id = p_user_id;
$$;
revoke all on function public._wallet_balance(uuid) from public, anon, authenticated;

create or replace function public.wallet_debit(p_user_id uuid, p_amount integer, p_title text)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v_bal numeric;
begin
  if p_amount is null or p_amount <= 0 then
    raise exception 'INVALID_AMOUNT' using errcode = 'P0001';
  end if;
  if auth.uid() is null then
    raise exception 'NOT_SIGNED_IN' using errcode = '28000';
  end if;
  if auth.uid() is distinct from p_user_id and not public.is_admin() then
    raise exception 'Not your wallet' using errcode = '42501';
  end if;

  perform public._wallet_lock(p_user_id);
  v_bal := public._wallet_balance(p_user_id);
  if v_bal < p_amount then
    raise exception 'INSUFFICIENT_BALANCE' using errcode = 'P0001';
  end if;

  insert into public.wallet_transactions (user_id, title, amount, type)
  values (p_user_id, left(coalesce(nullif(btrim(p_title), ''), 'Wallet spend'), 200), p_amount, 'DEBIT');
end;
$$;
revoke all on function public.wallet_debit(uuid, integer, text) from public, anon;
grant execute on function public.wallet_debit(uuid, integer, text) to authenticated, service_role;

-- 
-- 2. KYC / approvals: backfill live tables + helpers, gate riders like sellers
-- 
create table if not exists public.approval_requests (
  id uuid primary key default gen_random_uuid(),
  subject_type text not null,
  user_id uuid not null,
  status text not null default 'pending',
  decided_by uuid,
  decided_at timestamptz,
  reason text,
  appeals_id uuid,
  appeal_note text,
  created_at timestamptz not null default now()
);
create index if not exists approval_requests_user_created_idx
  on public.approval_requests (user_id, created_at desc, id desc);
alter table public.approval_requests enable row level security;
drop policy if exists approval_requests_read on public.approval_requests;
create policy approval_requests_read on public.approval_requests
  for select to authenticated
  using (user_id = (select auth.uid()) or public.is_admin());
revoke insert, update, delete on public.approval_requests from public, anon, authenticated;
grant select on public.approval_requests to authenticated;
grant select, insert, update, delete on public.approval_requests to service_role;

create or replace function public.kyc_approval_status(p_user_id uuid, p_subject_type text default null)
returns text
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
declare
  v_status text;
  v_mirror text;
  v_subject text := nullif(lower(btrim(coalesce(p_subject_type, ''))), '');
begin
  if p_user_id is null then
    return null;
  end if;

  if v_subject is null then
    select p.role into v_subject from public.profiles p where p.id = p_user_id;
  end if;

  -- Scope the decision to the subject: a rejected seller application must not
  -- decide the same person's rider application or vice versa.
  select a.status into v_status
  from public.approval_requests a
  where a.user_id = p_user_id
    and (v_subject is null or lower(a.subject_type) = v_subject)
  order by a.created_at desc, a.id desc
  limit 1;

  if v_status is not null then
    return lower(btrim(v_status));
  end if;

  if v_subject = 'seller' then
    if public.infinity_has_column('sellers', 'status') then
      execute 'select s.status::text from public.sellers s where s.id = $1'
        into v_mirror using p_user_id;
    end if;
  elsif v_subject = 'delivery' then
    if public.infinity_has_column('delivery_partners', 'status') then
      execute 'select d.status::text from public.delivery_partners d where d.id = $1'
        into v_mirror using p_user_id;
    end if;
  end if;

  if v_mirror is null then
    return null;
  end if;

  return case upper(btrim(v_mirror))
    when 'APPROVED' then 'approved'
    when 'PENDING' then 'pending'
    when 'PENDING_VERIFICATION' then 'pending'
    when 'UNDER_REVIEW' then 'pending'
    when 'REJECTED' then 'rejected'
    when 'SUSPENDED' then 'suspended'
    else lower(btrim(v_mirror))
  end;
end;
$$;

-- Delivery documents use public.delivery_document_type, which has no
-- ADDRESS_PROOF / GST_CERTIFICATE / FSSAI_LICENSE members. Asking riders for
-- ADDRESS_PROOF made approval impossible for every rider.
create or replace function public.kyc_required_docs(p_subject_type text, p_user_id uuid)
returns text[]
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
declare
  v_required text[];
  v_fssai text;
begin
  if p_subject_type = 'delivery' then
    return array['PAN', 'BANK_PROOF', 'DRIVING_LICENCE', 'AADHAAR'];
  end if;

  v_required := array['PAN', 'BANK_PROOF', 'ADDRESS_PROOF'];
  if public.infinity_has_column('sellers', 'fssai_number') then
    execute 'select s.fssai_number from public.sellers s where s.id = $1'
      into v_fssai using p_user_id;
  end if;
  if v_fssai is not null and btrim(v_fssai) <> '' then
    v_required := v_required || 'FSSAI_LICENSE';
  end if;
  return v_required;
end;
$$;

create or replace function public.kyc_missing_docs(p_subject_type text, p_user_id uuid)
returns text[]
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
declare
  v_required text[];
  v_missing text[] := '{}';
  d text;
begin
  if p_user_id is null then
    return v_missing;
  end if;

  v_required := public.kyc_required_docs(p_subject_type, p_user_id);
  foreach d in array v_required loop
    if p_subject_type = 'delivery' then
      -- Compare as text: delivery_document_type and document_type are two
      -- different enums, and there is no cross-enum equality operator.
      if not exists (
        select 1 from public.delivery_partner_documents dd
        where dd.partner_id = p_user_id
          and dd.doc_type::text = d
          and dd.status::text = 'VERIFIED'
      ) then
        v_missing := v_missing || d;
      end if;
    else
      if not exists (
        select 1 from public.seller_documents sd
        where sd.seller_id = p_user_id
          and sd.doc_type::text = d
          and sd.status::text = 'VERIFIED'
      ) then
        v_missing := v_missing || d;
      end if;
    end if;
  end loop;
  return v_missing;
end;
$$;

create or replace function public.can_sell(p_user_id uuid default null)
returns boolean
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
declare
  v_user uuid := coalesce(p_user_id, (select auth.uid()));
  v_role text;
  v_active boolean;
begin
  if v_user is null then return false; end if;
  if p_user_id is not null and v_user is distinct from (select auth.uid())
     and not public.is_admin() then
    return false;
  end if;
  select p.role, coalesce(p.is_active, true) into v_role, v_active
  from public.profiles p where p.id = v_user;
  if v_role is distinct from 'seller' or not coalesce(v_active, false) then
    return false;
  end if;
  if public.kyc_approval_status(v_user, 'seller') is distinct from 'approved' then
    return false;
  end if;
  return public.kyc_missing_docs('seller', v_user) = '{}';
end;
$$;

create or replace function public.can_payout(p_user_id uuid default null)
returns boolean
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
declare
  v_user uuid := coalesce(p_user_id, (select auth.uid()));
  v_role text;
  v_active boolean;
begin
  if v_user is null then return false; end if;
  if p_user_id is not null and v_user is distinct from (select auth.uid())
     and not public.is_admin() then
    return false;
  end if;
  select p.role, coalesce(p.is_active, true) into v_role, v_active
  from public.profiles p where p.id = v_user;
  if v_role is null or v_role not in ('seller', 'delivery') or not coalesce(v_active, false) then
    return false;
  end if;
  if public.kyc_approval_status(v_user, v_role) is distinct from 'approved' then
    return false;
  end if;
  return public.kyc_missing_docs(v_role, v_user) = '{}';
end;
$$;

-- Role-switch sets profiles.role = 'delivery' immediately on application.
-- Only an approved, KYC-complete, active partner may read/claim/move runs.
create or replace function public.is_delivery_partner()
returns boolean
language plpgsql stable security definer
set search_path = public, pg_temp
as $$
declare
  me uuid := (select auth.uid());
  v_role text;
  v_active boolean;
begin
  if me is null then return false; end if;
  select p.role, coalesce(p.is_active, true) into v_role, v_active
  from public.profiles p where p.id = me;
  if v_role is distinct from 'delivery' or not coalesce(v_active, false) then
    return false;
  end if;
  if public.kyc_approval_status(me, 'delivery') is distinct from 'approved' then
    return false;
  end if;
  return public.kyc_missing_docs('delivery', me) = '{}';
end;
$$;

-- Live guard_review_status blocked admins too (only app.review_bypass passed),
-- and neither guard stopped a seller setting commission_percent = 0.
create or replace function public.guard_review_status()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
  if current_user not in ('authenticated', 'anon')
     or public.is_admin()
     or coalesce(current_setting('app.review_bypass', true), '') = '1' then
    return new;
  end if;

  if tg_op = 'INSERT' then
    -- An applicant never chooses its review state or its commission rate.
    if new.status is distinct from 'PENDING_VERIFICATION'
       or new.rejection_reason is not null then
      raise exception 'Review status and commission are set by the platform'
        using errcode = '42501';
    end if;
    if tg_table_name = 'sellers' then
      if new.commission_percent is distinct from 10 then
        raise exception 'Review status and commission are set by the platform'
          using errcode = '42501';
      end if;
    end if;
    return new;
  end if;

  if new.status is distinct from old.status
     or new.rejection_reason is distinct from old.rejection_reason then
    raise exception 'Only the review RPCs may change status/rejection_reason'
      using errcode = '42501';
  end if;

  if tg_table_name = 'sellers'
     and new.commission_percent is distinct from old.commission_percent then
    raise exception 'Only an admin may change commission_percent'
      using errcode = '42501';
  end if;

  return new;
end;
$$;

create or replace function public.prevent_status_self_edit()
returns trigger
language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  if not (
    public.is_admin()
    or coalesce(current_setting('app.allow_status_change', true), '') = 'true'
    or coalesce(current_setting('app.review_bypass', true), '') = '1'
  ) then
    if new.status is distinct from old.status then new.status := old.status; end if;
    if new.rejection_reason is distinct from old.rejection_reason then
      new.rejection_reason := old.rejection_reason;
    end if;
  end if;
  return new;
end;
$$;

-- One guard, first in name order: the old prevent_status_self_edit trigger
-- silently reset NEW.status before guard_review_status could raise. Keep the
-- function for any external caller, but attach only the strict guard.
drop trigger if exists sellers_prevent_status_self_edit on public.sellers;
drop trigger if exists delivery_partners_prevent_status_self_edit on public.delivery_partners;
drop trigger if exists trg_guard_seller_status on public.sellers;
drop trigger if exists aaa_guard_seller_review on public.sellers;
create trigger aaa_guard_seller_review
  before insert or update on public.sellers
  for each row execute function public.guard_review_status();
drop trigger if exists trg_guard_partner_status on public.delivery_partners;
drop trigger if exists aaa_guard_partner_review on public.delivery_partners;
create trigger aaa_guard_partner_review
  before insert or update on public.delivery_partners
  for each row execute function public.guard_review_status();

-- One atomic decision RPC for Approve / Reject / Suspend / Reopen so the
-- approval_requests ledger, the mirror column and stores.is_approved agree.
create or replace function public.admin_review_account(
  p_subject_type text,
  p_user_id uuid,
  p_status text,
  p_reason text default null
)
returns uuid
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v_subject text := lower(btrim(coalesce(p_subject_type, '')));
  v_status text := upper(btrim(coalesce(p_status, '')));
  v_decision text;
  v_reason text := nullif(btrim(coalesce(p_reason, '')), '');
  v_missing text[];
  v_request_id uuid;
  v_has_updated_at boolean;
  v_prev_bypass text := coalesce(current_setting('app.review_bypass', true), '');
begin
  if not public.is_admin() then
    raise exception 'NOT_AN_ADMIN' using errcode = '42501';
  end if;
  if v_subject not in ('seller', 'delivery') then
    raise exception 'BAD_REVIEW_TARGET:%', v_subject using errcode = 'P0001';
  end if;
  if p_user_id is null or not exists (select 1 from public.profiles p where p.id = p_user_id) then
    raise exception 'NO_SUCH_ACCOUNT' using errcode = 'P0001';
  end if;
  if v_status not in ('APPROVED', 'REJECTED', 'SUSPENDED', 'UNDER_REVIEW') then
    raise exception 'BAD_REVIEW_STATUS:%', v_status using errcode = 'P0001';
  end if;
  if v_status in ('REJECTED', 'SUSPENDED') and v_reason is null then
    raise exception 'REASON_REQUIRED' using errcode = 'P0001';
  end if;
  if v_status = 'APPROVED' then
    v_missing := public.kyc_missing_docs(v_subject, p_user_id);
    if v_missing <> '{}' then
      raise exception 'KYC_NOT_VERIFIED:%', array_to_string(v_missing, ',')
        using errcode = '42501';
    end if;
  end if;

  v_decision := case v_status
    when 'APPROVED' then 'approved'
    when 'REJECTED' then 'rejected'
    when 'SUSPENDED' then 'suspended'
    else 'pending'
  end;
  if v_status = 'UNDER_REVIEW' then v_reason := null; end if;

  perform set_config('app.review_bypass', '1', true);

  select a.id into v_request_id
  from public.approval_requests a
  where a.user_id = p_user_id and lower(a.subject_type) = v_subject
    and a.status = 'pending'
  order by a.created_at asc, a.id asc
  limit 1
  for update;

  if v_request_id is null then
    insert into public.approval_requests (subject_type, user_id)
    values (v_subject, p_user_id)
    returning id into v_request_id;
  end if;

  update public.approval_requests a
  set status = v_decision,
      decided_by = case when v_decision = 'pending' then null else (select auth.uid()) end,
      decided_at = case when v_decision = 'pending' then null else now() end,
      reason = v_reason
  where a.id = v_request_id;

  if v_subject = 'seller' then
    v_has_updated_at := public.infinity_has_column('sellers', 'updated_at');
    if public.infinity_has_column('sellers', 'status') then
      if v_has_updated_at then
        execute 'update public.sellers set status = $1::public.seller_status, rejection_reason = $2, updated_at = now() where id = $3'
          using v_status, v_reason, p_user_id;
      else
        execute 'update public.sellers set status = $1::public.seller_status, rejection_reason = $2 where id = $3'
          using v_status, v_reason, p_user_id;
      end if;
    end if;
    update public.stores s set is_approved = (v_status = 'APPROVED') where s.owner_id = p_user_id;
  else
    v_has_updated_at := public.infinity_has_column('delivery_partners', 'updated_at');
    if public.infinity_has_column('delivery_partners', 'status') then
      if v_has_updated_at then
        execute 'update public.delivery_partners set status = $1::public.delivery_partner_status, rejection_reason = $2, updated_at = now() where id = $3'
          using v_status, v_reason, p_user_id;
      else
        execute 'update public.delivery_partners set status = $1::public.delivery_partner_status, rejection_reason = $2 where id = $3'
          using v_status, v_reason, p_user_id;
      end if;
    end if;
  end if;

  if to_regprocedure('public.kyc_audit(uuid,text,jsonb)') is not null then
    perform public.kyc_audit(
      p_user_id,
      'account_' || v_decision,
      jsonb_build_object('subject', v_subject, 'request', v_request_id, 'status', v_status)
    );
  end if;

  perform set_config('app.review_bypass', v_prev_bypass, true);
  return v_request_id;
end;
$$;
revoke all on function public.admin_review_account(text, uuid, text, text) from public, anon;
grant execute on function public.admin_review_account(text, uuid, text, text) to authenticated, service_role;

create or replace function public.admin_decide_approval(
  p_subject_type text,
  p_user_id uuid,
  p_approved boolean,
  p_reason text default null
)
returns uuid
language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  return public.admin_review_account(
    p_subject_type, p_user_id,
    case when p_approved then 'APPROVED' else 'REJECTED' end,
    p_reason
  );
end;
$$;
revoke all on function public.admin_decide_approval(text, uuid, boolean, text) from public, anon;
grant execute on function public.admin_decide_approval(text, uuid, boolean, text) to authenticated, service_role;

-- 
-- 3. Order money, commission and status transitions
-- 
create or replace function public.protect_order_money()
returns trigger
language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  if current_setting('duggu.server_side', true) = 'on' then
    return new;
  end if;

  -- trg_protect_order_money (p) fires before trg_set_order_commission (s), so
  -- the commission trigger's own writes on entering delivered pass here while
  -- direct API edits of payout/commission/subtotal/discount are refused.
  if not public.is_admin()
     and auth.uid() is not null
     and (new.total_amount is distinct from old.total_amount
          or new.delivery_fee is distinct from old.delivery_fee
          or new.wallet_used is distinct from old.wallet_used
          or new.tip is distinct from old.tip
          or new.payment_status is distinct from old.payment_status
          or new.payment_id is distinct from old.payment_id
          or new.customer_id is distinct from old.customer_id
          or new.seller_payout is distinct from old.seller_payout
          or new.commission_amount is distinct from old.commission_amount
          or new.subtotal is distinct from old.subtotal
          or new.discount is distinct from old.discount) then
    raise exception 'Order amounts cannot be changed' using errcode = '42501';
  end if;
  return new;
end;
$$;

drop trigger if exists trg_protect_order_money on public.orders;
create trigger trg_protect_order_money
  before update on public.orders
  for each row execute function public.protect_order_money();

create or replace function public.set_order_commission()
returns trigger
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  pct numeric;
  product_total numeric;
begin
  if new.status = 'delivered' and old.status is distinct from 'delivered' then
    select s.commission_percent into pct from public.sellers s where s.id = new.seller_id;
    pct := least(100, greatest(0, coalesce(pct, 10)));
    -- Commission is on net goods, before however the customer paid (wallet
    -- redemption is platform money, not a reduction of the seller's goods).
    if new.subtotal is not null then
      product_total := greatest(0, new.subtotal - coalesce(new.discount, 0));
    else
      product_total := greatest(
        0,
        coalesce(new.total_amount, 0) + coalesce(new.wallet_used, 0)
        - coalesce(new.delivery_fee, 0) - coalesce(new.tip, 0)
      );
    end if;
    new.commission_amount := round(product_total * pct / 100.0, 2);
    new.seller_payout := round(product_total - new.commission_amount, 2);
  end if;
  return new;
end;
$$;

-- The trigger existed live but was never created in the repo chain.
-- Name order matters: trg_protect_order_money (p) runs before this (s).
drop trigger if exists trg_set_order_commission on public.orders;
create trigger trg_set_order_commission
  before update on public.orders
  for each row execute function public.set_order_commission();

create or replace function public.guard_order_status()
returns trigger
language plpgsql security invoker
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
  if current_user not in ('authenticated', 'anon') then
    return new;
  end if;
  if me is null or public.is_admin() then
    return new;
  end if;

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

  -- A bare status='cancelled' UPDATE skips stock restore, wallet refund,
  -- refund_pending and order_cancellations. Everyone cancels via the RPC.
  if new.status = 'cancelled' and (v_is_customer or v_is_seller) then
    raise exception 'USE_CANCEL_ORDER' using errcode = '42501';
  end if;

  if v_is_seller and (
       (old.status = 'pending'   and new.status = 'confirmed')
    or (old.status = 'confirmed' and new.status = 'preparing')
    or (old.status = 'preparing' and new.status = 'ready_for_pickup')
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

-- Riders still need code + photo; an explicit admin status override is allowed.
create or replace function public.guard_delivery_completion()
returns trigger
language plpgsql
set search_path = public, pg_temp
as $$
begin
  if new.status = 'delivered' and old.status is distinct from new.status then
    if current_setting('app.delivery_proof_verified', true) is distinct from 'true'
       and not public.is_admin() then
      raise exception 'Delivery requires customer code and photo proof';
    end if;
    new.delivered_at := coalesce(new.delivered_at, now());
  end if;
  return new;
end;
$$;

-- 
-- 4. Payouts: eligibility + per-user serialization
-- 
create or replace function public.request_payout(
  p_amount numeric,
  p_method text default null,
  p_note text default null
)
returns uuid
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  me uuid := auth.uid();
  my_role text;
  earned numeric := 0;
  outstanding numeric := 0;
  available numeric;
  new_id uuid;
begin
  if me is null then
    raise exception 'NOT_SIGNED_IN' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(me::text, 914002));

  select p.role into my_role from public.profiles p where p.id = me;
  if my_role is null or my_role not in ('seller', 'delivery') then
    raise exception 'NOT_A_PAYOUT_ROLE' using errcode = '42501';
  end if;
  if not public.can_payout(me) then
    raise exception 'PAYOUT_NOT_ELIGIBLE' using errcode = '42501';
  end if;
  if p_amount is null or round(p_amount, 2) <= 0 then
    raise exception 'BAD_AMOUNT' using errcode = 'P0001';
  end if;

  if my_role = 'seller' then
    select coalesce(sum(coalesce(o.seller_payout, 0)), 0) into earned
    from public.orders o
    where o.seller_id = me and o.status = 'delivered';
  else
    select coalesce(sum(de.amount), 0) into earned
    from public.delivery_earnings de
    where de.partner_id = me;
  end if;

  select coalesce(sum(pr.amount), 0) into outstanding
  from public.payout_requests pr
  where pr.user_id = me and pr.status in ('pending', 'approved', 'paid');

  earned := round(earned, 2);
  outstanding := round(outstanding, 2);
  available := round(earned - outstanding, 2);

  if round(p_amount, 2) > available then
    raise exception 'OVER_BALANCE:%', available using errcode = 'P0001';
  end if;

  insert into public.payout_requests (user_id, role, amount, method, note)
  values (me, my_role, round(p_amount, 2), nullif(btrim(coalesce(p_method, '')), ''),
          nullif(btrim(coalesce(p_note, '')), ''))
  returning id into new_id;

  return new_id;
end;
$$;
revoke all on function public.request_payout(numeric, text, text) from public, anon;
grant execute on function public.request_payout(numeric, text, text) to authenticated, service_role;

-- 
-- 5. Transactional cancellation (stock + wallet + gateway due + audit)
-- 
create table if not exists public.order_cancellations (
  id uuid primary key default gen_random_uuid(),
  order_id uuid not null,
  customer_id uuid not null,
  cancelled_by uuid,
  cancelled_by_role text not null,
  reason text,
  items_restored integer not null default 0,
  wallet_refunded numeric not null default 0,
  coupon_released boolean not null default false,
  tip_withdrawn boolean not null default false,
  gateway_refund_due numeric not null default 0,
  created_at timestamptz not null default now()
);
create unique index if not exists order_cancellations_order_id_key
  on public.order_cancellations (order_id);
alter table public.order_cancellations enable row level security;
drop policy if exists order_cancellations_read on public.order_cancellations;
create policy order_cancellations_read on public.order_cancellations
  for select to authenticated
  using (customer_id = (select auth.uid()) or public.is_admin());
drop policy if exists order_cancellations_admin_insert on public.order_cancellations;
create policy order_cancellations_admin_insert on public.order_cancellations
  for insert to authenticated
  with check (public.is_admin());
revoke insert, update, delete on public.order_cancellations from public, anon, authenticated;
grant select on public.order_cancellations to authenticated;
grant select, insert, update, delete on public.order_cancellations to service_role;

create or replace function public._cancel_order(
  p_order_id uuid,
  p_actor uuid,
  p_actor_role text,
  p_reason text
)
returns text
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  o record;
  v_status text;
  v_coupon_id uuid;
  v_code text;
  v_items integer := 0;
  v_wallet numeric := 0;
  v_gateway numeric := 0;
  v_coupon_released boolean := false;
  v_tip_withdrawn boolean := false;
  v_customer boolean;
  v_reason text := left(nullif(btrim(coalesce(p_reason, '')), ''), 500);
  v_prev_srv text := coalesce(current_setting('duggu.server_side', true), 'off');
begin
  if p_order_id is null then
    raise exception 'ORDER_NOT_FOUND' using errcode = 'P0002';
  end if;

  select * into o from public.orders where id = p_order_id for update;
  if not found then
    raise exception 'ORDER_NOT_FOUND' using errcode = 'P0002';
  end if;

  v_status := o.status;
  if v_status = 'cancelled' then
    return 'already_cancelled';
  end if;

  if p_actor_role = 'admin' then
    if v_status in ('delivered', 'returned') then
      raise exception 'NOT_CANCELLABLE:%', v_status using errcode = 'P0001';
    end if;
  elsif v_status not in ('pending', 'confirmed') then
    raise exception 'NOT_CANCELLABLE:%', v_status using errcode = 'P0001';
  end if;

  v_customer := (p_actor is not null and o.customer_id = p_actor);
  perform set_config('duggu.server_side', 'on', true);

  -- 1. Stock back on both the product and (when present) the variant.
  with restored as (
    update public.products p
       set stock = p.stock + oi.quantity
      from public.order_items oi
     where oi.order_id = p_order_id and oi.product_id = p.id
    returning p.id
  )
  select count(*) into v_items from restored;

  update public.product_variants pv
     set stock_qty = pv.stock_qty + x.qty
    from (
      select oi.variant_id, sum(oi.quantity)::int as qty
      from public.order_items oi
      where oi.order_id = p_order_id and oi.variant_id is not null
      group by oi.variant_id
    ) x
   where pv.id = x.variant_id;

  -- 2. Release the coupon when the schema records which coupon was used.
  --    orders has neither column on current live; never fail a cancel on a
  --    missing optional column.
  if public.infinity_has_column('orders', 'coupon_id') then
    execute 'select coupon_id from public.orders where id = $1'
      into v_coupon_id using p_order_id;
  elsif public.infinity_has_column('orders', 'coupon_code') then
    execute 'select coupon_code from public.orders where id = $1'
      into v_code using p_order_id;
    if nullif(btrim(coalesce(v_code, '')), '') is not null then
      select c.id into v_coupon_id from public.coupons c
      where upper(c.code) = upper(btrim(v_code));
    end if;
  end if;

  if v_coupon_id is not null then
    delete from public.coupon_usages cu
    where cu.coupon_id = v_coupon_id and cu.user_id = o.customer_id;
    v_coupon_released := found;
  end if;

  -- 3. Wallet refund is append-only, under the same per-user lock as debits.
  v_wallet := greatest(0, round(coalesce(o.wallet_used, 0), 2));
  if v_wallet > 0 then
    perform public._wallet_lock(o.customer_id);
    insert into public.wallet_transactions (user_id, title, amount, type)
    values (
      o.customer_id,
      'Refund for cancelled order ' || left(p_order_id::text, 8),
      v_wallet,
      'CREDIT'
    );
  end if;

  -- 4. Withdraw any tip credit for this order (defensive for admin cancels).
  delete from public.delivery_earnings de
  where de.order_id = p_order_id and (de.note = 'Tip' or de.component = 'tip');
  v_tip_withdrawn := found;

  -- 5. Gateway refund due: orders.total_amount is ALREADY net of wallet_used
  --    (Order.payableTotal / place_order). Subtracting wallet_used here a
  --    second time under-refunded every part-wallet online order.
  v_gateway := 0;
  if lower(coalesce(o.payment_method, 'cod')) <> 'cod'
     and nullif(btrim(coalesce(o.payment_id, '')), '') is not null
     and coalesce(o.payment_status::text, 'paid') <> 'refunded' then
    v_gateway := greatest(0, round(coalesce(o.total_amount, 0), 2));
  end if;

  update public.orders
     set status = 'cancelled',
         payment_status = case
           when v_gateway > 0 then 'refund_pending'::public.payment_status
           else payment_status
         end
   where id = p_order_id;

  insert into public.order_cancellations (
    order_id, customer_id, cancelled_by, cancelled_by_role, reason,
    items_restored, wallet_refunded, coupon_released, tip_withdrawn,
    gateway_refund_due
  ) values (
    p_order_id, o.customer_id, p_actor, coalesce(nullif(p_actor_role, ''), 'customer'), v_reason,
    v_items, v_wallet, v_coupon_released, v_tip_withdrawn, v_gateway
  )
  on conflict (order_id) do nothing;

  insert into public.notifications (user_id, type, title, message, order_id)
  values (
    o.customer_id, 'ORDER', 'Order cancelled',
    'Order ' || left(p_order_id::text, 8)
      || coalesce(' — ' || v_reason, '')
      || case
           when v_wallet > 0 then '. Rs ' || v_wallet || ' is back in your wallet.'
           when v_gateway > 0 then '. Rs ' || v_gateway || ' will be refunded to your payment method.'
           else '.'
         end,
    p_order_id
  );

  if o.seller_id is not null and p_actor_role <> 'seller' then
    insert into public.notifications (user_id, type, title, message, order_id)
    values (
      o.seller_id, 'ORDER', 'Order cancelled',
      'Order ' || left(p_order_id::text, 8) || ' was cancelled and its stock is back.',
      p_order_id
    );
  end if;

  perform set_config('duggu.server_side', v_prev_srv, true);
  return 'cancelled';
end;
$$;
revoke all on function public._cancel_order(uuid, uuid, text, text) from public, anon, authenticated;

create or replace function public.cancel_order(p_order_id uuid, p_reason text default null)
returns text
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  me uuid := auth.uid();
  v_role text;
begin
  if me is null then
    raise exception 'NOT_SIGNED_IN' using errcode = '28000';
  end if;

  if public.is_admin() then
    v_role := 'admin';
  elsif exists (select 1 from public.orders o where o.id = p_order_id and o.customer_id = me) then
    v_role := 'customer';
  elsif exists (
    select 1 from public.orders o
    where o.id = p_order_id
      and (o.seller_id = me or public.is_store_owner(o.store_id))
  ) then
    v_role := 'seller';
  else
    raise exception 'NOT_ALLOWED' using errcode = '42501';
  end if;

  return public._cancel_order(p_order_id, me, v_role, p_reason);
end;
$$;
revoke all on function public.cancel_order(uuid, text) from public, anon;
grant execute on function public.cancel_order(uuid, text) to authenticated, service_role;

-- 
-- 6. Rider earnings: one idempotent server writer (fixes new.order_id 42P01)
-- 
create or replace function public._infinity_run_config_number(p_key text, p_default numeric)
returns numeric
language plpgsql stable
set search_path = public, pg_temp
as $$
declare
  v numeric;
begin
  -- config_number is live-only; dynamic SQL keeps fresh replays compilable.
  if to_regprocedure('public.config_number(text,uuid,numeric)') is null then
    return p_default;
  end if;
  execute 'select public.config_number($1, null::uuid, $2)' into v using p_key, p_default;
  return coalesce(v, p_default);
end;
$$;

create or replace function public._infinity_rider_base_fee()
returns numeric language sql stable set search_path = public, pg_temp as $$
  select greatest(0, public._infinity_run_config_number('rider.base_fee', 15))
$$;
create or replace function public._infinity_rider_per_km()
returns numeric language sql stable set search_path = public, pg_temp as $$
  select greatest(0, public._infinity_run_config_number('rider.per_km', 6))
$$;
create or replace function public._infinity_rider_max_pay_km()
returns numeric language sql stable set search_path = public, pg_temp as $$
  select greatest(0, public._infinity_run_config_number('rider.max_pay_km', 12))
$$;
create or replace function public._infinity_rider_on_time_bonus()
returns numeric language sql stable set search_path = public, pg_temp as $$
  select greatest(0, public._infinity_run_config_number('rider.on_time_bonus', 10))
$$;
create or replace function public._infinity_rider_on_time_minutes()
returns integer language sql stable set search_path = public, pg_temp as $$
  select greatest(1, coalesce(public._infinity_run_config_number('rider.on_time_minutes', 30), 30))::int
$$;
create or replace function public._infinity_rider_late_penalty()
returns numeric language sql stable set search_path = public, pg_temp as $$
  select greatest(0, public._infinity_run_config_number('rider.late_penalty', 5))
$$;
create or replace function public._infinity_run_road_factor()
returns double precision language sql immutable set search_path = public, pg_temp as $$
  select 1.3::double precision
$$;
create or replace function public._infinity_run_haversine_km(
  p_lat1 double precision, p_lng1 double precision,
  p_lat2 double precision, p_lng2 double precision
)
returns double precision language sql immutable strict set search_path = public, pg_temp as $$
  select 2 * 6371 * asin(sqrt(
    power(sin(radians((p_lat2 - p_lat1) / 2)), 2)
    + cos(radians(p_lat1)) * cos(radians(p_lat2))
      * power(sin(radians((p_lng2 - p_lng1) / 2)), 2)
  ))
$$;

create unique index if not exists delivery_earnings_order_component_uidx
  on public.delivery_earnings (order_id, component)
  where order_id is not null and component is not null;

create or replace function public._infinity_run_write_earnings(p_order_id uuid)
returns text
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  o          record;
  v_run_id   uuid;
  v_pick     record;
  v_minutes  integer;
  v_km       double precision;
  v_base     numeric;
  v_distance numeric;
  v_bonus    numeric;
  v_tip      numeric;
  v_penalty  numeric;
begin
  if p_order_id is null then
    return 'no_order';
  end if;

  select ord.delivery_id, ord.status, coalesce(ord.tip, 0) as tip
    into o
    from public.orders ord
   where ord.id = p_order_id;

  if not found then return 'no_order'; end if;
  if o.delivery_id is null then return 'no_rider'; end if;
  if o.status <> 'delivered' then return 'not_delivered'; end if;

  -- Was s.order_id = new.order_id in a plain function (no NEW record):
  -- raised 42P01 inside trg_credit_rider_tip and rolled back proof delivery.
  select s.run_id into v_run_id
    from public.delivery_run_stops s
   where s.order_id = p_order_id
   order by s.created_at
   limit 1;

  select
    max(case when s.kind = 'pickup' then s.lat end) as pick_lat,
    max(case when s.kind = 'pickup' then s.lng end) as pick_lng,
    max(case when s.kind = 'drop' then s.lat end) as drop_lat,
    max(case when s.kind = 'drop' then s.lng end) as drop_lng,
    min(case when s.kind = 'pickup' and s.status = 'done'
             then s.completed_at end) as picked_at,
    min(case when s.kind = 'drop' and s.status = 'done'
             then s.completed_at end) as dropped_at
    into v_pick
    from public.delivery_run_stops s
   where s.order_id = p_order_id;

  v_minutes := null;
  if v_pick.picked_at is not null and v_pick.dropped_at is not null then
    v_minutes := greatest(
      0, ceil(extract(epoch from (v_pick.dropped_at - v_pick.picked_at)) / 60)
    )::int;
  end if;

  v_km := 0;
  if v_pick.pick_lat is not null and v_pick.pick_lng is not null
     and v_pick.drop_lat is not null and v_pick.drop_lng is not null then
    v_km := public._infinity_run_haversine_km(
      v_pick.pick_lat, v_pick.pick_lng, v_pick.drop_lat, v_pick.drop_lng
    ) * public._infinity_run_road_factor();
  end if;

  v_base := round(public._infinity_rider_base_fee(), 2);
  -- least(float8, numeric) is float8, and round(float8, int) does not exist.
  v_distance := round(
    least(v_km::numeric, public._infinity_rider_max_pay_km())
      * public._infinity_rider_per_km(),
    2
  );
  v_bonus := case
    when v_minutes is not null and v_minutes <= public._infinity_rider_on_time_minutes()
    then round(public._infinity_rider_on_time_bonus(), 2)
    else 0
  end;
  v_penalty := case
    when v_minutes is not null and v_minutes > public._infinity_rider_on_time_minutes()
    then -round(public._infinity_rider_late_penalty(), 2)
    else 0
  end;
  v_tip := round(coalesce(o.tip, 0), 2);

  insert into public.delivery_earnings (partner_id, order_id, amount, note, component, run_id)
  values (o.delivery_id, p_order_id, round(v_base)::int, 'Base fee', 'base', v_run_id)
  on conflict (order_id, component) where order_id is not null and component is not null do nothing;

  if v_distance > 0 then
    insert into public.delivery_earnings (partner_id, order_id, amount, note, component, run_id)
    values (o.delivery_id, p_order_id, round(v_distance)::int, 'Distance', 'distance', v_run_id)
    on conflict (order_id, component) where order_id is not null and component is not null do nothing;
  end if;

  if v_bonus > 0 then
    insert into public.delivery_earnings (partner_id, order_id, amount, note, component, run_id)
    values (o.delivery_id, p_order_id, round(v_bonus)::int, 'On-time bonus', 'incentive', v_run_id)
    on conflict (order_id, component) where order_id is not null and component is not null do nothing;
  end if;

  if v_tip > 0 then
    insert into public.delivery_earnings (partner_id, order_id, amount, note, component, run_id)
    values (o.delivery_id, p_order_id, round(v_tip)::int, 'Tip', 'tip', v_run_id)
    on conflict (order_id, component) where order_id is not null and component is not null do nothing;
  end if;

  if v_penalty < 0 then
    insert into public.delivery_earnings (partner_id, order_id, amount, note, component, run_id)
    values (o.delivery_id, p_order_id, round(v_penalty)::int, 'Late penalty', 'deduction', v_run_id)
    on conflict (order_id, component) where order_id is not null and component is not null do nothing;
  end if;

  return 'written';
end;
$$;
revoke all on function public._infinity_run_write_earnings(uuid) from public, anon, authenticated;

create or replace function public.credit_rider_tip()
returns trigger
language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  if new.status = 'delivered' and old.status is distinct from 'delivered' then
    perform public._infinity_run_write_earnings(new.id);
  end if;
  return new;
end;
$$;

-- Earnings are written only by the delivery trigger above, never by clients.
drop policy if exists "Partners can record own earnings" on public.delivery_earnings;
drop policy if exists "Partners can record own delivery fee" on public.delivery_earnings;
revoke insert, update, delete on public.delivery_earnings from public, anon, authenticated;
grant select on public.delivery_earnings to authenticated;
grant select, insert, update, delete on public.delivery_earnings to service_role;

-- 
-- 7. Seller promotions: DELETE restores price; UPDATE never captures own price
-- 
create or replace function public.sync_seller_promotion_price()
returns trigger
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  v_price numeric;
  v_current_discount numeric;
  v_restore numeric;
begin
  if tg_op = 'DELETE' then
    if old.is_active then
      select p.price into v_price from public.products p
      where p.id = old.product_id for update;
      if found then
        v_restore := case
          when old.original_discount_price is not null
           and old.original_discount_price >= 0
           and old.original_discount_price < v_price
          then old.original_discount_price
          else null
        end;
        update public.products set discount_price = v_restore where id = old.product_id;
      end if;
    end if;
    return old;
  end if;

  if tg_op = 'UPDATE' and old.is_active
     and (old.product_id is distinct from new.product_id) then
    select p.price into v_price from public.products p where p.id = old.product_id for update;
    if found then
      v_restore := case
        when old.original_discount_price is not null
         and old.original_discount_price >= 0
         and old.original_discount_price < v_price
        then old.original_discount_price else null
      end;
      update public.products set discount_price = v_restore where id = old.product_id;
    end if;
  end if;

  select p.price, p.discount_price into v_price, v_current_discount
  from public.products p
  where p.id = new.product_id and p.seller_id = new.seller_id
  for update;
  if not found then
    raise exception 'Product does not belong to this seller' using errcode = '42501';
  end if;

  if tg_op = 'INSERT' then
    new.original_discount_price := v_current_discount;
  elsif old.is_active and old.product_id = new.product_id then
    -- products.discount_price currently holds OUR promo price; keep the
    -- pre-promo baseline and ignore any client-supplied original price.
    new.original_discount_price := old.original_discount_price;
  else
    new.original_discount_price := v_current_discount;
  end if;

  if new.is_active then
    update public.products
       set discount_price = round(v_price * (100 - new.discount_percent) / 100.0, 2)
     where id = new.product_id and seller_id = new.seller_id;
  elsif tg_op = 'UPDATE' and old.is_active then
    v_restore := case
      when old.original_discount_price is not null
       and old.original_discount_price >= 0
       and old.original_discount_price < v_price
      then old.original_discount_price else null
    end;
    update public.products set discount_price = v_restore where id = new.product_id;
  end if;

  new.updated_at := now();
  return new;
end;
$$;
revoke all on function public.sync_seller_promotion_price() from public, anon, authenticated;
drop trigger if exists trg_sync_seller_promotion_price on public.seller_promotions;
create trigger trg_sync_seller_promotion_price
  before insert or update or delete on public.seller_promotions
  for each row execute function public.sync_seller_promotion_price();

-- 
-- 8. One default address per user, enforced atomically in the database
-- 
do $$
begin
  update public.addresses a
     set is_default = false
    where a.is_default
      and exists (
        select 1 from public.addresses b
        where b.user_id = a.user_id and b.is_default
          and (b.created_at, b.id) > (a.created_at, a.id)
      );
end $$;

create unique index if not exists addresses_one_default_per_user
  on public.addresses (user_id) where is_default;

create or replace function public.enforce_single_default_address()
returns trigger
language plpgsql security definer
set search_path = public, pg_temp
as $$
begin
  if new.is_default then
    perform pg_advisory_xact_lock(hashtextextended(new.user_id::text, 914003));
    update public.addresses a
       set is_default = false
     where a.user_id = new.user_id and a.is_default and a.id is distinct from new.id;
  end if;
  return new;
end;
$$;
revoke all on function public.enforce_single_default_address() from public, anon, authenticated;
drop trigger if exists trg_single_default_address on public.addresses;
create trigger trg_single_default_address
  before insert or update of is_default on public.addresses
  for each row when (new.is_default)
  execute function public.enforce_single_default_address();

create or replace function public.set_default_address(p_address_id uuid)
returns void
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then raise exception 'NOT_SIGNED_IN' using errcode = '28000'; end if;
  perform pg_advisory_xact_lock(hashtextextended(me::text, 914003));
  update public.addresses set is_default = false where user_id = me and is_default;
  update public.addresses set is_default = true where id = p_address_id and user_id = me;
  if not found then raise exception 'ADDRESS_NOT_YOURS' using errcode = '42501'; end if;
end;
$$;
revoke all on function public.set_default_address(uuid) from public, anon;
grant execute on function public.set_default_address(uuid) to authenticated;

-- Atomic rider availability: only an approved, KYC-complete rider can go online.
create or replace function public.set_rider_online(p_online boolean)
returns boolean
language plpgsql security definer
set search_path = public, pg_temp
as $$
declare
  me uuid := auth.uid();
begin
  if me is null then raise exception 'NOT_SIGNED_IN' using errcode = '28000'; end if;
  if coalesce(p_online, false) and not public.is_delivery_partner() then
    raise exception 'RIDER_NOT_APPROVED' using errcode = '42501';
  end if;
  perform pg_advisory_xact_lock(hashtextextended(me::text, 914004));
  update public.profiles set is_online = coalesce(p_online, false) where id = me;
  update public.delivery_partners set is_online = coalesce(p_online, false) where id = me;
  return coalesce(p_online, false);
end;
$$;
revoke all on function public.set_rider_online(boolean) from public, anon;
grant execute on function public.set_rider_online(boolean) to authenticated;
