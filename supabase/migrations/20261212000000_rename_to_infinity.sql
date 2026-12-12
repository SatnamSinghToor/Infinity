do $mig$
declare f record;
begin
  for f in
    select p.oid from pg_proc p
    join pg_namespace n on n.oid = p.pronamespace
    where n.nspname = 'public' and p.prokind in ('f','p') and p.prosrc ilike '%duggu%'
  loop
    execute replace(replace(pg_get_functiondef(f.oid),
      'duggu.server_side', 'infinity.server_side'), 'Duggu', 'Infinity');
  end loop;
end
$mig$;
