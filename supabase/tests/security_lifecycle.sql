-- Behavioural tests for 20261210120000 (wallet, commission, KYC/rider gate,
-- transactional cancel, proof-delivery earnings, promo delete, default address).
-- Runs against the scratch database in check_migrations.sh and rolls back.
-- Never run this against the live project.

create or replace function pg_temp.sl_as(p_uid uuid) returns void language plpgsql as $$
begin
  perform set_config('request.jwt.claim.sub', coalesce(p_uid::text, ''), false);
  perform set_config('request.jwt.claim.role', 'authenticated', false);
end $$;

create or replace function pg_temp.sl_err(p_uid uuid, stmt text, code text) returns void
language plpgsql as $$
begin
  perform pg_temp.sl_as(p_uid);
  begin
    execute 'set local role authenticated';
    execute stmt;
    execute 'reset role';
    raise exception 'EXPECTED % BUT SUCCEEDED: %', code, stmt;
  exception when others then
    execute 'reset role';
    if sqlerrm not like code || '%' and sqlstate <> code then
      raise exception 'EXPECTED % BUT GOT % (SQLSTATE %): %', code, sqlerrm, sqlstate, stmt;
    end if;
  end;
end $$;

create or replace function pg_temp.sl_ok(p_uid uuid, stmt text) returns void
language plpgsql as $$
begin
  perform pg_temp.sl_as(p_uid);
  execute 'set local role authenticated';
  execute stmt;
  execute 'reset role';
end $$;

create or replace function pg_temp.sl_assert(cond boolean, msg text) returns void
language plpgsql as $$
begin
  if not coalesce(cond, false) then
    raise exception 'ASSERT FAILED: %', msg;
  end if;
end $$;

begin;

insert into auth.users (id, email) values
  ('10000000-0000-0000-0000-000000000001', 'cust@sl.test'),
  ('10000000-0000-0000-0000-000000000002', 'seller@sl.test'),
  ('10000000-0000-0000-0000-000000000003', 'rider@sl.test'),
  ('10000000-0000-0000-0000-000000000004', 'admin@sl.test'),
  ('10000000-0000-0000-0000-000000000005', 'stranger@sl.test');
update public.profiles set role = 'seller' where id = '10000000-0000-0000-0000-000000000002';
update public.profiles set role = 'delivery' where id = '10000000-0000-0000-0000-000000000003';
update public.profiles set role = 'admin' where id = '10000000-0000-0000-0000-000000000004';

-- ---------------------------------------------------------------- 1. wallet
insert into public.wallet_transactions (user_id, title, amount, type) values
  ('10000000-0000-0000-0000-000000000001', 'Referral credit', 50, 'CREDIT');

-- negative DEBIT cannot be written by a client (grant + policy gone)
select pg_temp.sl_err('10000000-0000-0000-0000-000000000001',
  $q$insert into public.wallet_transactions (user_id, title, amount, type)
     values ('10000000-0000-0000-0000-000000000001', 'mint', -500, 'DEBIT')$q$,
  '42501');
-- even the table owner / service role cannot write a non-positive amount
select pg_temp.sl_assert(
  exists (select 1 from pg_constraint where conname = 'wallet_transactions_amount_positive'),
  'positive amount check exists');
do $$ begin
  begin
    insert into public.wallet_transactions (user_id, title, amount, type)
    values ('10000000-0000-0000-0000-000000000001', 'bad', 0, 'CREDIT');
    raise exception 'zero credit accepted';
  exception when check_violation then null;
  end;
  begin
    insert into public.wallet_transactions (user_id, title, amount, type)
    values ('10000000-0000-0000-0000-000000000001', 'bad', -10, 'DEBIT');
    raise exception 'negative debit accepted';
  exception when check_violation then null;
  end;
end $$;

select pg_temp.sl_err('10000000-0000-0000-0000-000000000005',
  $q$select public.wallet_debit('10000000-0000-0000-0000-000000000001', 10, 'steal')$q$,
  'Not your wallet');
select pg_temp.sl_err('10000000-0000-0000-0000-000000000001',
  $q$select public.wallet_debit('10000000-0000-0000-0000-000000000001', -10, 'mint')$q$,
  'INVALID_AMOUNT');
