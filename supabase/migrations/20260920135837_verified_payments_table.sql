-- One row per online payment whose Razorpay signature the server has checked.
-- Only the service role (the verify-razorpay-payment function) writes here, and
-- only SECURITY DEFINER functions read it: no app user can touch it.
create table if not exists public.verified_payments (
  payment_id        text primary key,
  razorpay_order_id text not null,
  user_id           uuid not null references auth.users(id) on delete cascade,
  amount_paise      integer not null check (amount_paise > 0),
  created_at        timestamptz not null default now(),
  consumed_at       timestamptz
);

alter table public.verified_payments enable row level security;
revoke all on public.verified_payments from anon, authenticated;\n