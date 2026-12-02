create table if not exists public.festivals (
  id uuid primary key default gen_random_uuid(),
  chip_label text not null,
  kicker text not null default 'CELEBRATE',
  title text not null,
  start_date date not null,
  end_date date not null,
  color_from text not null default '#FFD9A8',
  color_to text not null default '#FFF1DE',
  accent text not null default '#C4531A',
  is_active boolean not null default true,
  created_at timestamptz not null default now(),
  check (end_date >= start_date)
);

alter table public.festivals enable row level security;

create policy p_festivals_read on public.festivals for select to public using (true);
create policy p_festivals_write on public.festivals for all to public using (is_admin()) with check (is_admin());

insert into public.festivals (chip_label, kicker, title, start_date, end_date, color_from, color_to, accent) values
 ('Ganeshotsav', 'CELEBRATE', 'Ganesh Chaturthi', '2026-09-10', '2026-09-25', '#FFD9A8', '#FFF1DE', '#C4531A'),
 ('Navratri',    'CELEBRATE', 'Navratri & Dussehra', '2026-10-05', '2026-10-20', '#FFC9B8', '#FFEEE6', '#B23A12'),
 ('Karwa Chauth','CELEBRATE', 'Karwa Chauth', '2026-10-21', '2026-10-29', '#FFC7D1', '#FFEFF2', '#A31D3F'),
 ('Diwali',      'CELEBRATE', 'Diwali', '2026-10-30', '2026-11-11', '#FFE08A', '#FFF7DA', '#B45309'),
 ('Christmas',   'MERRY',     'Christmas', '2026-12-15', '2026-12-25', '#CDEBD3', '#EFFAF1', '#1E6B3A'),
 ('New Year',    'WELCOME',   'New Year 2027', '2026-12-26', '2027-01-02', '#D9DCFF', '#F0F1FF', '#3B3FA8'),
 ('Lohri',       'CELEBRATE', 'Lohri & Makar Sankranti', '2027-01-08', '2027-01-15', '#FFD9A8', '#FFF1DE', '#C4531A'),
 ('Republic Day','PROUDLY',   'Republic Day', '2027-01-20', '2027-01-26', '#FFD6B0', '#F1F8EC', '#1B5E20');\n