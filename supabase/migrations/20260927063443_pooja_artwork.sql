create table if not exists public.pooja_artwork (
  festival_id uuid primary key references public.festivals (id) on delete cascade,
  thali_image_url text,
  thali_button text,
  thali_terms text[],
  bhog_kicker text,
  bhog_title text,
  bhog_subtitle text,
  bhog_image_url text,
  tiles jsonb,
  updated_at timestamptz not null default now()
);

alter table public.pooja_artwork enable row level security;

drop policy if exists pooja_artwork_read on public.pooja_artwork;
create policy pooja_artwork_read on public.pooja_artwork
  for select to anon, authenticated
  using (true);

drop policy if exists pooja_artwork_admin_insert on public.pooja_artwork;
create policy pooja_artwork_admin_insert on public.pooja_artwork
  for insert to authenticated
  with check (public.is_admin());

drop policy if exists pooja_artwork_admin_update on public.pooja_artwork;
create policy pooja_artwork_admin_update on public.pooja_artwork
  for update to authenticated
  using (public.is_admin())
  with check (public.is_admin());

drop policy if exists pooja_artwork_admin_delete on public.pooja_artwork;
create policy pooja_artwork_admin_delete on public.pooja_artwork
  for delete to authenticated
  using (public.is_admin());\n