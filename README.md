# Infinity — Quick Store

**Author:** SatnamSinghToor  
**Year:** 2026

**Infinity** is a Flutter-based multi-role marketplace app for same-day delivery. It ships a single codebase that serves four distinct user roles — **Customer**, **Seller**, **Delivery Partner**, and **Admin** — each with its own dashboard and feature set.

The package name is `infinity` (see `pubspec.yaml`); the user-facing brand is **Infinity**.

---

## 🎯 What It Does

| Role | Core Experience |
|------|-----------------|
| **Customer** | Browse stores & categories, search (text / voice / visual), cart & checkout (COD / Razorpay / Wallet), order tracking, wishlist, wallet & rewards, profile & addresses |
| **Seller** | Product CRUD with AI-generated descriptions (700–1500 words, structured), order management, earnings & payouts, store profile & location, boost requests, returns & reviews |
| **Delivery Partner** | Assigned runs with live navigation (OSM / `flutter_map`), cash collection, earnings & performance metrics, online/offline toggle, KYC documents |
| **Admin** | Platform stats, user management (role changes, bans), category & banner editors, sponsored slots, return requests, order issues, payouts, festival assets |

### 🎭 Festival Storefronts

Twelve seasonal storefronts, each a self-contained folder under `lib/` with the same 13-file shape as the `lib/diwali/` reference. Selecting the chip on Home swaps the whole scrolling body for the storefront while the chip strip stays pinned; each also registers a named route.

| Festival | Folder | Home chip / route |
|----------|--------|-------------------|
| Diwali | `lib/diwali/` | `Diwali` · `/diwali` |
| Holi | `lib/holi/` | `Holi` · `/holi` |
| Navratri | `lib/navratri/` | `Navratri` · `/navratri` |
| Ganesh Chaturthi | `lib/ganesh/` | `Ganesh Chaturthi` · `/ganesh` |
| Janmashtami | `lib/janmashtami/` | `Janmashtami` · `/janmashtami` |
| Raksha Bandhan | `lib/raksha/` | `Raksha Bandhan` · `/raksha` |
| Eid | `lib/eid/` | `Eid` · `/eid` |
| Christmas | `lib/christmas/` | `Christmas` · `/christmas` |
| Makar Sankranti | `lib/makarsankranti/` | `Makar Sankranti` · `/makarsankranti` |
| Onam | `lib/onam/` | `Onam` · `/onam` |
| Baisakhi | `lib/baisakhi/` | `Baisakhi` · `/baisakhi` |
| Maha Shivratri | `lib/mahashivratri/` | `Maha Shivratri` · `/mahashivratri` |

Wiring points: a chip in `lib/providers/product_provider.dart`, a `case` in `HomeScreen._festivalHome` (`lib/screens/home_screen.dart`), a route in `lib/main.dart`, and an `assets/<festival>/` entry in `pubspec.yaml`. See any `lib/<festival>/README.md` for the full checklist.

---

## ✨ Features A to Z

Everything the app does, grouped by area. Screen names map to `lib/screens/`, application state to `lib/providers/`, and integrations to `lib/services/`.

### Authentication & account

| Function | Where it lives |
|----------|----------------|
| Email/password sign-up and sign-in | `auth_provider.signUp` / `signIn` |
| Google OAuth sign-in | `google_auth_service` |
| Phone + password sign-in (reuses an existing account) | `auth_provider.signInWithPhone` → Edge Function |
| Forgot password and reset password | `screens/auth/forgot_password_screen.dart`, `reset_password_screen.dart` |
| Breached-password screening | `pwned_password_service` (k-anonymity lookup) |
| Session persistence and restore across restarts | `auth_provider._persistSession` / `_recoverPersistedSession` |
| Guest mode (browse without an account) | `auth_provider.continueAsGuest` |
| Email-verification / deep-link auth callback | `auth_provider.completeAuthCallback` |
| Profile editing and avatar upload (camera or gallery) | `profile_screen`, `auth_provider.updateAvatar` |
| Role switching and role upgrades | `switchRole`, `becomeSeller`, `becomeDeliveryPartner` |
| Account deletion | RPC `delete_my_account` |
| Referral bonus (both sides credited) | RPC `apply_referral` |
| Seller / delivery online-offline status | `auth_provider.setOnlineStatus` |

