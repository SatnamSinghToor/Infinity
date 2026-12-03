-- CartProvider upserts with onConflict: 'customer_id,product_id,variant_id'.
-- That only works if Postgres has a unique constraint on exactly those
-- columns, and because variant_id is NULL for products without variants it
-- has to be NULLS NOT DISTINCT (Postgres 15+) or two NULLs never collide
-- and every re-add inserts a second line.
--
-- The live project already has this constraint (added by hand). This
-- migration records it so a fresh database gets it too, and squashes any
-- duplicates that may exist first so the constraint can be created.

do $$
begin
  if exists (
    select 1 from pg_constraint
    where conname = 'cart_items_customer_product_variant_key'
      and conrelid = 'public.cart_items'::regclass
  ) then
    return;
  end if;

  -- Merge duplicate lines: keep the newest row, add the quantities up.
  with ranked as (
    select id, customer_id, product_id, variant_id, quantity, qty,
           row_number() over (
             partition by customer_id, product_id, variant_id
             order by created_at desc nulls last, id desc) as rn,
           sum(quantity) over (partition by customer_id, product_id, variant_id) as total_quantity,
           sum(qty)      over (partition by customer_id, product_id, variant_id) as total_qty
    from public.cart_items
    where customer_id is not null and product_id is not null
  ), keep as (
    update public.cart_items c
       set quantity = r.total_quantity,
           qty      = r.total_qty
      from ranked r
     where c.id = r.id and r.rn = 1
     returning c.id
  )
  delete from public.cart_items c
   using ranked r
   where c.id = r.id and r.rn > 1;

  alter table public.cart_items
    add constraint cart_items_customer_product_variant_key
    unique nulls not distinct (customer_id, product_id, variant_id);
end $$;
