<p align="left">
  <img src="assets/logo/infinity_logo.png" alt="Infinity" width="220" />
</p>

# Infinity

*Same-day delivery for everything your home needs.*

[![Flutter CI/CD](https://github.com/SatnamSinghToor/Infinity/actions/workflows/flutter-ci.yml/badge.svg?branch=main)](https://github.com/SatnamSinghToor/Infinity/actions/workflows/flutter-ci.yml)
[![Latest release](https://img.shields.io/github/v/release/SatnamSinghToor/Infinity)](https://github.com/SatnamSinghToor/Infinity/releases/latest)

Infinity is an India-first hyperlocal marketplace built in **Flutter** and **Supabase**. One repository ships the full marketplace — **customer**, **seller**, **delivery partner**, and **admin** experiences selected by the signed-in user's role — plus **Infinity Rider**, a smaller delivery-only Android app from the same tree.

> **Design & architecture:** **[`design.md`](design.md)** is the complete product, UI system, domain/money model, state-machine, security, and CI/release reference. Start there for how anything is meant to look or behave.

---

## Contents

- [What ships here](#what-ships-here)
- [Capabilities by role](#capabilities-by-role)
- [Tech stack & architecture](#tech-stack--architecture)
- [Quick start](#quick-start)
- [Build-time configuration](#build-time-configuration)
- [Tests, lint & database replay](#tests-lint--database-replay)
- [Backend, migrations & Edge Functions](#backend-migrations--edge-functions)
- [Builds, signing & releases](#builds-signing--releases)
- [Repository map](#repository-map)
- [Documentation & source of truth](#documentation--source-of-truth)
- [Current status & known gaps](#current-status--known-gaps)

---

## What ships here

| App / target | Identity | Who it is for | Notes |
| --- | --- | --- | --- |
| **Infinity** (`--flavor customer`, `lib/main.dart`) | `com.infinitystore.app` | Customers, guests, sellers, riders, admins in one install | Walkthrough + guest browsing + 12 festival storefronts; all 9 providers |
| **Infinity Rider** (`--flavor rider`, `lib/main_rider.dart`) | `com.infinitystore.app.rider` | Delivery partners | Delivery home only; no walkthrough, guest store, or festival art (~12 MB less); release built `--split-per-abi`; other roles see `WrongEditionScreen` |
| **iOS** | `com.infinitystore.app` | Full marketplace | Built unsigned (`--no-codesign`) in CI; Apple signing & `GoogleService-Info.plist` not in repo |
| **Web / Windows** | Web bundle / portable x64 zip | Secondary targets | No flavors; see [platform caveats](#builds-signing--releases) before treating them as production-ready |

Version in `pubspec.yaml`: **`1.0.1+2`** · SDK floor: **Dart `^3.13.0` / Flutter `3.47.0+`** · Default Supabase project: **`rtceqrzicxrxaajfrerl`** (`ap-south-1`).

## Capabilities by role

| Role | Main tabs | Highlights |
| --- | --- | --- |
| **Customer & guest** | Home · Categories · Cart · Profile | Text, voice, and on-device visual search; brands, stores, deals, and 12 seasonal storefronts; on-device personalized shelves & buy-again; wishlist; variant-aware cart & stock limits; coupons, wallet, loyalty, scheduled reorder reminders; Razorpay / COD / mixed wallet checkout + rider tip; live order status & OSM tracking; **frozen GST/order PDF invoices**; reorder at today's price; support & issue flows |
| **Seller** | Home · Products · Orders · More | Store profile & location; listings with images, highlights, brands, and `product_variants` (`name`, `price`, nullable `mrp`, `stock_qty`, `is_active`); **short AI description draft with mandatory human review**; order preparation & guarded cancellation; promotions with DB price sync; boost requests; 30-day product funnel; low-stock / near-expiry alerts & 8-week weekday restock estimate; rule-based Seller Copilot; returns & reviews; net-goods commission, earnings & locked payout requests |
| **Delivery partner** | Home · Deliveries · Earnings · More | Approved-rider online gate; auto-dispatch to nearby fresh-location riders (<3 active runs) & race-safe manual claim; nearest-next-stop route plan + OSRM road polyline in-app navigation; COD cash visibility; **customer code + private-bucket photo proof** completing delivery and writing base/distance/incentive/deduction/tip earnings atomically |
| **Admin** | Home · Users · Moderation | Ink-and-paper control desk (`AdminChrome`): today-vs-yesterday pulse, live pipeline, "needs action" queue, 7-day sales; KYC document review via signed URLs + atomic `admin_review_account` (missing-doc gate); users & account deletion; categories, banners, festivals, sponsored slots, batch ML Kit background removal; orders, payouts, issues, returns, support triage, 30-day reliability view, and rule-based risk review alerts |

**Cross-cutting guarantees (database + client):**

- **Server-authoritative money:** delivery fees come from `platform_config` (`delivery.free_threshold` ₹299, `delivery.base_fee` ₹29, `delivery.charge_per_store` true by default); wallet debits, payouts, order money, commission, review decisions, and cancellations are guarded in PostgreSQL.
- **Immutable receipts:** paid orders read `order_items` snapshots (`price_at_purchase`, `product_name`, variant, HSN, CGST/SGST/IGST) so later discounts, renames, or hidden products never reprice history.
- **Honest failures:** loading, empty, load-failed (retryable), and section/write failures stay distinct; failed optimistic updates roll back and announce via `roleSay`.

## Tech stack & architecture

**UI → `ChangeNotifier` providers → services / domain helpers → Supabase (RLS + guarded RPCs + Realtime + Storage + Edge Functions) → external providers**

- **Client:** Flutter (Material 3, light theme), `provider`, bundled Poppins / Playfair Display (`google_fonts` runtime fetching off), `AppTokens` / `AppSpacing` / `AppRadius` / `AppType`, ARB localization (`flutter gen-l10n`).
- **Backend:** Supabase Auth (implicit flow), PostgreSQL + PostgREST RLS, `SECURITY DEFINER` RPCs & triggers, change-only Realtime channels, Storage buckets, Deno Edge Functions.
- **Payments & messaging:** Razorpay (`razorpay_flutter` + HMAC verify/claim/webhook functions), Firebase Cloud Messaging (`send-push` + `device_tokens`).
- **Device & maps:** `flutter_map` + OpenStreetMap + OSRM + Nominatim, `geolocator`, ML Kit (subject segmentation, image labeling, OCR), `speech_to_text` / `flutter_tts`, `pdf` + `share_plus`, `flutter_secure_storage`.

```mermaid
flowchart LR
    UI["Screens & widgets"] --> P["Providers (lib/providers)"]
    P --> S["Services & utils (lib/services, lib/utils)"]
    S --> DB["PostgreSQL + RLS + RPCs"]
    P --> RT["Realtime (products, variants, orders, notifications)"]
    S --> EF["Edge Functions (8 tracked)"]
    EF --> X["Razorpay · FCM · OpenAI/Groq"]
    S --> M["OSM / OSRM / Nominatim · ML Kit · Keystore"]
```

## Quick start

### Prerequisites

- **Flutter `3.47.0+` / Dart `3.13+`** (matches `pubspec.yaml` and `.github/workflows/flutter-ci.yml`).
- **Android:** **JDK 17** for the Gradle 8.12.1 wrapper (app bytecode targets Java 11 with core-library desugaring), Android SDK **compileSdk 36**, NDK **`28.2.13676358`**, device/emulator **API 24+**.
- **Optional:** PostgreSQL **15+** (`psql`) for local migration replay (`UNIQUE NULLS NOT DISTINCT` requires 15+); Supabase CLI + Deno for Edge Functions.

### Install & run

```bash
git clone https://github.com/SatnamSinghToor/Infinity.git
cd Infinity
flutter pub get

# Full marketplace (Android requires an explicit flavor):
flutter run --flavor customer \
  --dart-define=SUPABASE_URL=https://<your-dev-project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<your-dev-anon-key>

# Standalone delivery app:
flutter run --flavor rider -t lib/main_rider.dart \
  --dart-define=SUPABASE_URL=https://<your-dev-project>.supabase.co \
  --dart-define=SUPABASE_ANON_KEY=<your-dev-anon-key>
```

iOS, web, and Windows have no flavors (`flutter run -d chrome`, `-d windows`, or an iOS simulator). Store-only features that call external providers also need the corresponding Supabase functions, secrets, buckets, and Firebase/payment setup.

## Build-time configuration

Flutter reads configuration from **`--dart-define`**, **not** from the root `.env` file (the tracked root `.env` is empty and is not loaded by the app).

| `--dart-define` | Required? | Purpose |
| --- | --- | --- |
| `SUPABASE_URL` | Strongly recommended | Supabase project URL |
| `SUPABASE_ANON_KEY` | Strongly recommended | Public anon key (data protection comes from RLS, not key secrecy) |
| `GOOGLE_SERVER_CLIENT_ID` | Optional | Google Cloud **Web** OAuth client id (public identifier). Unset → `GoogleAuthButton` renders nothing and Google sign-in stays off |

> **Warning:** when `SUPABASE_URL` / `SUPABASE_ANON_KEY` are omitted, `lib/services/supabase_service.dart` falls back to the **production** project (`rtceqrzicxrxaajfrerl`). Always pass dev/staging defines for local work. For a local untracked config file, use `flutter run --flavor customer --dart-define-from-file=config.dev.json` with `{"SUPABASE_URL": "…", "SUPABASE_ANON_KEY": "…"}` and keep `config.*.json` out of Git.

Privileged keys (service role, Razorpay, Firebase service account, webhook secrets, AI keys) belong **only** in Supabase Function secrets / Vault — see [Edge Functions & secrets](#edge-functions--secrets).

## Tests, lint & database replay

```bash
# Static analysis (unawaited_futures enabled; infos non-fatal as in CI):
flutter analyze --no-fatal-infos

# Dart unit, widget, and source-pin suites (42 test files):
flutter test

# Formatting: CI checks every NEW Dart file plus any touched file that was
# already formatted at the base commit:
dart format --output=none --set-exit-if-changed <changed-or-new-files>

# Database chain + behavioral SQL suites (66 migrations + 3 SQL test files).
# DESTRUCTIVE: drops/recreates public, auth, storage, vault, net — scratch DB ONLY:
DATABASE_URL=postgres://postgres:postgres@localhost:5432/postgres \
  supabase/tools/check_migrations.sh
```

- **Dart suites** cover models/variants, checkout & delivery math, frozen order snapshots, keystore session migration, composite cart keys, phone-sized login layout, design-token contrast/spacing, one-line chrome text, ARB coverage, bundled font faces, light-only theme guard, Rider edition exclusion, and loud action failures.
- **SQL suites** (`order_status_guard.sql`, `protect_order_money.sql`, `security_lifecycle.sql`) run inside rollback-only transactions on the scratch database: transitions, money/tip tamper attempts, wallet mint block & `914001`, self-review/commission guards & KYC gate, unapproved-rider refusal, split wallet+UPI & COD cancellation idempotency, proof/admin delivery + net-goods commission & rider earnings, promo INSERT/UPDATE/DELETE restore, and single default address.
- When `Code Quality` fails only on formatting, **`Format report`** publishes the exact `dart format` `-U0` patch as a `Formatting diff` check-run (on PR runs, attached to the merge commit SHA).

## Backend, migrations & Edge Functions

### Database rules

- `supabase/migrations/` is the **forward-only** versioned chain (currently 66 files, through `20261210120000_security_lifecycle_and_rider_earnings.sql`). **Never edit an applied migration** — add a new timestamped migration starting from the live definition.
- `20260914000000_baseline_live_schema.sql` supplies the tables dashboard-era migrations assumed; it is a no-op where they already exist.
- Standalone `supabase/*.sql` scripts are historical one-offs kept for reference, **not** fresh-database setup.
- **Live-vs-repo drift (important):** live `place_order` (9 parameters: slot reservations, GST snapshots, `platform_config` fees) and objects such as `platform_config`, `delivery_slots`, `settlement_*`, `refunds`, and `cod_collections` were applied outside this chain. The chain's older 7-arg `place_order` must **never** overwrite live (`supabase db push` would replace it). A scratch DB from this chain alone therefore covers catalogue/cart/auth/review/wallet/cancel/guards, **not** full live checkout. See [`supabase/README.md`](supabase/README.md) and [`design.md` §11](design.md#11-backend-catalog--live-vs-repo-drift).
- Client callers after PR #30 expect `cancel_order(uuid, text)`, `admin_review_account`, `set_default_address`, and `set_rider_online`: apply `20261210120000` to a target project **with or before** shipping that client.
- Storage uses public media buckets where configured and **private** KYC (`seller-documents`, `delivery-documents`) and `delivery-proofs` buckets accessed via signed URLs / RPC validation; own-folder policies compare path folders as text before any uuid cast.

### Edge Functions & secrets

Eight Deno functions are tracked under `supabase/functions/`; gateway JWT settings live in `supabase/config.toml`.

| Function | `verify_jwt` | Secrets (besides auto `SUPABASE_URL` / `SUPABASE_ANON_KEY`) |
| --- | --- | --- |
| `phone-login` | `false` (self-validates + `login_rate_hit`) | `SUPABASE_SERVICE_ROLE_KEY` |
| `create-razorpay-order` | `false` (validates user JWT in handler) | `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET` |
| `verify-razorpay-payment` | `true` | `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `SUPABASE_SERVICE_ROLE_KEY` |
| `claim-razorpay-payment` | `true` | `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `SUPABASE_SERVICE_ROLE_KEY` |
| `razorpay-webhook` | `false` (Razorpay HMAC) | `RAZORPAY_WEBHOOK_SECRET`, `SUPABASE_SERVICE_ROLE_KEY` |
| `send-push` | `false` (`x-webhook-secret`) | `WEBHOOK_SHARED_SECRET` (matches Vault `push_webhook_secret`), `FIREBASE_SERVICE_ACCOUNT_JSON`, `SUPABASE_SERVICE_ROLE_KEY` |
| `generate-product-description` | `true` | `AI_API_KEY` or `OPENAI_API_KEY` or `GROQ_API_KEY` (optional: composed fallback without one); tuning: `AI_MODEL`, `AI_BASE_URL`, `AI_TEMPERATURE` (0.4), `AI_REQUEST_TIMEOUT_MS` (40000), `AI_BUDGET_MS` (50000), `AI_MAX_TOKENS`, `AI_RATE_MAX` |
| `admin-delete-user` | `false` (self-authorizes admin) | `SUPABASE_SERVICE_ROLE_KEY` |

Copy `supabase/.env.example` → `supabase/.env` for local secret work and leave unused entries **commented out** (blank CLI values overwrite live secrets). Note that `.env.example` currently omits `RAZORPAY_*` and lists superseded AI tuning examples; the table above and function header are current. Live also runs untracked functions (including `diag-groq-models` with `verify_jwt = false`) pending owner-reviewed cleanup.

## Builds, signing & releases

### Android

```bash
# Debug (both apps):
flutter build apk --debug --flavor customer
flutter build apk --debug --flavor rider -t lib/main_rider.dart --target-platform android-arm64

# Release:
flutter build apk --release --flavor customer --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>
flutter build appbundle --release --flavor customer --dart-define=GOOGLE_SERVER_CLIENT_ID=<web-client-id>
flutter build apk --release --flavor rider -t lib/main_rider.dart --split-per-abi
```

- **Signing:** local release builds read untracked `android/key.properties` (template: `android/key.properties.example`); Windows helper: `scripts/build_android_release.ps1`. CI uses `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS`. Without a keystore, Gradle warns loudly and **debug-signs** — never upload a debug-signed build to Play. Release enables R8 shrinking/minification.
- **Push / Firebase:** `android/app/google-services.json` currently names `com.infinitystore.app`. Rider builds skip the Google Services Gradle plugin until `com.infinitystore.app.rider` is added in Firebase and the file is refreshed, so Rider builds and runs with push off.

### iOS, web, Windows & GitHub Releases

- **iOS:** `flutter build ios --release --no-codesign` in CI; re-sign with Xcode/MDM for distribution (no `GoogleService-Info.plist` is checked in).
- **Web:** invoice sharing is web-safe via conditional import, but `analytics.dart` / `error_reporter.dart` still reference `dart:io` and `web/manifest.json` still has template metadata — treat web as secondary until those land.
- **Windows:** portable x64 zip, unsigned.
- **Releases (`.github/workflows/release.yml`):** push `v*` or run **Actions → Release → Run workflow** with a version; builds customer APK/AAB, per-ABI `infinity-rider-<v>-android-<abi>.apk` + AAB, unsigned iOS IPA, Windows zip, and web bundle as `infinity-<version>-<platform>.*`, stamped with the run number. **Before tagging:** verify release assets actually publish (`v1.0.1` notes list artifacts but its release has `assets: []` after a failed publish step); release gates/signing fail-closed are tracked below.

## Repository map

| Path | Responsibility |
| --- | --- |
| `design.md` | Complete product, visual/UI system, domain & money model, state machines, security boundaries, and ADR/roadmap reference |
| `lib/main.dart`, `lib/main_rider.dart` | Full & Rider entrypoints, provider graphs, themes, festival routes |
| `lib/app/` | `AppEdition` (role→home builder map) and `appChrome` (system bars, gesture strip, lifecycle recovery) |
| `lib/theme/`, `lib/utils/` | `buildAppTheme`; `tokens.dart`, `constants.dart`, `checkout_math.dart`, `delivery_pricing.dart`, `format.dart`, `indian_ids.dart`, `safe_state.dart`, `app_fonts.dart` |
| `lib/screens/` | Shared/customer screens (32 at root) plus `auth/`, `seller/`, `delivery/`, `admin/` |
| `lib/widgets/` | Shared components: `role_common`, `product_card`, `variant_sheet`, nav bars, app bars, `pressable`, media, maps attribution |
| `lib/providers/` | 9 `ChangeNotifier` state owners (`auth`, `product`, `cart`, `order`, `wishlist`, `notification`, `wallet`, `edit_mode`, `delivery_eta`) |
| `lib/models/` | Typed models (`Order`, `CartItem`, `Product`, `ProductVariant`, addresses, etc.) |
| `lib/services/` | Supabase client, keystore session store, payments, proof of delivery, invoices (+ conditional IO saver), push, deep links, geo/routing, search, analytics, error reporting |
| `lib/<festival>/`, `assets/<festival>/` | 12 seasonal storefront modules and media; shared bundles in `assets/fonts`, `assets/logo`, `assets/onboarding`, `assets/sounds` |
| `lib/l10n/`, `l10n.yaml` | `app_en.arb` source strings + generated `AppLocalizations` (non-synthetic output into `lib/l10n/`) |
| `supabase/migrations/`, `supabase/tools/`, `supabase/tests/` | Forward migration chain, plain-Postgres replay harness + Supabase stub, rollback-only behavioral SQL tests |
| `supabase/functions/`, `supabase/config.toml` | 8 tracked Deno Edge Functions and per-function `verify_jwt` config |
| `test/` | 42 Dart unit, widget, and contract/source-pin test files |
| `.github/workflows/`, `.gitlab-ci.yml` | GitHub CI (`flutter-ci.yml`) & tag/dispatch releases (`release.yml`); secondary legacy GitLab pipeline |
| `android/`, `ios/`, `web/`, `windows/`, `scripts/` | Platform runners, flavors/signing/Firebase gating, PowerShell Android release helper |
| `festive-ui/`, `tools/` | Static festival HTML reference mock-ups (not shipped); Diwali asset sync helper |

## Documentation & source of truth

- **[`design.md`](design.md)** — complete design system, UX flows, architecture, money/GST/rider-pay rules, state machines, security matrix, ADRs, and checklists.
- **[`ARCHITECTURE.md`](ARCHITECTURE.md)** — client state, navigation, resilience, and performance notes.
- **[`DATABASE.md`](DATABASE.md)** · **[`API.md`](API.md)** — table and RPC/service reference.
- **[`supabase/README.md`](supabase/README.md)** — migration replay, baseline, and live-drift rules.
- **[`DEPLOYMENT.md`](DEPLOYMENT.md)** — Supabase, buckets, functions, Firebase, and store deployment steps.
- **[`CONTRIBUTING.md`](CONTRIBUTING.md)** · **[`SECURITY.md`](SECURITY.md)** · **[`CHANGELOG.md`](CHANGELOG.md)** — workflow, security policy/threat model, and release history.

Some older reference docs predate the Infinity rename, Android flavors, the Rider app, and newer guarded RPCs (for example `place_order` with `p_tip`, 2-arg `cancel_order`, `admin_review_account`). Where they disagree, trust **migrations + live function definitions → `lib/` & `supabase/functions/` → tests & workflows → `design.md`**, then older prose.

## Current status & known gaps

Merged in **PR #30** (`0509456cde`): wallet positive-amount & locked debit/payout guards; seller self-review & commission tamper guards; KYC-gated `admin_review_account`; net-goods commission trigger; RPC-routed atomic cancellation with variant restock / wallet / refund-due / audit; proof-or-admin delivery guard and fixed definer rider-earnings writer (client fee inserts removed); promo CRUD price sync; single default address & `set_rider_online`; session write queue, Google sign-out, and keystore-safe legacy migration; frozen order/invoice snapshots, today's-price reorder, real variant parsing & composite-key cart fixes; and the three red `main` CI fixes.

Honest remaining work (detailed in [`design.md` §16.2](design.md#162-prioritized-open-roadmap)):

- **Payments (P1):** exact-amount single-spend `verified_payments` consumption in `place_order`; pre-capture stock/variant/coupon & versioned `platform_config` checks in `create-razorpay-order`; `notes.user_id` / `amount_paid` / `captured` checks in verify; persisting pending Razorpay order ids across relaunch; surfacing `OrderProvider.lastError`; pre-await checkout double-tap guard; Deno payment tests.
- **Live drift & exposure (P1):** reconcile live-only functions/tables/grants into migrations; owner sign-off for untracked live Edge Functions, notably `diag-groq-models` (`verify_jwt = false`).
- **Release & platform hardening (P1/P2):** release analyze/test/migration gates & fail-closed signing; action-version & flavored-APK artifact fixes; `.rider` Firebase client & iOS plist; rider location RPC; fail-closed HIBP & login rate limiter; deep-link/push/AI authorization hardening; web `dart:io` removal in analytics/error reporter & PII redaction; `order_items.product_id` cascade-delete retention review; continued `AppConstants` → `context.tokens` migration before enabling dark mode; repo hygiene (template `pubspec` / `web` metadata, root `.env*` ignore, legacy doc refresh).

Feature descriptions here reflect the code in this repository; actual delivery timing, dispatch, forecasts, triage, and risk flags depend on configured providers, data, and rules and are not promises of availability or automated fraud findings.