select pg_temp.sl_err('10000000-0000-0000-0000-000000000001',
  $q$select public.wallet_debit('10000000-0000-0000-0000-000000000001', 60, 'too much')$q$,
  'INSUFFICIENT_BALANCE');
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000001',
  $q$select public.wallet_debit('10000000-0000-0000-0000-000000000001', 20, 'order')$q$);
select pg_temp.sl_assert(public._wallet_balance('10000000-0000-0000-0000-000000000001') = 30,
  'wallet balance after 50 credit - 20 debit must be 30');

-- ------------------------------------------- 2. seller commission & KYC gate
select pg_temp.sl_err('10000000-0000-0000-0000-000000000002',
  $q$insert into public.sellers (id, business_name, owner_name, email, commission_percent)
     values ('10000000-0000-0000-0000-000000000002', 'Shop', 'Owner', 'seller@sl.test', 0)$q$,
  'Review status and commission are set by the platform');
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000002',
  $q$insert into public.sellers (id, business_name, owner_name, email)
     values ('10000000-0000-0000-0000-000000000002', 'Shop', 'Owner', 'seller@sl.test')$q$);
update public.sellers set commission_percent = 12 where id = '10000000-0000-0000-0000-000000000002';
select pg_temp.sl_err('10000000-0000-0000-0000-000000000002',
  $q$update public.sellers set commission_percent = 0 where id = '10000000-0000-0000-0000-000000000002'$q$,
  'Only an admin may change commission_percent');
select pg_temp.sl_err('10000000-0000-0000-0000-000000000002',
  $q$update public.sellers set status = 'APPROVED' where id = '10000000-0000-0000-0000-000000000002'$q$,
  'Only the review RPCs may change status/rejection_reason');
-- admin cannot approve without verified KYC either
select pg_temp.sl_err('10000000-0000-0000-0000-000000000004',
  $q$select public.admin_review_account('seller', '10000000-0000-0000-0000-000000000002', 'APPROVED')$q$,
  'KYC_NOT_VERIFIED:');
insert into public.seller_documents (seller_id, doc_type, file_url, status) values
  ('10000000-0000-0000-0000-000000000002', 'PAN', 's/PAN.jpg', 'VERIFIED'),
  ('10000000-0000-0000-0000-000000000002', 'BANK_PROOF', 's/BANK.jpg', 'VERIFIED'),
  ('10000000-0000-0000-0000-000000000002', 'ADDRESS_PROOF', 's/ADDR.jpg', 'VERIFIED');
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000004',
  $q$select public.admin_review_account('seller', '10000000-0000-0000-0000-000000000002', 'APPROVED')$q$);
select pg_temp.sl_assert(public.can_sell('10000000-0000-0000-0000-000000000002'),
  'approved seller with verified docs can sell');
select pg_temp.sl_assert((select status::text from public.sellers where id = '10000000-0000-0000-0000-000000000002') = 'APPROVED',
  'seller mirror status updated by admin_review_account');

-- rider: role flip alone is not enough; admin_review_account requires real docs
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000003',
  $q$insert into public.delivery_partners (id, full_name, email)
     values ('10000000-0000-0000-0000-000000000003', 'Rider', 'rider@sl.test')$q$);
select pg_temp.sl_as('10000000-0000-0000-0000-000000000003');
select pg_temp.sl_assert(not public.is_delivery_partner(), 'unapproved rider must fail is_delivery_partner');
select pg_temp.sl_err('10000000-0000-0000-0000-000000000003',
  $q$select public.set_rider_online(true)$q$, 'RIDER_NOT_APPROVED');
select pg_temp.sl_err('10000000-0000-0000-0000-000000000004',
  $q$select public.admin_review_account('delivery', '10000000-0000-0000-0000-000000000003', 'APPROVED')$q$,
  'KYC_NOT_VERIFIED:');
