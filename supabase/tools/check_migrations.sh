#!/usr/bin/env bash
# Applies every file in supabase/migrations/ in order against a throwaway
# PostgreSQL database and stops at the first one that fails.
#
# This catches what the Supabase dashboard cannot: a migration that ALTERs a
# table nobody created, a function body that no longer parses, a chain that
# only ever worked because the live project already had the pieces. It runs
# in CI (see .github/workflows) against a plain postgres service, and locally
# against any Postgres you have:
#
#   DATABASE_URL=postgres://postgres:postgres@localhost:5432/postgres \
#     supabase/tools/check_migrations.sh
#
# No Docker or Supabase CLI needed. auth/storage/vault are stubbed by
# supabase_stub.sql — see the caveats at the top of that file.
set -euo pipefail

here="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
root="$(cd "$here/../.." && pwd)"
: "${DATABASE_URL:?set DATABASE_URL to a postgres:// URL of a database you can drop tables in}"
PSQL=(psql "$DATABASE_URL" -v ON_ERROR_STOP=1 -q -X)
# Each migration runs as ONE transaction, like the Supabase CLI applies them.
PSQL_TX=("${PSQL[@]}" --single-transaction)

# Fresh schema every run.
"${PSQL[@]}" -c "drop schema if exists public cascade; create schema public;
  drop schema if exists auth cascade; drop schema if exists storage cascade;
  drop schema if exists vault cascade; drop schema if exists net cascade;
  drop schema if exists extensions cascade;
  drop publication if exists supabase_realtime;" >/dev/null

"${PSQL[@]}" -f "$here/supabase_stub.sql" >/dev/null

count=0
for file in $(ls "$root"/supabase/migrations/*.sql | sort); do
  name="$(basename "$file")"
  if ! out=$("${PSQL_TX[@]}" -f "$file" 2>&1 >/dev/null); then
    echo "FAILED  $name"
    echo "$out" | sed 's/^/    /'
    exit 1
  fi
  count=$((count + 1))
done

echo "OK  $count migrations applied cleanly"

# What the app queries must exist once the chain has run.
missing=$("${PSQL[@]}" -At -c "
  with wanted(name) as (values
    ('profiles'),('addresses'),('stores'),('categories'),('products'),('product_variants'),
    ('cart_items'),('orders'),('order_items'),('wallet_transactions'),('reviews'),
    ('banners'),('notifications'),('wishlist_items'),('coupons'),('coupon_usages'),
    ('sellers'),('delivery_partners'),('delivery_earnings'),('delivery_tracking'),
    ('delivery_ratings'),('order_issues'),('return_requests'),('payment_methods'),
    ('stock_alerts'),('brands'),('sponsored_slots'),('device_tokens'),('app_errors'),
    ('app_events'),('app_feedback'),('support_messages'),('payout_requests'),
    ('verified_payments'),('festivals'),('reorder_schedules'),('loyalty_wallets'),
    ('loyalty_ledger'),('seller_promotions'),('delivery_proofs'),('risk_alerts'))
  select string_agg(name, ', ' order by name) from wanted
  where to_regclass('public.' || name) is null;")
if [ -n "$missing" ]; then
  echo "FAILED  tables the app uses are not created by the chain: $missing"
  exit 1
fi
echo "OK  every table the app queries exists"

# Behavioural tests against the migrated schema (each file is self-contained
# and rolls itself back).
for test in "$root"/supabase/tests/*.sql; do
  [ -e "$test" ] || continue
  if ! out=$("${PSQL[@]}" -f "$test" 2>&1 >/dev/null); then
    echo "FAILED  test $(basename "$test")"
    echo "$out" | sed 's/^/    /'
    exit 1
  fi
  echo "OK  test $(basename "$test")"
done
