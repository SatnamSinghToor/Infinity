-- The rider's multi-stop road route can publish an updated per-order ETA.
alter table public.delivery_tracking
  add column if not exists eta_minutes integer
  check (eta_minutes is null or eta_minutes between 0 and 1440);
