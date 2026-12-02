
alter policy p_orders_involved on public.orders
using (
  customer_id = auth.uid()
  or is_admin()
  or is_store_owner(store_id)
  or seller_id = auth.uid()
  or id in (select my_delivery_order_ids())
)
with check (
  customer_id = auth.uid()
  or is_admin()
  or is_store_owner(store_id)
  or seller_id = auth.uid()
);\n