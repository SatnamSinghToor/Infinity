-- Behavioural test for guard_order_status (20261203100000 + 20261210120000).
-- Applied by supabase/tools/check_migrations.sh to the scratch database after
-- the migration chain. Every block raises if the guard lets the wrong role
-- through. Never run this against the live project.

create or replace function pg_temp.as_user(p_uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', p_uid::text, false);
  perform set_config('request.jwt.claim.role', 'authenticated', false);
end $$;

-- Expect `stmt` (run as role `authenticated`, user p_uid) to raise `code`.
create or replace function pg_temp.expect_error(p_uid uuid, stmt text, code text) returns void
language plpgsql as $$
begin
  perform pg_temp.as_user(p_uid);
  begin
    execute 'set local role authenticated';
    execute stmt;
    execute 'reset role';
    raise exception 'EXPECTED % BUT SUCCEEDED: %', code, stmt;
  exception when others then
    execute 'reset role';
    if sqlerrm not like code || '%' then
      raise exception 'EXPECTED % BUT GOT %: %', code, sqlerrm, stmt;
    end if;
  end;
end $$;

create or replace function pg_temp.expect_ok(p_uid uuid, stmt text) returns void
language plpgsql as $$
begin
  perform pg_temp.as_user(p_uid);
  execute 'set local role authenticated';
  execute stmt;
  execute 'reset role';
end $$;

begin;
insert into auth.users (id, email) values
  ('11111111-1111-1111-1111-111111111111', 'customer@test'),
  ('22222222-2222-2222-2222-222222222222', 'seller@test'),
  ('33333333-3333-3333-3333-333333333333', 'rider@test'),
  ('44444444-4444-4444-4444-444444444444', 'unapproved-rider@test');
update public.profiles set role = 'seller'   where id = '22222222-2222-2222-2222-222222222222';
update public.profiles set role = 'delivery' where id in (
  '33333333-3333-3333-3333-333333333333', '44444444-4444-4444-4444-444444444444');

insert into public.delivery_partners (id, full_name, email, status) values
  ('33333333-3333-3333-3333-333333333333', 'Approved Rider', 'rider@test', 'APPROVED'),
  ('44444444-4444-4444-4444-444444444444', 'Pending Rider', 'unapproved-rider@test', 'PENDING_VERIFICATION');
insert into public.approval_requests (subject_type, user_id, status) values
  ('delivery', '33333333-3333-3333-3333-333333333333', 'approved');
insert into public.delivery_partner_documents (partner_id, doc_type, file_url, status)
select '33333333-3333-3333-3333-333333333333', d, 'rider/' || d::text || '.jpg', 'VERIFIED'
from unnest(array['PAN','BANK_PROOF','DRIVING_LICENCE','AADHAAR']::public.delivery_document_type[]) d;

insert into public.orders (id, customer_id, seller_id, status, total_amount) values
  ('aaaaaaaa-0000-0000-0000-000000000001',
   '11111111-1111-1111-1111-111111111111',
   '22222222-2222-2222-2222-222222222222', 'pending', 100);

-- customer: bare status UPDATEs are refused; cancellation goes through the RPC
select pg_temp.expect_error('11111111-1111-1111-1111-111111111111',
  $q$update public.orders set status = 'delivered' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$,
  'ORDER_STATUS_NOT_ALLOWED');
select pg_temp.expect_error('11111111-1111-1111-1111-111111111111',
  $q$update public.orders set status = 'confirmed' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$,
  'ORDER_STATUS_NOT_ALLOWED');
select pg_temp.expect_error('11111111-1111-1111-1111-111111111111',
  $q$update public.orders set delivery_id = '11111111-1111-1111-1111-111111111111' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$,
  'DELIVERY_ASSIGNMENT_LOCKED');
select pg_temp.expect_error('11111111-1111-1111-1111-111111111111',
  $q$update public.orders set status = 'cancelled' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$,
  'USE_CANCEL_ORDER');
select pg_temp.expect_ok('11111111-1111-1111-1111-111111111111',
  $q$select public.cancel_order('aaaaaaaa-0000-0000-0000-000000000001', 'changed my mind')$q$);
do $$ begin
  if (select status from public.orders where id = 'aaaaaaaa-0000-0000-0000-000000000001') <> 'cancelled'
     or not exists (select 1 from public.order_cancellations where order_id = 'aaaaaaaa-0000-0000-0000-000000000001') then
    raise exception 'cancel_order did not cancel + audit the order';
  end if;
end $$;
update public.orders set status = 'pending' where id = 'aaaaaaaa-0000-0000-0000-000000000001';

-- seller
select pg_temp.expect_error('22222222-2222-2222-2222-222222222222',
  $q$update public.orders set status = 'delivered' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$,
  'ORDER_STATUS_NOT_ALLOWED');
select pg_temp.expect_error('22222222-2222-2222-2222-222222222222',
  $q$update public.orders set status = 'cancelled' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$,
  'USE_CANCEL_ORDER');
select pg_temp.expect_ok('22222222-2222-2222-2222-222222222222',
  $q$update public.orders set status = 'confirmed' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$);
select pg_temp.expect_ok('22222222-2222-2222-2222-222222222222',
  $q$update public.orders set status = 'preparing' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$);
select pg_temp.expect_ok('22222222-2222-2222-2222-222222222222',
  $q$update public.orders set status = 'ready_for_pickup' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$);
select pg_temp.expect_error('11111111-1111-1111-1111-111111111111',
  $q$select public.cancel_order('aaaaaaaa-0000-0000-0000-000000000001', 'too late')$q$,
  'NOT_CANCELLABLE');

-- a role-flipped but unapproved rider is NOT a delivery partner: either RLS
-- filters the row out (UPDATE 0) or the trigger raises; either way no claim.
select pg_temp.as_user('44444444-4444-4444-4444-444444444444');
do $$ begin
  if public.is_delivery_partner() then
    raise exception 'unapproved rider passed is_delivery_partner()';
  end if;
end $$;
do $$ begin
  begin
    execute 'set local role authenticated';
    execute $q$update public.orders set delivery_id = '44444444-4444-4444-4444-444444444444'
                where id = 'aaaaaaaa-0000-0000-0000-000000000001' returning id$q$;
    execute 'reset role';
  exception when others then
    execute 'reset role';
    if sqlerrm not like 'DELIVERY_ASSIGNMENT_LOCKED%'
       and sqlerrm not like 'ORDER_STATUS_NOT_ALLOWED%'
       and sqlstate <> '42501' then
      raise;
    end if;
  end;
end $$;
do $$ begin
  if (select delivery_id from public.orders where id = 'aaaaaaaa-0000-0000-0000-000000000001') is not null then
    raise exception 'unapproved rider claimed a ready_for_pickup order';
  end if;
end $$;

-- approved, KYC-complete rider
select pg_temp.expect_ok('33333333-3333-3333-3333-333333333333',
  $q$update public.orders set delivery_id = '33333333-3333-3333-3333-333333333333' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$);
select pg_temp.expect_ok('33333333-3333-3333-3333-333333333333',
  $q$update public.orders set status = 'out_for_delivery' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$);
select pg_temp.expect_error('33333333-3333-3333-3333-333333333333',
  $q$update public.orders set status = 'cancelled' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$,
  'ORDER_STATUS_NOT_ALLOWED');
select pg_temp.expect_error('33333333-3333-3333-3333-333333333333',
  $q$update public.orders set status = 'delivered' where id = 'aaaaaaaa-0000-0000-0000-000000000001'$q$,
  'Delivery requires customer code and photo proof');

-- a SECURITY DEFINER function (how the server-side flows write) passes through
create or replace function public._guard_test_srv() returns void
language plpgsql security definer set search_path = public as $$
begin
  update public.orders set status = 'pending', delivery_id = null
   where id = 'aaaaaaaa-0000-0000-0000-000000000001';
end $$;
select pg_temp.expect_ok('11111111-1111-1111-1111-111111111111', 'select public._guard_test_srv()');
do $$ begin
  if (select status from public.orders where id = 'aaaaaaaa-0000-0000-0000-000000000001') <> 'pending' then
    raise exception 'server-side reset did not pass through the guard';
  end if;
end $$;
rollback;
