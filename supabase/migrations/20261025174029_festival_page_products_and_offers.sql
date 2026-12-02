-- Theme extras on festivals
alter table public.festivals
  add column if not exists theme_emoji text,
  add column if not exists subtitle text,
  add column if not exists text_color text not null default '#1F1F1F';

-- Products shown on a festival's page
create table if not exists public.festival_products (
  festival_id uuid not null references public.festivals(id) on delete cascade,
  product_id  uuid not null references public.products(id) on delete cascade,
  sort_order  integer not null default 0,
  badge_label text,
  is_active   boolean not null default true,
  created_at  timestamptz not null default now(),
  primary key (festival_id, product_id)
);
create index if not exists festival_products_festival_sort_idx on public.festival_products (festival_id, sort_order);
create index if not exists festival_products_product_idx on public.festival_products (product_id);

-- Offer cards shown on a festival's page
create table if not exists public.festival_offers (
  id uuid primary key default gen_random_uuid(),
  festival_id uuid not null references public.festivals(id) on delete cascade,
  title text not null,
  subtitle text,
  discount_label text,
  coupon_code text,
  color_from text,
  color_to text,
  accent text,
  cta_label text not null default 'SHOP NOW',
  sort_order integer not null default 0,
  is_active boolean not null default true,
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz not null default now()
);
create index if not exists festival_offers_festival_sort_idx on public.festival_offers (festival_id, sort_order);

alter table public.festival_products enable row level security;
alter table public.festival_offers enable row level security;

create policy p_festival_products_read on public.festival_products for select using (is_active);
create policy p_festival_products_write on public.festival_products for all using (is_admin()) with check (is_admin());
create policy p_festival_offers_read on public.festival_offers for select using (is_active);
create policy p_festival_offers_write on public.festival_offers for all using (is_admin()) with check (is_admin());

-- One call returns everything the festival page needs
create or replace function public.festival_page(p_festival_id uuid)
returns jsonb
language sql
stable
security invoker
set search_path = public
as $$
  select jsonb_build_object(
    'festival', to_jsonb(f),
    'offers', coalesce((
      select jsonb_agg(to_jsonb(o) order by o.sort_order, o.created_at)
      from public.festival_offers o
      where o.festival_id = f.id and o.is_active
        and (o.starts_at is null or o.starts_at <= now())
        and (o.ends_at is null or o.ends_at >= now())
    ), '[]'::jsonb),
    'products', coalesce((
      select jsonb_agg(jsonb_build_object(
        'id', p.id, 'name', p.name, 'brand', p.brand, 'unit', p.unit,
        'price', p.price, 'discount_price', p.discount_price, 'mrp', p.mrp,
        'image_url', p.image_url, 'cutout_image_url', p.cutout_image_url,
        'rating', p.rating, 'stock', p.stock, 'badge_label', fp.badge_label
      ) order by fp.sort_order, p.name)
      from public.festival_products fp
      join public.products p on p.id = fp.product_id
      where fp.festival_id = f.id and fp.is_active
        and p.is_active and p.is_approved is true and p.stock > 0
    ), '[]'::jsonb),
    'max_discount_percent', (
      select max(round((1 - coalesce(p.discount_price, p.price) / nullif(p.mrp, 0)) * 100))
      from public.festival_products fp
      join public.products p on p.id = fp.product_id
      where fp.festival_id = f.id and fp.is_active
        and p.is_active and p.is_approved is true and p.stock > 0
        and p.mrp > coalesce(p.discount_price, p.price)
    )
  )
  from public.festivals f
  where f.id = p_festival_id and f.is_active;
$$;
grant execute on function public.festival_page(uuid) to anon, authenticated;

-- Theme emoji / subtitle per festival
update public.festivals set theme_emoji = v.e, subtitle = v.s
from (values
  ('Karwa Chauth','🌙','Chand ki pooja ka poora saaman'),
  ('Diwali','🪔','Diye, mithai, pooja aur gifts'),
  ('Navratri & Dussehra','🔱','Vrat aur pooja essentials'),
  ('Ganesh Chaturthi','🐘','Bappa ke liye bhog aur decor'),
  ('Lohri & Makar Sankranti','🔥','Til, gajak, revdi aur dry fruits'),
  ('Christmas','🎄','Chocolates, gifts aur party treats'),
  ('New Year 2027','🎆','Party snacks, drinks aur gifts'),
  ('Republic Day','🇮🇳','Tiranga treats aur snacks')
) as v(t, e, s)
where festivals.title = v.t;

-- Seed real products by category (max 24 per festival, best discount first)
with m(festival_title, cat) as (values
  ('Karwa Chauth','Makeup'),('Karwa Chauth','Pooja Essentials'),('Karwa Chauth','Sweets & Mithai'),
  ('Karwa Chauth','Keepsakes'),('Karwa Chauth','Gift Sets & Hampers'),('Karwa Chauth','Lighting & Candles'),
  ('Diwali','Sweets & Mithai'),('Diwali','Pooja Essentials'),('Diwali','Lighting & Candles'),
  ('Diwali','Idols & Decor'),('Diwali','Gift Sets & Hampers'),('Diwali','Dry Fruits & Cereals'),
  ('Diwali','Chocolates & Biscuits'),('Diwali','Sweets & Chocolates'),('Diwali','Wall & Home Accents'),
  ('Navratri & Dussehra','Pooja Essentials'),('Navratri & Dussehra','Bhog & Cooking'),
  ('Navratri & Dussehra','Idols & Decor'),('Navratri & Dussehra','Dry Fruits & Cereals'),
  ('Navratri & Dussehra','Sweets & Mithai'),
  ('Ganesh Chaturthi','Pooja Essentials'),('Ganesh Chaturthi','Sweets & Mithai'),
  ('Ganesh Chaturthi','Idols & Decor'),('Ganesh Chaturthi','Bhog & Cooking'),
  ('Lohri & Makar Sankranti','Dry Fruits & Cereals'),('Lohri & Makar Sankranti','Sweets & Mithai'),
  ('Lohri & Makar Sankranti','Bhog & Cooking'),
  ('Christmas','Chocolates & Biscuits'),('Christmas','Sweets & Chocolates'),
  ('Christmas','Gift Sets & Hampers'),('Christmas','Toys & Games'),('Christmas','Lighting & Candles'),
  ('New Year 2027','Chocolates & Biscuits'),('New Year 2027','Gift Sets & Hampers'),
  ('New Year 2027','Chips & Namkeen'),('New Year 2027','Drinks & Juices'),
  ('Republic Day','Sweets & Chocolates'),('Republic Day','Chips & Namkeen'),('Republic Day','Drinks & Juices')
),
cand as (
  select distinct f.id as festival_id, p.id as product_id,
         coalesce(p.discount_price, p.price) / nullif(p.mrp, 0) as ratio, p.created_at
  from m
  join public.festivals f on f.title = m.festival_title
  join public.categories c on c.name = m.cat
  join public.products p on p.category_id = c.id
  where p.is_active and p.is_approved is true and p.stock > 0
),
ranked as (
  select festival_id, product_id,
         row_number() over (partition by festival_id order by ratio asc nulls last, created_at desc) as rn
  from cand
)
insert into public.festival_products (festival_id, product_id, sort_order)
select festival_id, product_id, rn from ranked where rn <= 24
on conflict do nothing;\n