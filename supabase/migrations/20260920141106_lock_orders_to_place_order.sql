-- The single "ALL" policy on orders let a customer insert (and delete) their own
-- orders with any values. Split it: reading and updating stay as they were;
-- creating an order is no longer allowed for users, so the security-definer
-- place_order function (which prices everything itself) is the only way in.
drop policy if exists p_orders_involved on public.orders;

create policy p_orders_select on public.orders
  for select
  using (
    (customer_id = auth.uid()) or is_admin() or is_store_owner(store_id)
    or (seller_id = auth.uid())
    or (id in (select my_delivery_order_ids() as my_delivery_order_ids))
  );

create policy p_orders_update on public.orders
  for update
  using (
    (customer_id = auth.uid()) or is_admin() or is_store_owner(store_id)
    or (seller_id = auth.uid())
    or (id in (select my_delivery_order_ids() as my_delivery_order_ids))
  )
  with check (
    (customer_id = auth.uid()) or is_admin() or is_store_owner(store_id)
    or (seller_id = auth.uid())
  );

create policy p_orders_delete on public.orders
  for delete
  using (is_admin());

-- Order lines are written only by place_order too.
drop policy if exists p_orderitems_write on public.order_items;\n