
create or replace function public.can_see_order(o uuid)
returns boolean
language sql
security definer
volatile
as $$
  select exists (
    select 1 from public.orders
    where id = o and (
      customer_id = auth.uid()
      or public.is_store_owner(store_id)
      or seller_id = auth.uid()
      or id in (select public.my_delivery_order_ids())
    )
  ) or public.is_admin();
$$;\n