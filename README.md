# Infinity

[![Flutter CI/CD](https://github.com/SatnamSinghToor/Infinity/actions/workflows/flutter-ci.yml/badge.svg?branch=main)](https://github.com/SatnamSinghToor/Infinity/actions/workflows/flutter-ci.yml) [![Latest release](https://img.shields.io/github/v/release/SatnamSinghToor/Infinity)](https://github.com/SatnamSinghToor/Infinity/releases/latest)

Infinity is a Flutter marketplace app with customer, seller, delivery partner, and administrator experiences in one codebase. The active experience is selected from the signed-in user's role. This description reflects the code in this repository; delivery timing depends on the configured marketplace and is not promised here.

## Product areas

- **Customer:** browse products, stores, and categories; search by text, voice, or a product photo; see buy-again and personalized shelves; manage cart and wishlist; schedule reorder reminders; earn and redeem loyalty points to wallet credit; check out; view orders, wallet, and notifications.
- **Seller:** manage store and product listings, process orders, and access earnings and payout flows. Seller tools include inventory and expiry alerts, product funnel and sales analytics, a simple restock outlook, and product promotions.
- **Delivery partner:** manage availability and assigned deliveries, share delivery location while an active order is out for delivery, build a multi-stop route plan, and complete deliveries with a customer code and photo proof.
- **Administrator:** access separate screens for user, catalogue, support, and marketplace operations, including a seven-day revenue view, pending-work alerts, reliability metrics, and risk review.
- **Seasonal storefronts:** festival-specific screens and assets are implemented as feature folders alongside the general store experience.

These are code-level areas, not a claim that every external service or production backend is configured in every environment.

## Advanced marketplace flows

- **Personalized discovery:** an on-device ranking uses recent purchases and wishlist categories, then favors in-stock, well-rated and discounted products. It does not upload a separate recommendation profile.
- **Live inventory refresh:** the customer catalog listens for product changes through Supabase Realtime and debounces reloads. Cart quantity controls check available stock, and the server validates stock again during checkout; the database remains authoritative.
- **Smart fulfillment:** cart shows a rough seller ETA based on store coordinates and delivery radius. When an order is ready, database dispatch can assign a nearby approved, online rider with a location updated in the last three minutes and fewer than three active deliveries. Dispatch runs only when an eligible rider is available.
- **Delivery route planning:** riders can sequence their assigned pickup and drop-off stops with a nearest-next-stop heuristic, then request a road route and per-stop ETA from the OSRM public routing service. This is a practical route suggestion, not a globally optimal multi-stop solver; it needs location permission, usable coordinates, and network access.
- **Delivery proof:** an order moving to out-for-delivery receives a short customer verification code. A rider uploads a proof photo and submits that code; a database function records the proof and marks the order delivered in one guarded operation. Proof media is stored in the private `delivery-proofs` bucket with access policies.
- **Seller growth analytics:** the seller view reports product views, cart additions, order count, units sold, revenue, and view-to-order conversion for the last 30 days. The dashboard records only its allow-listed first-party events for signed-in users.
- **Demand and inventory guidance:** sellers see low-stock and near-expiry alerts plus a seven-day restock estimate based on the last eight weeks of sales grouped by weekday. This is a simple historical average, not a machine-learning or seasonal forecast.
- **Seller promotions:** sellers can create and manage product discounts. A database trigger checks product ownership and synchronizes the product's discount price while preserving the previous value when the promotion is turned off.
- **Loyalty rewards:** delivered orders earn one point per ₹100 of order value. Customers can redeem points in 100-point steps, with 100 points converting to ₹10 of wallet credit; the database records the wallet and ledger changes.
- **Seller Copilot:** dashboard guidance points sellers to sold-out or low-stock listings and highlights low review averages; it is a rules-based helper, not a generative AI service.
- **Scheduled reorders:** customers can save the current cart as a weekly, fortnightly or monthly reminder. A reminder restores available products to the cart; the customer reviews and confirms every purchase.
- **Store trust signals:** product detail can show platform approval and the store rating when those public store fields are available.
- **Support quick help:** common tracking, cancellation, return and payment questions receive local guidance alongside the existing human support conversation.
- **Support triage:** new order issues are categorized and assigned a priority from their text, with a target response window of 30 minutes, four hours, or 24 hours. Admins can review the resulting queue; the classification is rule-based.
- **Admin reliability:** a protected admin view summarizes the last 30 days of orders, delivery success and cancellation rates, median order-to-delivery time, open orders older than two hours, and open issues.
- **Risk review:** database rules create review alerts for repeated return/issue claims and patterns of COD cancellations. Admins can inspect and update alert status; these signals are review prompts, not automated findings of fraud.
- **Admin operations:** the dashboard also has a seven-day order-value chart that excludes cancelled orders and highlights pending orders older than 24 hours and queued payouts.

## Architecture

**Flutter UI → Provider state → app services → Supabase APIs → PostgreSQL**

The UI and backend are separated by three client layers:

1. **Presentation:** screens and reusable widgets in `lib/screens/` and `lib/widgets/`. `RootRouter` selects the login, guest/customer, seller, delivery, or admin root experience.
2. **Application state:** `ChangeNotifier` providers in `lib/providers/` load and update shared data. The main providers cover authentication/profile, products, cart, orders, wishlist, notifications, wallet, and delivery ETA.
3. **Integration services:** `lib/services/` wraps Supabase access and integrations such as payments, push, location, geocoding, voice and visual search, analytics, and invoices. Providers are registered in `lib/main.dart`.

The backend path is:

- **Supabase Auth** supplies user identity and sessions.
- **PostgreSQL and the Supabase Data API** hold marketplace records. The Flutter providers query tables including `profiles`, `products`, `stores`, `cart_items`, `orders`, `reorder_schedules`, `wishlist_items`, `notifications`, and `wallet_transactions`.
- **RLS policies and SQL functions** provide database-side access rules and business operations. Checkout calls the `place_order` database function after syncing the cart; the server derives the final order amounts from backend data.
- **Realtime** is used for selected order and notification updates.
- **Storage** is used for account and marketplace media/documents where buckets and policies are configured.
- **Supabase Edge Functions** handle server-side or external-service work, including Razorpay order creation/payment recovery, push delivery, and AI-assisted product descriptions.

### Checkout and payment sequence

1. The client syncs the signed-in user's cart to Supabase.
2. For Razorpay, the client requests an order from `create-razorpay-order`; the function derives the amount from backend cart data.
3. The app verifies the successful callback through `verify-razorpay-payment`, or asks `claim-razorpay-payment` to recover a captured payment after an error. The `razorpay-webhook` function records captured payments independently.
4. The client calls PostgreSQL's `place_order` function, which applies server-side order rules and returns the placed order records.

The checked-in function sources include all Edge Functions directly invoked by the Flutter client: `create-razorpay-order`, `verify-razorpay-payment`, `claim-razorpay-payment`, `phone-login`, and `admin-delete-user`, plus the push and product-description functions.

## Backend and deployment notes

The versioned database chain under `supabase/migrations/` contains the historical migrations restored from the connected Supabase project's migration ledger, a baseline that fills in the tables that chain assumed, plus tracked migrations for phone login, scheduled reorders, marketplace operations, delivery proof, loyalty, promotions, support triage, reliability metrics, risk alerts, order-status guarding and login rate limiting. The chain replays from an empty Postgres in CI (`supabase/tools/check_migrations.sh`; see `supabase/README.md`), so a migration that only applies cleanly on the live project will fail the build. These features depend on their migrations, RLS policies, Realtime publication settings, and (for delivery proof) the private Storage bucket and policies. The standalone `supabase/*.sql` files remain available for specific manual or remediation workflows; use the versioned migration chain for normal fresh-database setup and deployment.

The Flutter app initializes Supabase from the public URL and anon key in `lib/services/supabase_service.dart`; both can be overridden at build time with `--dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...`, and Google sign-in takes `--dart-define=GOOGLE_SERVER_CLIENT_ID=...`. The signed-in session is kept in the platform keystore through `flutter_secure_storage` (`lib/services/session_store.dart`), not in shared preferences. Delivery pricing (free threshold, base fee, per-store) is read from the `platform_config` table by the database, the Razorpay order function and the app alike — see `DATABASE.md`. Privileged credentials (for example, Razorpay, Firebase service-account, and AI provider keys) belong in Supabase function secrets, never in the mobile app. Other flows also depend on project configuration such as RLS policies, Realtime publication membership, Storage buckets, Firebase messaging, and payment-provider setup.

## Releases

`.github/workflows/release.yml` builds every target and publishes them as one GitHub Release: Android APK and App Bundle, the Infinity Rider APKs (one per ABI) and App Bundle, an unsigned iOS IPA, a portable Windows x64 zip and the web bundle. Start it either by pushing a tag (`git tag v1.0.1 && git push origin v1.0.1`) or from **Actions → Release → Run workflow** with a version number; the tag is created for you in that case. Each file is named `infinity-<version>-<platform>.*` and stamped with the run number as its build number.

Signing: Android uses the release keystore when the `ANDROID_KEYSTORE_BASE64` / `ANDROID_STORE_PASSWORD` / `ANDROID_KEY_PASSWORD` / `ANDROID_KEY_ALIAS` secrets are set, otherwise the build is debug-signed and the release notes say so. iOS is built with `--no-codesign` (re-sign with Xcode, AltStore or an MDM; TestFlight needs an Apple certificate the repository does not hold). Windows is not code-signed.

## Repository map

| Path | Responsibility |
| --- | --- |
| `lib/main.dart` | Flutter startup, global providers, theme, and route registration |
| `lib/screens/` | Customer, seller, delivery, admin, and authentication screens |
| `lib/providers/` | Shared state and Supabase synchronization |
| `lib/services/` | Backend and external/device integrations |
| `lib/models/` | Typed application models |
| `lib/<festival>/`, `assets/<festival>/` | Festival storefront modules and their media, reached from the Home chips and the `/diwali`, `/holi` routes |
| `festive-ui/` | Static web mock-ups the festival modules were built from; reference only, not shipped |
| `supabase/functions/` | Checked-in Deno Edge Function sources |
| `supabase/*.sql`, `supabase/migrations/` | Database setup/remediation scripts and tracked migrations |
| `test/`, `supabase/tests/` | Flutter unit and widget tests; SQL tests run against the replayed migration chain |
| `android/`, `ios/`, `web/`, `windows/` | Platform runners and configuration |

## Technology

- Flutter and Dart; Provider state management
- Supabase Auth, PostgreSQL, Realtime, Storage, and Edge Functions
- Razorpay payment SDK and Firebase Cloud Messaging
- ML Kit, speech recognition, geolocation, and Flutter Map

## Local development

Requirements: Flutter/Dart versions compatible with `pubspec.yaml`, plus platform tooling for the device you want to run.

    flutter pub get
    flutter run --flavor customer

Android builds carry two product flavours (`android/app/build.gradle`), so every Android `flutter run`/`flutter build` names one:

| Flavour | Entrypoint | What it is |
|---|---|---|
| `customer` | `lib/main.dart` (default) | The full marketplace — customers, sellers, riders and admins in one install. |
| `rider` | `lib/main_rider.dart` | **Infinity Rider**: the delivery partner's app only. Package `com.infinitystore.app.rider`; no store, no festival art or walkthrough assets; built per ABI. |

    flutter run --flavor rider -t lib/main_rider.dart
    flutter build apk --release --flavor rider -t lib/main_rider.dart --split-per-abi

iOS, web and Windows have no flavours and build as before. Push for the Rider package switches on once `com.infinitystore.app.rider` is added to the Firebase project and `android/app/google-services.json` is replaced with the file that lists both packages; until then rider builds skip the Google Services plugin and run with push off.

The client reads its Supabase project values from `lib/services/supabase_service.dart`, or from `SUPABASE_URL` / `SUPABASE_ANON_KEY` dart-defines when given. Point it at the intended development project before running against another backend. To replay the database chain locally, run `supabase/tools/check_migrations.sh` with `DATABASE_URL` set to a scratch Postgres (it wipes the `public` schema). Features that call external services require their corresponding Supabase functions/secrets and provider configuration.

## Further reading

- [Architecture deep dive](ARCHITECTURE.md)
- [Database reference](DATABASE.md)
- [API reference](API.md)
- [Deployment guide](DEPLOYMENT.md)
- [Contributing guide](CONTRIBUTING.md)
- [Security policy](SECURITY.md)

Some detailed reference and deployment documents may describe additional dashboard configuration or older function workflows. Check the checked-in client and function sources when they differ.
