-- DugguStore 007: cart_items ko naye app schema se compatible banao
-- SQL Editor me run karo.

alter table public.cart_items add column if not exists user_id uuid\n;\nalter table public.cart_items add column if not exists variant_id uuid\n;\nalter table public.cart_items add column if not exists qty int not null default 1\n;\n-- purane NOT NULL constraints hatao (purane columns ab optional)
do $$ begin
  if exists (select 1 from information_schema.columns
             where table_schema = 'public' and table_name = 'cart_items'
             and column_name = 'customer_id' and is_nullable = 'NO') then
    alter table public.cart_items alter column customer_id drop not null;
  end if;
  if exists (select 1 from information_schema.columns
             where table_schema = 'public' and table_name = 'cart_items'
             and column_name = 'product_id' and is_nullable = 'NO') then
    alter table public.cart_items alter column product_id drop not null;
  end if;
end $$\n;\n-- embed query ke liye FK (agar nahi hai)
do $$ begin
  if not exists (select 1 from pg_constraint where conname = 'cart_items_variant_id_fkey') then
    alter table public.cart_items
      add constraint cart_items_variant_id_fkey
      foreign key (variant_id) references public.product_variants(id) on delete cascade;
  end if;
end $$\n