insert into public.delivery_partner_documents (partner_id, doc_type, file_url, status) values
  ('10000000-0000-0000-0000-000000000003', 'PAN', 'r/PAN.jpg', 'VERIFIED'),
  ('10000000-0000-0000-0000-000000000003', 'BANK_PROOF', 'r/BANK.jpg', 'VERIFIED'),
  ('10000000-0000-0000-0000-000000000003', 'DRIVING_LICENCE', 'r/DL.jpg', 'VERIFIED'),
  ('10000000-0000-0000-0000-000000000003', 'AADHAAR', 'r/AADHAAR.jpg', 'VERIFIED');
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000004',
  $q$select public.admin_review_account('delivery', '10000000-0000-0000-0000-000000000003', 'APPROVED')$q$);
select pg_temp.sl_as('10000000-0000-0000-0000-000000000003');
select pg_temp.sl_assert(public.is_delivery_partner(), 'approved rider with verified rider docs passes');
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000003', $q$select public.set_rider_online(true)$q$);

-- ------------------------------------- 3. order money + part-wallet cancel
insert into public.categories (id, name) values ('20000000-0000-0000-0000-000000000001', 'Grocery');
insert into public.products (id, seller_id, category_id, name, price, stock) values
  ('20000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000002',
   '20000000-0000-0000-0000-000000000001', 'Rice', 100, 4);
insert into public.product_variants (id, product_id, name, price, stock_qty) values
  ('20000000-0000-0000-0000-000000000003', '20000000-0000-0000-0000-000000000002', '5 kg', 450, 3);
-- simulate the stock reservation place_order made
update public.products set stock = stock - 2 where id = '20000000-0000-0000-0000-000000000002';
update public.product_variants set stock_qty = stock_qty - 2 where id = '20000000-0000-0000-0000-000000000003';

-- goods 200, delivery 20, tip 10, wallet 30 already redeemed -> payable 200.
insert into public.orders (
  id, customer_id, seller_id, status, payment_method, payment_id, payment_status,
  subtotal, discount, delivery_fee, tip, wallet_used, total_amount
) values (
  '30000000-0000-0000-0000-000000000001',
  '10000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002',
  'confirmed', 'upi', 'pay_sl_1', 'paid',
  200, 0, 20, 10, 30, 200
);
insert into public.order_items (order_id, product_id, variant_id, quantity, price_at_purchase, product_name)
values ('30000000-0000-0000-0000-000000000001', '20000000-0000-0000-0000-000000000002',
        '20000000-0000-0000-0000-000000000003', 2, 100, 'Rice');

do $$
declare col text;
begin
  foreach col in array array['seller_payout', 'commission_amount', 'subtotal', 'discount'] loop
    perform pg_temp.sl_err('10000000-0000-0000-0000-000000000002',
      format($q$update public.orders set %I = 1 where id = '30000000-0000-0000-0000-000000000001'$q$, col),
      'Order amounts cannot be changed');
  end loop;
end $$;
select pg_temp.sl_err('10000000-0000-0000-0000-000000000005',
  $q$select public.cancel_order('30000000-0000-0000-0000-000000000001', 'not mine')$q$,
  'NOT_ALLOWED');

select pg_temp.sl_ok('10000000-0000-0000-0000-000000000001',
  $q$select public.cancel_order('30000000-0000-0000-0000-000000000001', 'ordered twice')$q$);
select pg_temp.sl_assert((select stock from public.products where id = '20000000-0000-0000-0000-000000000002') = 4,
  'product stock restored');
select pg_temp.sl_assert((select stock_qty from public.product_variants where id = '20000000-0000-0000-0000-000000000003') = 3,
  'variant stock restored');
select pg_temp.sl_assert(public._wallet_balance('10000000-0000-0000-0000-000000000001') = 60,
  'wallet refunded exactly wallet_used once (30 + 30 = 60)');
select pg_temp.sl_assert(
  (select gateway_refund_due from public.order_cancellations
   where order_id = '30000000-0000-0000-0000-000000000001') = 200,
  'gateway refund due is net payable 200, not 200 - 30');
select pg_temp.sl_assert(
  (select payment_status::text from public.orders where id = '30000000-0000-0000-0000-000000000001') = 'refund_pending',
  'online cancel marks refund_pending');

-- idempotent retry: no second stock restore or wallet credit
select pg_temp.sl_assert(
  public._cancel_order('30000000-0000-0000-0000-000000000001',
    '10000000-0000-0000-0000-000000000001', 'customer', 'retry') = 'already_cancelled',
  'retry returns already_cancelled');
