-- Riders could only see orders listed for them in delivery_assignments, but
-- the app finds work as "ready_for_pickup with no rider yet" and claims it
-- by setting orders.delivery_id. So the Available list was always empty and
-- Accept could never write. These let a delivery partner see the open pool
-- and their own runs, and take an unclaimed run or move their own along.
-- Money columns stay locked by protect_order_money.
create policy orders_rider_select on public.orders
  for select to authenticated
  using (
    public.is_delivery_partner()
    and ((status = 'ready_for_pickup' and delivery_id is null)
         or delivery_id = (select auth.uid()))
  );

create policy orders_rider_update on public.orders
  for update to authenticated
  using (
    public.is_delivery_partner()
    and ((status = 'ready_for_pickup' and delivery_id is null)
         or delivery_id = (select auth.uid()))
  )
  with check (delivery_id = (select auth.uid()));\n