### Discovery: browsing and search

- **Home** — pinned chip strip, night-sky header, banner carousel, brand stores, sponsored slots, section skeletons, edit-mode pencil overlays.
- **Categories → sub-categories → category listing** (`categories_screen`, `category_listing_screen`) with `subCategoriesOf` / `inCategoryGroup` grouping.
- **Brands** (`brands_screen`) and **Deals** (`deals_screen`) browse screens.
- **Store page** (`store_screen`) with banner, logo and product grid.
- **Product detail** (`product_detail_screen`) — image gallery, hero, **variant sheet** (`variant_sheet`), similar products, reviews, price-drop ribbon, low-stock warning, delivery ETA.
- **Product list / grid** with shimmer skeletons (`product_grid_skeleton`).
- **Three search paths:**
  - **Text** — ranking helpers in `utils/search_match.dart`, recent terms persisted by `search_history`.
  - **Voice** — `speech_to_text` capture, `flutter_tts` hints, start/end sounds (`voice_sound`), sheet UI in `widgets/voice_search_sheet.dart`.
  - **Visual** — camera/gallery photo → `visual_search_service` using ML Kit **image labeling** + **text recognition**, then matched to the catalogue.
- **Wishlist** — optimistic toggle with server sync, plus price-drop alerts (`wishlist_price_drop_alerts` migration).

### Cart and checkout

- Add to cart, **variant selection**, quantity stepper, stock-aware `canAddMore`.
- **Server-synced cart** — `loadCart`, `syncToServer`, `retrySync` (survives restarts and offline gaps).
- **Coupon application** with validation (minimum order value, once per account).
- **Wallet balance** applied at checkout alongside another payment mode.
- **Address management** — add / edit / delete / set default, **forward and reverse geocoding**, **device location**, and a **map picker** (`store_location_picker_screen` reused for delivery addresses).
- **Three payment modes:**
  - **Cash on Delivery**
  - **Razorpay** — cards, UPI, netbanking, with installed-**UPI-app** discovery (`upi_apps_service`)
  - **Infinity Wallet**
- **Order placement** through the server-side `place_order()` RPC (pricing never trusted from the client), with optional **rider tip**.
- **Order confirmation** screen.
- **PDF invoice** generation and sharing (`invoice_service` → `pdf` + `share_plus`).
- **Checkout math** — `utils/checkout_math.dart` mirrors the server price rules for a live preview.

### Orders and tracking

- Order history, **order detail**, and **live status** over Supabase Realtime (`watchOrderStatus`, `watchAllStatuses`).
- **Live tracking screen** — `flutter_map` + OpenStreetMap with a real road polyline from `route_service`.
- **ETA computation** (`delivery_eta_provider`).
- **Order cancellation** before dispatch, with automatic wallet refund.
- **Order support / issue reporting** (`order_support_screen`).
- **Notification inbox** — read/unread, archive, **undo delete**, clear all, unread badge (`notification_provider`).

### Notifications and push

- **Firebase FCM** plus **local notifications** with a high-priority "loud" channel that wakes the screen from the background.
- **Spoken announcement** of incoming notifications (`push_service._announce`).
- **Device token lifecycle** — `claim_device_token` / `release_device_token` RPCs.
- In-app inbox rows mirror the FCM payload (`notifications` table).

### Wallet and payouts

- Balance and **transaction history** (credits, debits, refunds, cashback).
- `wallet_provider.debit()` for order payment.
- **`payout_balance`** and **`request_payout`** RPCs used by both sellers and delivery partners, with request tracking (`payout_requests`).

### Seller functions

