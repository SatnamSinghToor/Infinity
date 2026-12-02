create table if not exists public.festival_page_artwork (
  id uuid primary key default gen_random_uuid(),
  festival_id uuid not null references public.festivals(id) on delete cascade,
  category_id uuid not null references public.categories(id) on delete cascade,
  image_url text not null,
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  unique (festival_id, category_id)
);
alter table public.festival_page_artwork enable row level security;
drop policy if exists "public read festival_page_artwork" on public.festival_page_artwork;
create policy "public read festival_page_artwork" on public.festival_page_artwork for select using (true);\n