select pg_temp.sl_assert((select stock from public.products where id = '20000000-0000-0000-0000-000000000002') = 4,
  'retry did not restore stock twice');
select pg_temp.sl_assert(public._wallet_balance('10000000-0000-0000-0000-000000000001') = 60,
  'retry did not refund wallet twice');
select pg_temp.sl_assert((select count(*) from public.order_cancellations
  where order_id = '30000000-0000-0000-0000-000000000001') = 1, 'one cancellation audit row');

-- COD cancel owes no gateway refund
insert into public.orders (id, customer_id, seller_id, status, payment_method, payment_status, total_amount)
values ('30000000-0000-0000-0000-000000000002',
  '10000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002',
  'pending', 'cod', 'pending', 120);
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000002',
  $q$select public.cancel_order('30000000-0000-0000-0000-000000000002', 'out of stock')$q$);
select pg_temp.sl_assert(
  (select gateway_refund_due from public.order_cancellations
   where order_id = '30000000-0000-0000-0000-000000000002') = 0,
  'COD cancel has zero gateway refund');
select pg_temp.sl_assert(
  (select cancelled_by_role from public.order_cancellations
   where order_id = '30000000-0000-0000-0000-000000000002') = 'seller',
  'seller cancel recorded as seller');

-- -------------------- 4. proof delivery + commission + idempotent rider pay
insert into public.orders (
  id, customer_id, seller_id, delivery_id, status, payment_method, payment_id, payment_status,
  subtotal, discount, delivery_fee, tip, wallet_used, total_amount
) values (
  '30000000-0000-0000-0000-000000000003',
  '10000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002',
  '10000000-0000-0000-0000-000000000003', 'ready_for_pickup', 'upi', 'pay_sl_3', 'paid',
  200, 20, 20, 20, 30, 190
);
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000003',
  $q$update public.orders set status = 'out_for_delivery' where id = '30000000-0000-0000-0000-000000000003'$q$);
update public.delivery_proofs set verification_code = 'ABC123'
where order_id = '30000000-0000-0000-0000-000000000003';
insert into storage.buckets (id, name, public) values ('delivery-proofs', 'delivery-proofs', false)
on conflict (id) do nothing;
insert into storage.objects (id, bucket_id, name, owner) values (
  '40000000-0000-0000-0000-000000000001', 'delivery-proofs',
  '10000000-0000-0000-0000-000000000003/30000000-0000-0000-0000-000000000003/proof.jpg',
  '10000000-0000-0000-0000-000000000003');

insert into public.delivery_runs (id, partner_id, status) values
  ('50000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000003', 'active');
insert into public.delivery_run_stops (
  run_id, order_id, kind, sequence, status, title, address, lat, lng, completed_at
) values
  ('50000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000003',
   'pickup', 1, 'done', 'Shop', 'Addr', 30.9000, 75.8500, now() - interval '10 minutes'),
  ('50000000-0000-0000-0000-000000000001', '30000000-0000-0000-0000-000000000003',
   'drop', 2, 'done', 'Home', 'Addr', 30.9100, 75.8500, now());

-- client can no longer self-insert a 'Delivery fee' earning
select pg_temp.sl_err('10000000-0000-0000-0000-000000000003',
  $q$insert into public.delivery_earnings (partner_id, order_id, amount, note)
     values ('10000000-0000-0000-0000-000000000003', '30000000-0000-0000-0000-000000000003', 999, 'Delivery fee')$q$,
  '42501');

-- This rolled back with 42P01 (new.order_id) before the fix.
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000003',
  $q$select public.complete_delivery_with_proof(
    '30000000-0000-0000-0000-000000000003', 'abc123',
    '10000000-0000-0000-0000-000000000003/30000000-0000-0000-0000-000000000003/proof.jpg')$q$);
select pg_temp.sl_assert(
  (select status from public.orders where id = '30000000-0000-0000-0000-000000000003') = 'delivered'
  and (select delivered_at from public.orders where id = '30000000-0000-0000-0000-000000000003') is not null,
  'proof completion delivered the order and stamped delivered_at');