| Function | Notes |
|----------|-------|
| Dashboard | Stat cards, quick actions, store editor, recent orders, moderation queue previews |
| Product CRUD | Add / edit / delete, multi-image picker, variants |
| 🤖 **AI product description** | Edge Function → LLM, **700–1500 words** in structured sections (`product_description_service`) |
| 🪄 **Background removal** | `background_removal_service` for clean product photos |
| Product list actions | Stock edits, boost submission |
| Order management | Status transitions: pending → confirmed → preparing → ready → out for pickup → delivered → cancelled |
| Earnings and payouts | Balance + withdrawal requests |
| Store profile | Banner and logo upload |
| Store location | Map picker writing a PostGIS point |
| Boost requests | Submit and track (`my_boost_requests_screen`) |
| Returns | `seller_returns_screen` |
| Reviews | `seller_reviews_screen` |
| Business details | **PAN / GSTIN / Aadhaar** validation (`utils/indian_ids.dart`) |

### Delivery partner functions

- **Dashboard** with assigned runs and performance stats (`delivery_dashboard_screen`).
- **Run stops** and order accept/complete flow (`run_stops`, `delivery_orders_screen`).
- 🗺️ **Live navigation** — `flutter_map` + OpenStreetMap, no Google Maps key required, with road routing from `route_service`.
- 📡 **GPS tracking lifecycle** (`location_tracking_service`) → Supabase location channel → customer sees the partner move in real time.
- 💵 **Cash collection** and handover (`delivery_cash_screen`).
- **Earnings** and **payout balance**.
- **Online/offline** toggle.
- **KYC documents** — camera or gallery upload (`kyc_documents_screen`).
- Profile editing, settings and a "more" hub.

### Admin functions

| Function | Screen |
|----------|--------|
| Platform statistics, quick actions, recent orders, queue previews | `admin_dashboard_screen` |
| User management — role changes, bans | `admin_users_screen` |
| Category editor (add, rename, hide, image) | `admin_categories_screen` |
| Banner editor with image upload | `admin_banners_screen` |
| **Festival assets** editor | `admin_festivals_screen` |
| Sponsored slots — approve / reject | `admin_sponsored_slots_screen` |
| Moderation — seller boost approval | `admin_moderation_screen` |
| Return requests | `admin_return_requests_screen` |
| Order issues | `admin_order_issues_screen` |
| Payout approvals | `admin_payouts_screen` |
| Support inbox and feedback | `admin_support_screen`, `support_messages` / `app_feedback` |
| **Edit mode** — pencil overlays on banners, chips and festivals | `edit_mode_provider`, `widgets/edit_tools.dart` |

### Festival storefronts

