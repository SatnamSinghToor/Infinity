alter table public.festivals add column if not exists show_pooja boolean not null default false;
update public.festivals set show_pooja = true where chip_label in ('Ganeshotsav','Navratri','Karwa Chauth','Diwali','Lohri');