-- net goods = subtotal 200 - discount 20 = 180 (wallet 30 does NOT cut seller pay);
-- 12% commission = 21.60, payout = 158.40.
select pg_temp.sl_assert(
  (select commission_amount from public.orders where id = '30000000-0000-0000-0000-000000000003') = 21.60
  and (select seller_payout from public.orders where id = '30000000-0000-0000-0000-000000000003') = 158.40,
  'commission computed on net goods before wallet');

select pg_temp.sl_assert(
  (select count(*) from public.delivery_earnings where order_id = '30000000-0000-0000-0000-000000000003') = 4,
  'base + distance + on-time bonus + tip written once');
select pg_temp.sl_assert(
  (select amount from public.delivery_earnings
   where order_id = '30000000-0000-0000-0000-000000000003' and component = 'base') = 15,
  'base fee 15');
select pg_temp.sl_assert(
  (select amount from public.delivery_earnings
   where order_id = '30000000-0000-0000-0000-000000000003' and component = 'tip') = 20,
  'tip 20 credited once');
select pg_temp.sl_assert(
  (select amount from public.delivery_earnings
   where order_id = '30000000-0000-0000-0000-000000000003' and component = 'incentive') = 10,
  'on-time bonus 10');
select pg_temp.sl_assert(
  (select amount from public.delivery_earnings
   where order_id = '30000000-0000-0000-0000-000000000003' and component = 'distance') > 0,
  'positive distance pay');

select pg_temp.sl_assert(public._infinity_run_write_earnings('30000000-0000-0000-0000-000000000003') = 'written',
  'second writer call is a no-op');
select pg_temp.sl_assert(
  (select count(*) from public.delivery_earnings where order_id = '30000000-0000-0000-0000-000000000003') = 4,
  'earnings writer is idempotent per (order_id, component)');

-- ------------------------------------------------- 5. seller promotion DELETE
insert into public.products (id, seller_id, category_id, name, price, discount_price, stock) values
  ('20000000-0000-0000-0000-000000000010', '10000000-0000-0000-0000-000000000002',
   '20000000-0000-0000-0000-000000000001', 'Oil', 200, 190, 5);
insert into public.seller_promotions (id, seller_id, product_id, discount_percent) values
  ('60000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000002',
   '20000000-0000-0000-0000-000000000010', 25);
select pg_temp.sl_assert(
  (select discount_price from public.products where id = '20000000-0000-0000-0000-000000000010') = 150,
  'promo applied 25% off');
update public.seller_promotions set discount_percent = 50, original_discount_price = 1
where id = '60000000-0000-0000-0000-000000000001';
select pg_temp.sl_assert(
  (select discount_price from public.products where id = '20000000-0000-0000-0000-000000000010') = 100,
  'updated promo applied 50% off');
delete from public.seller_promotions where id = '60000000-0000-0000-0000-000000000001';
select pg_temp.sl_assert(
  (select discount_price from public.products where id = '20000000-0000-0000-0000-000000000010') = 190,
  'DELETE restored pre-promo discount 190 (not 150 and not forged 1)');

-- --------------------------------------------------- 6. one default address
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000001',
  $q$insert into public.addresses (id, user_id, full_address, is_default) values
     ('70000000-0000-0000-0000-000000000001', '10000000-0000-0000-0000-000000000001', 'First', true)$q$);
select pg_temp.sl_ok('10000000-0000-0000-0000-000000000001',
  $q$insert into public.addresses (id, user_id, full_address, is_default) values
     ('70000000-0000-0000-0000-000000000002', '10000000-0000-0000-0000-000000000001', 'Second', true)$q$);
select pg_temp.sl_assert(
  (select count(*) from public.addresses
   where user_id = '10000000-0000-0000-0000-000000000001' and is_default) = 1
  and (select is_default from public.addresses where id = '70000000-0000-0000-0000-000000000002'),
  'inserting a second default demotes the first atomically');
select pg_temp.sl_err('10000000-0000-0000-0000-000000000005',
  $q$select public.set_default_address('70000000-0000-0000-0000-000000000001')$q$,
  'ADDRESS_NOT_YOURS');

select pg_temp.sl_as(null);
rollback;