See the [Festival Storefronts](#-festival-storefronts) table above. Each of the twelve modules ships its own hero, product rails, arch categories, gift chips, diamond row, calendar, brands, square tiles, search overlay, cart panel, bottom nav and product sheet, with scroll-reveal animations, custom painters and an independent palette — 13 files per festival.

### Platform and infrastructure

| Area | Function |
|------|----------|
| **Backend** | Supabase — PostgreSQL, Auth, Storage, Realtime, Edge Functions |
| **Edge Functions (5)** | `create-razorpay-order`, `claim-razorpay-payment`, `razorpay-webhook`, `generate-product-description`, `send-push` |
| **Payments** | Razorpay checkout, signature verification, webhook reconciliation, `verified_payments` records |
| **Maps / geo** | `flutter_map` + OpenStreetMap, PostGIS seller and address points, geocoding, `geolocator` |
| **Analytics** | `analytics.dart` → `app_events` (local and server-side event log) |
| **Error handling** | `error_reporter` — fingerprinting, rate-limited dedupe, custom `errorWidget`, `app_errors` table |
| **Deep links** | `deep_link_service` via `app_links` for app and route linking |
| **i18n** | ARB workflow (`l10n.yaml`), **3,000+ English strings** extracted; Hindi/regional planned |
| **Theming** | Material 3, `AppTokens.light` / `.dark`, fonts Poppins + DiwaliSerif/Display + PlayfairDisplay |
| **Robustness** | `safe_state` (mounted-safe callbacks), `app_lifecycle_recovery`, `pressable` (press dip + haptic tick) |
| **External** | `url_launcher`, `share_plus`, `cached_network_image`, `flutter_local_notifications` |

### Security

- **RLS policies on every table**, plus `protect_profile_role()` and `protect_order_money()` triggers.
- **Pricing enforced server-side** — `place_order()` RPC, never computed from client input alone.
- **Razorpay signature validation** with a webhook fallback path.
- **Role checks** at UI, provider, service and database layers.
- **Pwned-password screening** at sign-up and password change.

### Codebase size

| Layer | Count |
|-------|-------|
| Screen files (`lib/screens/`) | 69 |
| Providers (`lib/providers/`) | 9 |
| Services (`lib/services/`) | 20 |
| Shared widgets (`lib/widgets/`) | 38 |
| Models (`lib/models/`) | 11 |
| Festival modules | 12 × 13 files |
| Edge functions | 5 |
| SQL migrations | 20+ |

---

## 🏗 Architecture Overview

Infinity follows a **feature-oriented Flutter architecture** with Provider-based state management. UI screens depend on providers and services, providers coordinate business state, services integrate with Supabase/Firebase/native APIs, and PostgreSQL RPC/SQL enforces secure server-side operations.

### High-Level System

```text
┌─────────────────────────────────────────────────────────────┐
│                     Flutter Applications                    │
│  Customer App │ Seller App │ Delivery App │ Admin Console   │
└───────────────┬─────────────────────┬───────────────────────┘
                │                     │
                ▼                     ▼
┌──────────────────────────┐  ┌──────────────────────────────┐
│ Provider State + Services│  │ Platform APIs / Local Services│
│ Auth • Cart • Orders     │  │ Camera • GPS • Speech • FCM  │
│ Products • Wallet • ETA   │  │ ML Kit • OSM • Razorpay      │
└───────────────┬──────────┘  └──────────────────────────────┘
                │
                ▼
┌─────────────────────────────────────────────────────────────┐
│                        Supabase                             │
│ PostgreSQL • Auth • Storage • Realtime • Edge Functions     │
│ RLS • RPCs • Triggers • PostGIS • Audit-safe pricing        │
└─────────────────────────────────────────────────────────────┘
```

### Application Structure

```text
lib/
├── main.dart                         # Bootstrap, providers, theme, deep links, routing
├── firebase_options.dart             # Firebase platform configuration
│
├── models/                           # Immutable/domain data structures
│   ├── product.dart                  # Product, category, brand and variant data
│   ├── order.dart                    # Order, status, pricing and delivery details
│   ├── cart_item.dart                # Cart line item and selected variant
│   ├── address.dart                  # Saved address and geolocation
│   ├── notification.dart             # In-app notification payload
│   └── …                             # User, wallet, payout and role-specific models
│
├── providers/                        # ChangeNotifier application state
│   ├── auth_provider.dart            # Session, profile and role resolution
│   ├── cart_provider.dart            # Cart mutations and checkout state
│   ├── product_provider.dart         # Catalog, filtering and seller products
│   ├── order_provider.dart           # Customer/seller/admin order workflows
│   ├── wishlist_provider.dart        # Saved products
│   ├── wallet_provider.dart          # Balance and transactions
│   ├── notification_provider.dart    # Notification inbox and unread state
│   ├── edit_mode_provider.dart       # Read-only/edit UI mode
│   └── delivery_eta_provider.dart    # ETA and delivery state updates
│
├── screens/                          # Role and feature screens
│   ├── auth/
│   │   ├── login_screen.dart
│   │   ├── register_screen.dart
│   │   ├── forgot_password_screen.dart
│   │   ├── reset_password_screen.dart
│   │   └── google_sign_in_screen.dart
│   │
│   ├── seller/                       # Seller dashboard and operations
│   │   ├── product management and CRUD
│   │   ├── order management and dispatch
│   │   ├── earnings, payouts and store profile
│   │   ├── boost requests, returns and reviews
│   │   └── location and availability settings
│   │
│   ├── delivery/                     # Delivery partner operations
│   │   ├── assigned-run management
│   │   ├── live map and navigation
│   │   ├── cash collection and handover
│   │   ├── earnings and performance
│   │   ├── online/offline status
│   │   └── KYC and vehicle documents
│   │
│   ├── admin/                        # Platform administration
│   │   ├── platform statistics
│   │   ├── user, role and ban management
│   │   ├── category and banner editors
│   │   ├── sponsored slots and festival assets
│   │   ├── returns, order issues and payouts
│   │   └── platform configuration
│   │
│   └── *.dart                        # Customer-facing screens
│       ├── home_screen.dart          # Discovery, stores and categories
│       ├── search_screen.dart        # Text, voice and visual search
│       ├── cart_screen.dart          # Cart and promo handling
│       ├── checkout_screen.dart      # Address, payment and placement
│       ├── orders_screen.dart        # Order history and live tracking
│       ├── wishlist_screen.dart      # Saved products
│       ├── wallet_screen.dart        # Wallet and rewards
│       └── profile_screen.dart       # Profile, addresses and settings
│
├── services/                         # External integrations and infrastructure
│   ├── supabase_service.dart         # Typed Supabase client and data operations
│   ├── supabase_config.dart          # Environment configuration (git-ignored)
│   ├── analytics.dart                # Local/server event logging
│   ├── push_service.dart             # Firebase FCM and loud notification channel
│   ├── payment_service.dart          # Razorpay checkout and verification
│   ├── google_auth_service.dart      # Google OAuth integration
│   ├── visual_search_service.dart    # ML Kit labeling and text recognition
│   ├── voice_sound.dart              # Voice-search feedback sounds
│   ├── background_removal_service.dart
│   ├── geocoding_service.dart        # Address ↔ coordinate conversion
│   ├── device_location_service.dart  # Device location and permissions
│   ├── location_tracking_service.dart# Delivery GPS tracking lifecycle
│   ├── deep_link_service.dart        # App and route linking
│   ├── product_description_service.dart # AI description generation
│   ├── invoice_service.dart          # PDF invoices
│   ├── search_history.dart           # Recent-search persistence
│   ├── error_reporter.dart           # Error capture and reporting
│   ├── upi_apps_service.dart         # Installed UPI app discovery
│   ├── system_bars_service.dart      # Status/navigation bar behavior
│   └── pwned_password_service.dart   # Breached-password validation
│
├── widgets/                          # Shared reusable UI components
│   ├── product_card.dart
│   ├── product_gallery.dart
│   ├── product_hero.dart
│   ├── category_tile.dart
│   ├── category_picker_sheet.dart
│   ├── bottom_nav.dart
│   ├── role_bottom_nav.dart
│   ├── checkout_address_sheets.dart
│   ├── cart_action.dart
│   ├── festival_artwork.dart
│   ├── ganesh_art.dart
│   ├── night_sky.dart
│   ├── voice_search_button.dart
│   ├── voice_search_sheet.dart
│   └── forms, grids, skeletons, app bars, chips and dialogs
│
├── utils/                            # Stateless helpers and validation
│   ├── constants.dart                # Brand colors, gradients and breakpoints
│   ├── tokens.dart                   # Radius, spacing and control tokens
│   ├── format.dart                   # Currency, date and phone formatting
│   ├── checkout_math.dart            # Client mirror of server price rules
│   ├── indian_ids.dart               # PAN, GSTIN and Aadhaar validation
│   ├── description_sections.dart     # AI description structure
│   ├── search_match.dart             # Search ranking helpers
│   ├── safe_state.dart               # Mounted-state and lifecycle safety
│   ├── launch_actions.dart           # External app/URL actions
│   └── app_fonts.dart                # Font family resolution
│
├── theme/
│   └── app_theme.dart                # Material 3 light/dark theme and typography
│
├── l10n/                             # Generated localization APIs
│   └── app_*.arb                     # Source translations / English template
│
└── festival storefronts/            # One folder per festival, identical shape
    ├── diwali/                     # Reference implementation (feature-flagged)
    ├── holi/  navratri/  eid/  christmas/
    ├── ganesh/  raksha/  janmashtami/
    └── makarsankranti/  onam/  baisakhi/  mahashivratri/
        └── config · data · home · theme · store · sections · product card
            reveal · painters · decor cards · icons · utils · README
```

### Request and Data Flow

- **UI → Provider:** Screens dispatch user actions and listen to `ChangeNotifier` state.
- **Provider → Service:** Providers call typed services instead of embedding network or platform logic.
- **Service → Supabase:** Queries, storage access and authenticated RPC calls use the Supabase client.
- **Server → Client:** PostgreSQL RPCs validate money, inventory and order transitions; Realtime pushes updates to subscribed providers.
- **Payment Flow:** Razorpay checkout → payment verification → server-side RPC/record creation.
- **Tracking Flow:** Partner GPS updates → Supabase location channel → ETA/provider updates → customer map.
- **Push Flow:** Server or Firebase Cloud Messaging → FCM listener → local loud notification channel.

### Role Boundaries

| Role | Entry Area | Primary State | Primary Backend Access |
|------|------------|---------------|------------------------|
| Customer | `screens/*.dart` | Cart, Wishlist, Orders, Wallet | Catalog, addresses, checkout, tracking |
| Seller | `screens/seller/` | Products, Orders, Earnings | Seller-owned products and store operations |
| Delivery Partner | `screens/delivery/` | Runs, Location, Earnings | Assigned orders and partner location |
| Admin | `screens/admin/` | Platform, Moderation, Payouts | Users, content, returns and payouts |

All sensitive role checks, pricing calculations and order transitions are additionally enforced through Supabase RLS policies, RPC functions and database triggers rather than relying only on client UI restrictions.

---

## 🔑 Key Technical Decisions

| Area | Choice | Rationale |
|------|--------|-----------|
| **State** | `provider` (`ChangeNotifier` + `ChangeNotifierProxyProvider`) | Lightweight, familiar, works well with role-scoped screens |
| **Backend** | Supabase (PostgreSQL + Auth + Realtime + Storage + Edge Functions) | Single platform for DB, auth, realtime, functions, file storage |
| **Auth** | Email/password + Google OAuth + phone-password (via Edge Function) | Flexible sign-in; phone login reuses existing email accounts |
| **Payments** | Razorpay (cards, UPI, netbanking) + COD + in-app Wallet | Multiple options; server-side `place_order()` RPC secures pricing |
| **Push** | Firebase FCM with high-priority "loud" channel | Order updates wake the screen even when app is backgrounded |
| **Maps/Navigation** | `flutter_map` + OpenStreetMap (no Google Maps key needed) | Zero-cost, offline-capable tiles for delivery runs |
| **AI Descriptions** | Edge Function → LLM (700–1500 words, structured sections) | Sellers get rich SEO-ready copy with one tap |
| **Search** | Text + Voice (`speech_to_text`) + Visual (`google_mlkit_image_labeling` + `text_recognition`) | Multiple discovery paths |
| **i18n** | `flutter_gen` / `intl` ARB workflow (`l10n.yaml`) | Strings extracted from day one; Hindi/regional planned |
| **Fonts** | Poppins (UI) + DiwaliSerif/Display + PlayfairDisplay (branding) | Distinctive headings, readable body |
| **Dark Mode** | Tokens defined (`AppTokens.light` / `.dark`), rollout in progress | Clean migration path via `ThemeExtension` |

---

## 🗄 Supabase Schema Highlights

- **`profiles`** — extends `auth.users` with `full_name`, `phone`, `role`, `is_online`, `avatar_url`
- **`sellers`** — business profile (`business_name`, `owner_name`, `email`, `phone`, `location` PostGIS point)
- **`delivery_partners`** — partner profile (`vehicle_type`, `vehicle_number`, `is_online`)
- **`products`** — seller-owned, category, brand, variants, images, AI description JSON
- **`orders`** — customer + seller + optional delivery_partner, status enum, pricing snapshot
- **`order_items`** — line items with variant snapshot
- **`addresses`** — per-user, one default, lat/lng for ETA
- **`wallet_transactions`** — credits/debits, refunds, cashback
- **`payout_requests`** — seller/delivery partner withdrawal requests
- **`verified_payments`** — Razorpay signature-validated records
- **`notifications`** — in-app inbox + FCM payload mirror
- **`categories`**, **`banners`**, **`sponsored_slots`**, **`festivals`** — admin-managed content
- **RLS policies** on every table; triggers `protect_profile_role()`, `protect_order_money()`

---

## 🚀 Getting Started

### Prerequisites

- Flutter SDK ≥ 3.22 (Dart ≥ 3.4)
- Android Studio / Xcode for emulators
- Supabase project (PostgreSQL + Auth + Storage + Edge Functions)
- Firebase project (FCM)
- Razorpay account (test keys for dev)

### Configuration

1. **Clone & install**
   ```bash
   git clone <repo-url>
   cd Infinity
   flutter pub get
   ```

2. **Supabase** — add `lib/services/supabase_config.dart` (git-ignored) with:
   ```dart
   const supabaseUrl = 'https://<ref>.supabase.co';
   const supabaseAnonKey = '<anon-key>';
   ```

3. **Firebase** — place `google-services.json` (Android) / `GoogleService-Info.plist` (iOS) in the standard locations.

4. **Razorpay** — add test keys in `lib/services/payment_service.dart` or via `--dart-define`.

5. **Run**
   ```bash
   flutter run
   ```

### Environment-Specific Notes

| Platform | Extra Steps |
|----------|-------------|
| **Android** | `minSdkVersion 24`; FCM, Razorpay, ML Kit all work out of the box |
| **iOS** | Add `NSMicrophoneUsageDescription`, `NSCameraUsageDescription`, `NSLocationWhenInUseUsageDescription` to `Info.plist` |
| **Windows** | CMake build via `windows/` folder; MSVC toolchain required |
| **Web** | Not yet supported (PWA planned) |

---

## 🧪 Testing & Quality

```bash
# Static analysis
flutter analyze

# Unit / widget tests
flutter test

# Format check
dart format --set-exit-if-changed .
```

CI pipeline (planned): analyze → test → build APK/IPA → deploy to Firebase App Distribution.

---

## 📦 Build & Release

```bash
# Android
flutter build apk --release
flutter build appbundle --release

# iOS
flutter build ios --release --no-codesign  # then archive in Xcode

# Windows
flutter build windows --release
```

Versioning follows `pubspec.yaml` (`version: 1.0.0+1`) and Git tags (`v1.0.0`). Supabase migrations are additive, timestamped, and applied via Supabase CLI.

---

## 🗺 Roadmap (from CHANGELOG)

- [ ] Dark mode (complete token migration)
- [ ] Hindi & regional language ARB files
- [ ] PWA web build with service worker
- [ ] Meilisearch for product search
- [ ] Seller analytics dashboard
- [ ] Delivery partner route optimization
- [ ] Automated testing pipeline (GitHub Actions)

---

## 📄 License

Proprietary — all rights reserved. This is not an open-source project.

---

## 🤝 Contributing

Internal team only. See `CONTRIBUTING.md` (if present) for code-style, branch strategy, and PR checklist.

---

## 📞 Support

For issues with the codebase, contact the Infinity engineering team. For Supabase/Edge Function logs, check the Supabase dashboard → Logs → Edge Functions / Postgres.