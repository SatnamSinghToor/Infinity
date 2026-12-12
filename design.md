# Infinity — Product, UI & System Design

> **Document status:** Living design reference for the code at `main` (`0509456cde`, `pubspec.yaml` `1.0.1+2`, after PR #30).
> **Audience:** Product designers, Flutter engineers, backend/Supabase engineers, QA, and reviewers.
> **Companion docs:** [README](README.md) for setup · [ARCHITECTURE.md](ARCHITECTURE.md) for client notes · [DATABASE.md](DATABASE.md) & [API.md](API.md) for table/RPC detail · [supabase/README.md](supabase/README.md) for migration-chain rules · [SECURITY.md](SECURITY.md) for policy.

---

## Contents

1. [How to read this document](#1-how-to-read-this-document)
2. [Product definition & design principles](#2-product-definition--design-principles)
3. [Editions, roles & identities](#3-editions-roles--identities)
4. [Experience architecture & navigation](#4-experience-architecture--navigation)
5. [Visual design system](#5-visual-design-system)
6. [Component catalog & UI house rules](#6-component-catalog--ui-house-rules)
7. [Client architecture & state ownership](#7-client-architecture--state-ownership)
8. [Domain model & money design](#8-domain-model--money-design)
9. [State machines & transactional invariants](#9-state-machines--transactional-invariants)
10. [Security & trust boundaries](#10-security--trust-boundaries)
11. [Backend catalog & live-vs-repo drift](#11-backend-catalog--live-vs-repo-drift)
12. [External integrations](#12-external-integrations)
13. [Platform, build & release design](#13-platform-build--release-design)
14. [Testing & quality strategy](#14-testing--quality-strategy)
15. [Performance, resilience & observability](#15-performance-resilience--observability)
16. [Decision log (ADRs) & open roadmap](#16-decision-log-adrs--open-roadmap)
17. [Design checklists for new work](#17-design-checklists-for-new-work)

---

## 1. How to read this document

Infinity is a working codebase with historical layers, so this document separates three kinds of statements:

| Label | Meaning |
| --- | --- |
| **Rule (enforced)** | Held in place today by a database guard/trigger/RPC, a Dart/SQL test, or a CI job. Changing it requires changing that guard or test deliberately. |
| **Current** | How the checked-in code behaves today, even where migration is still in progress (for example, screens still reading `AppConstants`). |
| **Open / planned** | A verified gap or hardening item that is **not** yet enforced. Never treat these as shipped guarantees. |

When prose and code disagree, the order of truth is:

1. `supabase/migrations/` (and, where drift is noted, the live project's function definitions) and `supabase/tests/`.
2. `lib/` and `supabase/functions/`.
3. Tests under `test/` (including source-pin tests) and `.github/workflows/`.
4. Older reference docs (`API.md`, `DATABASE.md`, `DEPLOYMENT.md`, `CONTRIBUTING.md`), some of which still use the former **DugguStore** name, pre-flavor commands, or older RPC signatures.

---

## 2. Product definition & design principles

### 2.1 What Infinity is

Infinity (`AppConstants.appName = 'Infinity'`, tagline *"Same-day delivery for everything your home needs"*) is an India-first hyperlocal marketplace connecting four sides of one order:

- **Customers** shop local stores across categories, brands, and seasonal storefronts, and pay by UPI/cards via Razorpay, COD, wallet credit, or a mix, with coupons, loyalty redemptions, and an optional rider tip.
- **Sellers** run a store workspace: catalogue with sizes/variants, promotions, order preparation, returns/reviews, growth and restock guidance, earnings, and payouts.
- **Delivery partners** run a fulfillment workspace (or the standalone **Infinity Rider** app): availability, claims and assigned runs, multi-stop route planning, in-app OSM navigation, COD cash visibility, and photo + customer-code proof of delivery.
- **Administrators** run a separate control desk: approvals/KYC, users, catalogue & moderation, orders, issues/returns/support, payouts, reliability, and risk alerts.

India-specific concepts are first-class, not bolted on:

- `en_IN` lakh/crore currency grouping (`₹1,15,000`, `₹99.50`) via `formatRupees`.
- Veg / non-veg marks (`#237A35` / `#D32F2F`).
- GST tax-invoice fields: seller `GSTIN`, HSN code, tax rate, taxable value, CGST/SGST (intra-state) or IGST (inter-state), place of supply, tax invoice number, and legacy-invoice flag.
- Indian ID and KYC formats (`lib/utils/indian_ids.dart`): PAN, Aadhaar, driving licence, GSTIN, FSSAI, IFSC/bank proof, vehicle RC/insurance.

### 2.2 Design principles

1. **The server prices money; the client promises and explains.** Cart totals, delivery fees, coupons, wallet caps, commissions, refunds, and rider earnings are derived or locked in PostgreSQL/Edge Functions. The client shows the promise clearly and flags discrepancies (`chargedDiffersFromPromise`: `> ₹0.50` is a mismatch, not rounding).
2. **History is frozen.** Once an order is placed, its line names, variants, paid unit prices, and GST snapshot never change because a seller later renamed, discounted, or hid a product. Reordering is a *new* quote at today's price and stock.
3. **Never disguise a failure as an empty state or a success.** "Couldn't load" with retry is not "No orders yet"; a failed write reverts optimistic UI and speaks via `roleSay` / `RoleInlineError`.
4. **Four roles, three surface temperaments.** Customer = warm storefront; seller & rider = focused operational workspaces built on `role_common.dart`; admin = an ink-and-paper control desk (`AdminChrome`), not another orange shop screen.
5. **One primary action per view.** Brand orange is reserved for primary actions and key highlights; slate, hairlines, and neutral surfaces keep secondary controls quiet.
6. **Fit the install to the job.** `AppEdition` lets delivery partners install a smaller, store-free Rider binary from the same tree.
7. **Degrade honestly.** Missing fonts, offline reads, unconfigured Google/Firebase/AI keys, or unavailable riders degrade visibly or predictably rather than crashing startup.

---

## 3. Editions, roles & identities

### 3.1 Two apps from one tree (`AppEdition`)

`lib/app/app_edition.dart` decides the edition **once at startup** through a map of role → `HomeBuilder`, not scattered `--dart-define` string checks. Because `RootRouter` only reaches a role through that map, an edition that omits a role never links that role's home through the router.

| Property | Full marketplace (`customer` flavor) | Infinity Rider (`rider` flavor) |
| --- | --- | --- |
| Entrypoint | `lib/main.dart` (`fullEdition()`) | `lib/main_rider.dart` (`riderEdition()`) |
| `AppEdition.name` | `'full'` | `'rider'` |
| Android `applicationId` | `com.infinitystore.app` | `com.infinitystore.app.rider` (`applicationIdSuffix ".rider"`) |
| Android label | `Infinity` | `Infinity Rider` |
| Roles served | `customer`, `seller`, `delivery`, `admin` | `delivery` only |
| Walkthrough (`onboarding`) | Yes (signed-out, first run on device) | No |
| Guest browsing (`guestBrowsing`) | Yes ("Skip" → `MainShell`) | No store to skip to |
| Providers registered | All 9 (incl. `DeliveryEtaProvider` proxy) | `AuthProvider`, `NotificationProvider` only; customer providers are looked up optionally (`read<CartProvider?>()`) |
| Named festival routes | 12 routes (`/diwali`, `/holi`, …) | None |
| Store-only artwork | Festival, onboarding, night-sky assets | Excluded from the Android package (~12 MB saved); `NightSky` not loaded |
| Split per ABI | Optional | Release builds use `--split-per-abi` |
| Other-role sign-in | Role's own home | `WrongEditionScreen(role: …)` tells a customer/seller/admin this is the Rider app |
| Firebase push | Active when `google-services.json` names `com.infinitystore.app` | Gradle skips `com.google.gms.google-services` until `google-services.json` also names `com.infinitystore.app.rider`; app runs with push off |

**Current packaging caveat:** heavy native plugins (maps, ML Kit, PDF, Razorpay) are declared once in `pubspec.yaml`, so they still ship in Rider. Moving store-only plugins into a separate package is a future size optimization.

### 3.2 Authentication & session identity

| Mechanism | Entry & behavior | Source |
| --- | --- | --- |
| Email + password | `signUp`, `signIn`; HIBP password check via `PwnedPasswordService` | `auth_provider.dart`, `pwned_password_service.dart` |
| Password recovery | `sendPasswordReset(email)` → email link `com.infinitystore.app://reset-password#access_token=…&type=recovery` → `DeepLinkService` → `completeAuthCallback` → `ResetPasswordScreen` | `deep_link_service.dart`, `AndroidManifest.xml` |
| Phone OTP | `signInWithPhone` through `phone-login` Edge Function; rate-limit code `'too_many_attempts'` maps to localized copy | `auth_provider.dart`, `supabase/functions/phone-login` |
| Google | `GoogleAuthService.signIn()`; button renders `SizedBox.shrink()` unless `--dart-define=GOOGLE_SERVER_CLIENT_ID=…` (Web OAuth client id) is set | `google_auth_service.dart`, `google_auth_button.dart` |
| Guest | `continueAsGuest()` in full edition; browse/cart locally, sign-in required to sync/checkout; guest cart merges by composite key on login | `root_router.dart`, `cart_provider.dart` |
| Role selection / upgrade | `switchRole`, `becomeSeller`, `becomeDeliveryPartner`; seller/rider operations remain gated by review/KYC and rider-online RPC rules | `auth_provider.dart`, `20261210120000` §2, §8 |

**Session storage rules (enforced):**

- `SupabaseService.client` uses `AuthFlowType.implicit` with `autoRefreshToken: true` (PKCE verifier storage is not wired).
- Sessions persist in `flutter_secure_storage` (`SessionStore`, iOS `first_unlock_this_device`), never primarily in `SharedPreferences` (`security_pins_test`).
- **Legacy migration:** `SessionStore.read()` removes the old `SharedPreferences` copy **only after** `await write(legacy)` returns `true`; a locked/failing keystore keeps the legacy copy and retries next launch (`session_store_test`).
- **Write ordering:** `AuthProvider._sessionQueue` serializes `_persistSession` / `_clearPersistedSession` so a late token-refresh event cannot rewrite a session after sign-out.
- **Sign-out:** awaits Supabase sign-out (local state still clears if network fails), then `GoogleAuthService.signOut()` (so the account chooser appears next time), then `_sessionQueue` + `_clearPersistedSession()`, then clears profile/online/guest state; `RootRouter` resets cart, wishlist, orders, notifications, and wallet in memory so the next user never inherits them.

---

## 4. Experience architecture & navigation

### 4.1 Startup and root routing

```mermaid
flowchart TD
    A["main() / main_rider.dart"] --> B["Set AppEdition.current"]
    B --> C["ErrorReporter.start + Analytics.start"]
    C --> D["AppFonts.prepare (bundled, no runtime fetch)"]
    D --> E["PushService.start + system bars (kAppOverlayStyle)"]
    E --> F["MaterialApp (builder: appChrome) -> SplashScreen"]
    F -->|"2.1s min / 5s max, 450ms handoff"| G["RootRouter"]
    G --> H{"auth.initialized?"}
    H -->|"No"| L["Centered loading scaffold"]
    H -->|"Yes"| I{"Signed in?"}
    I -->|"No: guest + full edition"| M["MainShell (store)"]
    I -->|"No: full + walkthrough unseen"| N["OnboardingScreen -> Login or Skip"]
    I -->|"No: walkthrough seen / rider"| O["LoginScreen"]
    I -->|"Yes"| P["_syncUserData (once per uid)"]
    P --> Q{"edition.homeFor(role)"}
    Q -->|"Builder found"| R["Role home + 380ms fade/scale"]
    Q -->|"Null"| S["WrongEditionScreen"]
    G -.->|"Sign-out"| T["_forgetSignedOutUserData -> Login"]
    F -.->|"Full app post-frame"| U["DeepLinkService.start + markAppReady"]
```

**`_syncUserData` (on sign-in / account change):**

- Loads cart (`loadCart`, merging guest lines), wishlist, orders + `watchAllStatuses()`, notifications + `watchLive()`, and wallet transactions.
- Warms `OrderProvider.loadPricing()` once authenticated RLS allows reading `platform_config`, before checkout quotes fees.
- Requests push permission **after sign-in** (`PushService.askPermission()`), never at cold launch (`security_pins_test`).
- Foreground push refreshes the notification inbox via `PushService.onPush`.

### 4.2 Shells and primary destinations

Task screens (product detail, search, store, checkout, order detail/tracking, settings, auth) push **over** the shell and cover the bottom bar: they are steps in a task, not peer destinations.

| Role | Frame | Bottom tabs (in order) | Deeper / cross-cutting destinations |
| --- | --- | --- | --- |
| Customer / guest | `MainShell` + `BottomNavWidget` | **Home**, **Categories**, **Cart**, **Profile** | My Orders (under Profile) → Order Detail → Tracking / Invoice / Reorder / Support; Wishlist, Wallet, Loyalty, Scheduled reorders, Addresses, Payment methods, Payouts, Deals, Brands, Store, Help/Support chat, 12 festival routes |
| Seller | `SellerDashboardScreen` + `RoleBottomNav` | **Home**, **Products**, **Orders**, **More** | Add/edit product (+ AI draft review, variants, images), product detail/funnel, Promotions, Boost requests, Insights, Earnings & payouts, Returns, Reviews, Store profile / Business details / Store location picker, KYC documents |
| Delivery | `DeliveryDashboardScreen` + `RoleBottomNav` | **Home**, **Deliveries**, **Earnings**, **More** | Route plan (nearest-next-stop), In-app Navigate (OSM + OSRM polyline), Cash/COD summary, Edit profile / Partner profile, Settings, KYC documents |
| Admin | `AdminScope` + `AdminAppBar` + `RoleBottomNav` | **Home**, **Users**, **Moderation** | Modules hub: Approvals/KYC, Orders, Payouts, Order issues, Return requests, Support, Reliability, Risk alerts, Categories, Banners, Festivals, Sponsored slots, Batch background removal |

**Shell behaviors:**

- `MainShell` builds each of its four tabs on first open and keeps visited tabs alive (scroll position and search preserved); arriving tabs fade in over **190 ms** from `0.55` opacity. `MainShell.goTo(context, index)` switches tab and pops back to the shell's first route.
- `kDiwaliAsHome` (`lib/diwali/diwali_config.dart`) can swap the Home tab itself for `DiwaliPage`; normally festivals are reached from Home chips / routes.
- `MainShell` and role shells use `extendBody: true` with bottom list padding around **100–110 px** so the last card clears the floating bar.
- Root swaps (`RootRouter`) cross-fade over **380 ms** (`easeOutCubic` in / `easeInCubic` out, scale `0.98 → 1.0`) so first-frame Home construction never reads as a hard freeze.

### 4.3 Deep links & push taps

- **App scheme:** `com.infinitystore.app://reset-password` (`autoVerify="false"` custom scheme; Android queries also declare `upi`, `tez`, `paytmmp`). Only `uri.host == 'reset-password'` is handled today; URIs arriving before the provider tree is ready queue in `_pendingUris` until `markAppReady()`.
- **Order entry points:** `orders_screen.dart` and `notifications_screen.dart` both open `OrderDetailScreen(orderId: …)` (`order_detail_test`).
- **Tracking on cold/deep entry:** `OrderDetailScreen` and `OrderTrackingScreen` call `OrderProvider.findOrder(orderId)` instead of inventing a ₹0 stand-in order, and subscribe to `watchOrderStatus(orderId)` while open. "Couldn't load" (retryable, `lookupFailed`) stays distinct from "Order not found".

---

## 5. Visual design system

Measurements live in `lib/utils/tokens.dart`; theme wiring lives in `lib/theme/app_theme.dart`; semantic colors are `AppTokens` (a `ThemeExtension` read via `context.tokens`). Legacy color aliases remain in `lib/utils/constants.dart` while screens migrate.

### 5.1 Brand & color roles

Brand orange (`#FF7A1A`) marks **primary actions**. Dark ink (`#20252E`) sits on filled orange buttons — white on this orange would fail contrast, and `tokens_test.dart` pins the pair at **WCAG ≥ 4.5:1**. Cool slate (`#879BA5`) supports secondary/data UI so the screen does not turn into competing orange callouts.

#### Light palette (shipped — `AppTokens.light` == `AppConstants` aliases)

| Token | Hex | Role |
| --- | --- | --- |
| `surface` | `#F7F7F7` | Scaffold / page ground |
| `surfaceAlt` | `#F2F2F2` | Grouping bands and strips |
| `card` | `#FFFFFF` | Cards, sheets, dialogs |
| `field` | `#FFFFFF` | Filled input backgrounds |
| `textPrimary` | `#20252E` | Primary ink; also text on brand-orange buttons |
| `textSecondary` | `#6E6E6E` | Captions, hints, secondary metadata |
| `border` | `#EBEBEB` | Default hairlines, dividers, field outlines |
| `primary` | `#FF7A1A` | Brand orange: primary CTA, active accents, focused field border |
| `accent` | `#879BA5` | Cool slate supporting accent |
| `danger` | `#E53935` | Destructive actions, field errors, negative trends |
| `success` | `#43A047` | Positive status, free/wallet/discount credits |

`theme_mode_test.dart` pins `AppTokens.light` to equal the matching `AppConstants` colors so a migrated widget beside an un-migrated one renders identical ink.

#### Domain & component colors (`AppConstants` / `app_theme.dart`)

| Name | Hex | Use |
| --- | --- | --- |
| `blackColor` | `#0B0B0F` | Deepest ink / display accents |
| `vegGreen` / `nonVegRed` | `#237A35` / `#D32F2F` | FSSAI-style veg / non-veg product marks |
| `discountBlue` | `#2F6FC9` | Discount callouts on cards |
| `cardBorder` | `#E3E6EB` | Outlined-button & card hairline |
| `imageBackground` | `#F8F8F8` | Neutral product-media well |
| Utility header gradient | `#FFFFFF → #F7F7F7` | `headerGradient`; `GradientAppBar` currently paints flat `backgroundColor` so status bar and content read as one piece |
| Home header gradient | `#FFF7D8 → #FFE7A1` | `homeHeaderGradient`: warm butter-yellow storefront header |
| SnackBar | `#252525` bg, `#FFFFFF` text, `#FFB37A` action | Floating action outcome (`roleSay`) |
| Disabled button | `#E4E6E8` bg, `#6E6E6E` fg | Primary disabled state |

#### Dark palette (`AppTokens.dark` — defined & tested, **not shipped**)

`surface #141110`, `surfaceAlt #1D1917`, `card #1F1B19`, `field #262120`, `textPrimary #F4EFE8`, `textSecondary #A79C90`, `border #332C28`, `primary #FFA06B`, `accent #B2C0C7`, `danger #EF5350`, `success #66BB6A`.

Both apps pin `themeMode: ThemeMode.light` on purpose: the two nav bars and `NotificationBell` already honor `context.tokens`, while most screens still read `AppConstants`. `theme_mode_test` verifies luminance ordering, `lerp`, `copyWith`, light/dark parity, and blocks removing `ThemeMode.light` while legacy color callers remain. **Rule for new UI:** always use `context.tokens` + `AppSpacing` / `AppRadius` / `AppType`, never add new `AppConstants.<color>` dependencies.

#### Admin desk palette (`AdminChrome` / `AdminScope`)

Admin intentionally swaps the storefront for a quieter operations surface: `ink #161311` (app bar), `cream #F6F1E8` (on-ink text), `paper #F3EEE6` (surface), `surfaceAlt #E9E1D4`, `card #FFFCF8`, `line #E3DACD`, `saffron #C6531A` (primary, used sparingly, with cream on-primary), `muted #6E655C`, `text #1C1814`, `success #2F7D4A`, `danger #C0392B`, `accent #8A8178`. Admin cards are flat with a `1 px` `line` border and **16 px** radius; `AdminScope` registers `AdminChrome.tokens` so shared role widgets adapt inside the desk.

### 5.2 Typography

- **Primary family:** **Poppins** (Thin 100 → Black 900 + italics), bundled in `assets/fonts/` and registered as `fontFamily: 'Poppins'` so bold uses real faces rather than engine-synthesized strokes.
- **Accent family:** **Playfair Display** (Bold, Bold Italic) for editorial/display moments; **DiwaliSerif** / **DiwaliDisplay** for festive artwork typography.
- **Offline-first loading:** `AppFonts.prepare()` sets `GoogleFonts.config.allowRuntimeFetching = false`, registers SIL OFL license texts (`OFL-Poppins.txt`, `OFL-PlayfairDisplay.txt`), and preloads first-frame faces (w400/w500/w600) with a **3 s** non-throwing timeout. `fonts_test.dart` rejects unbundled `GoogleFonts.*` families and checks every requested weight/italic has its `.ttf`.

| `AppType` style | Size / weight / line-height | Typical use |
| --- | --- | --- |
| `display` | 28 · w600 · 1.20 | Hero / splash / major figures |
| `title` | 21 · w600 · 1.25 | Screen titles |
| `appBarTitle` | 19 · w600 · 1.25 | App bar title (matches `AppBarTheme`) |
| `heading` | 16 · w600 · 1.30 | Section & card headings |
| `body` | 14.5 · w500 · 1.40 | Body copy |
| `bodyBold` | 14.5 · w600 · 1.40 | Emphasized body / amounts |
| `label` | 14 · w600 · 1.30 | Control & chip labels |
| `caption` | 12.5 · w500 · 1.35 | Smallest supporting caption |

Component defaults in `buildAppTheme()`: button labels **14.5 / w500** (Poppins runs heavy above w500 on buttons), input hints/labels **13.5** (floating label w600 orange), dialog title **18 / w600**, dialog body **14** secondary, snackbar **13** white.

**Numbers & currency:** `formatRupees(num)` uses `en_IN` grouping with 0 decimals for whole rupees and 2 otherwise. PDF invoices intentionally write **`Rs.`** because `pdf`'s built-in Type-1 fonts lack the `₹` glyph (`InvoiceService`).

### 5.3 Spacing, layout & breakpoints

`AppSpacing` sits on an even 4-pt sub-grid (`tokens_test` asserts ascending order and `% 2 == 0`):

| Token | Value | Named rhythm |
| --- | --- | --- |
| `xxs` | 2 | Tight icon/badge offset |
| `xs` | 4 | Inline icon–label gap |
| `sm` | 8 | Compact stack gap |
| `md` | 12 | `listGap` (between list cards), `sectionGap` (title → content) |
| `lg` | 16 | `gutter` (screen side inset), `cardPadding` (card interior) |
| `xl` | 24 | Major block separation |
| `xxl` | 32 | Section-to-section breathing room |
| `xxxl` | 48 | Hero / empty-state spacing |

- Standard screen list padding: `EdgeInsets.fromLTRB(16, 12–16, 16, 100–110)` when above a floating nav bar.
- Input content padding: `16 × 14`.
- Breakpoints (`AppConstants`): `mobileBreakpoint = 500`, `tabletBreakpoint = 899`. Dense four-across stat rows (`RoleStatCard(dense: true)`) tighten type/padding on phones.
- System frame (`appChrome` in `lib/app/app_chrome.dart`): `SystemBars.apply()`, `kAppOverlayStyle` (white Android nav bar, dark icons, no divider/scrim), and a white bottom strip of `viewPadding.bottom` height when the keyboard is closed so content never shows under the gesture bar. Wraps every screen in `AppLifecycleRecovery`.

### 5.4 Shape, elevation & borders

| Token | Value | Use |
| --- | --- | --- |
| `AppRadius.sm` | 8 | Small chips / compact tiles |
| `AppRadius.md` / `lg` / `button` | 10 | **One shared 10 pt corner** across product cards, buttons, fields, and floating navs (`card`, `field`, `action` `BorderRadius`) |
| `AppRadius.xl` | 20 | Dialogs (`BorderRadius.circular(20)`), top corners of modal sheets (`AppRadius.sheet`), featured panels |
| `AppRadius.pill` | 999 | Chips, status pills, toggles |

- Surfaces are **flat** (`elevation: 0`, `surfaceTintColor: Colors.transparent`, `scrolledUnderElevation: 0`): hierarchy comes from surface contrast, hairlines (`#EBEBEB` / `#E3E6EB`), and spacing, with at most a very soft `0.04`-opacity blur-8 shadow on order/cards that need lift.
- Fields keep the same `AppRadius.field` (10) outline in every state: `1 px #EBEBEB` resting, `1.5 px #FF7A1A` focused, `1 px #E53935` error (`1.5 px` focused error).
- Bottom sheets are white with `showDragHandle: true` and `AppRadius.sheet` (`20 / 20 / 0 / 0`).

### 5.5 Controls & touch targets

| Control | Theme contract |
| --- | --- |
| Primary (`ElevatedButton` / `FilledButton`) | `#FF7A1A` fill, `#20252E` label (14.5/w500), min height `AppControl.md = 48` (`lg = 52` for screen-level CTAs), `AppControl.padding = 18h × 10v`, radius 10, zero elevation |
| Secondary (`OutlinedButton`) | `#20252E` label, `1 px #E3E6EB` border, min `64 × 48`, same padding/radius |
| Tertiary (`TextButton`) | `#20252E` label, 14.5/w500 |
| `IconButton` | `#6E6E6E` glyph, minimum `48 × 48`, padded tap target |
| FAB | `#FF7A1A` bg / `#20252E` fg in storefront; saffron / cream in `AdminScope` |
| Disabled | `#E4E6E8` fill / `#6E6E6E` label; `Pressable` does not dip when disabled |
| Action feedback | `roleSay(context, msg)` hides the current snackbar and shows one floating snackbar (max 2 lines, ellipsis, `16,0,16,16` inset) |

`AppControl.sm = 48`, `md = 48`, `lg = 52`: **48 logical px is the minimum comfortable tap target** (`tokens_test`).

### 5.6 Motion & haptics

| Motion | Duration / curve | Where |
| --- | --- | --- |
| `AppDurations.fast` | 150 ms | Press dips, ticks, highlights |
| `AppDurations.base` | 250 ms | Sheets, fades, expanding cards |
| `AppDurations.slow` | 450 ms | Screen changes; Splash → `RootRouter` handoff |
| `Pressable` | `pressedScale = 0.95`, 18 px move slop cancels press as scroll, `HapticFeedback.selectionClick()` on tap | Pointer-only `Listener` wrapper: never steals the gesture arena from the wrapped button; wraps non-button tiles via `GestureDetector` when `onPressed` is given |
| Page push | `CupertinoPageTransitionsBuilder` on Android & iOS | One slide-in language across both mobile targets |
| Root swap | 380 ms fade + `0.98 → 1.0` scale | Onboarding → Login/Store, Login → Home, Sign-out |
| Customer tab switch | 190 ms fade from 0.55 | `MainShell` (keeps other tabs alive) |
| Splash | 1700 ms internal animation; 2.1–5 s window | Brand reveal while session/profile initialize |
| Voice search | `assets/sounds/voice_start.wav`, `voice_done.wav` | `VoiceSound` |

### 5.7 Iconography, imagery & maps

- **Icons:** `iconsax_flutter` is the primary set; `lucide_icons_flutter` is also available. Role bottom bars pair outline and filled Iconsax glyphs for inactive/active states.
- **Customer bottom bar:** glyphs normalized inside a **24 px** box at ~20–21.2 px visual size so differently-padded glyphs read at equal weight and the bar stays quiet.
- **Product media:** `AppNetworkImage` / `AdaptiveImage` backed by `cached_network_image`, neutral `#F8F8F8` wells, first-letter fallback when an image or deleted product has none, deterministic gradient fallbacks (`Product._gradientKeys`), veg/non-veg badges, MRP strike-through + discount percentage.
- **Maps:** `flutter_map` + OpenStreetMap raster tiles (`https://tile.openstreetmap.org/{z}/{x}/{y}.png`) shared by customer tracking and rider in-app navigation (`delivery_in_app_navigate_test`), road polyline from `RouteService.fetch` with straight-line fallback and `OsmAttribution` on map surfaces; turn-by-turn handoff via `LaunchActions.directions` (Google Maps), phone dial via `LaunchActions.call`.

### 5.8 Accessibility & localization

- **Contrast:** dark-on-orange primary buttons (`≥ 4.5:1`, tested); light/dark token luminance ordering and secondary-text midpoint tested (`tokens_test`).
- **Targets:** ≥ 48 dp controls; destructive actions require confirmation / recorded reasons in role flows.
- **One-line house rule:** text inside buttons, chips, app bars, snackbars, search bars, badges, and product/home/search/wishlist cards uses `maxLines: 1` + `TextOverflow.ellipsis` (`one_line_rule_test`). Paragraphs and order detail bodies wrap intentionally; `roleSay` allows 2 lines.
- **Localization:** ARB-first (`lib/l10n/app_en.arb` → generated `AppLocalizations` in `lib/l10n/`, `nullable-getter: false`, English bundled today). **Every** string key needs an `@key` translator description and placeholders (`l10n_test` verifies every `l10n.*` reference exists and `bottom_nav` reads l10n labels). New UI copy goes in `.arb`, never hard-coded in shared widgets.
- **Still open:** screen-reader semantics audit, reduced-motion setting, large-text stress pass on dense stat rows, and additional shipping locales (Punjabi/Hindi) beyond the l10n plumbing.

### 5.9 Seasonal storefronts

Twelve festival modules live in `lib/<festival>/` with media in `assets/<festival>/`: **Diwali, Holi, Navratri, Eid, Christmas, Ganesh, Raksha Bandhan, Janmashtami, Makar Sankranti, Onam, Baisakhi, Maha Shivratri** (plus shared `assets/festival/` and `lib/widgets/festival_*`, `night_sky.dart`, `festival_artwork.dart`). `festive-ui/` holds static HTML reference mock-ups only (not shipped). Festival windows and Home chip visibility are governed by each module's `*_config.dart` and covered by `festival_window_test` / `festival_chip_visibility_test` / `diwali_storefront_test`. Rider excludes festival assets and routes (`app_edition_test`).

---

## 6. Component catalog & UI house rules

### 6.1 Shared state components (`lib/widgets/role_common.dart`)

Every list/workspace screen distinguishes four read states plus section-level and write failures:

| Component | Purpose | When to use |
| --- | --- | --- |
| `RoleBody` | Composes `loading` (`RoleLoading`), `failed` (`RoleError` with `onRetry`), else `child` | Whole-screen/workspace reads |
| `RoleLoading` | Centered spinner + calm loading message | Initial load with nothing cached |
| `RoleError` | Full-body error title/body + retry action | Screen-level load failure with no content |
| `RoleInlineError` | Compact inline failure + retry | A section (options, reviews, referral row) failed while the rest of the page is usable |
| `RoleEmpty` | Icon, empty title/body, optional CTA | Confirmed zero results (never a failed request) |
| `RoleEmptyNote` | Quiet empty note inside a section | Sub-list has nothing |
| `RoleStatCard` | White KPI tile: orange (or custom) icon, bold value, grey label, optional trend (`dense` for 4-up) | Role Home metrics |
| `RoleStatusChip` / `RoleCard` | Consistent status pill (`RoleStatusChip.titled`) & card container | Order, payout, application, alert rows |
| `roleSay` | Single one/two-line floating snackbar replacing any previous one | Every action outcome/failure |

### 6.2 Key shared widgets

| Area | Widgets / files | Notes |
| --- | --- | --- |
| App bars | `GradientAppBar`, `PlainAppBar`, `AdminAppBar` | Centered 19/w600 title & status-bar-matched ground; `PlainAppBar` = 64 px left back + title + hairline for focused tasks |
| Navigation | `BottomNavWidget`, `RoleBottomNav`, `MainShell.goTo` | Token-driven bar color (`nav_tokens_test`), `AppRadius.card` floating container |
| Catalog | `ProductCard` (`ProductCardMetrics.cellHeight`), `ProductGridSkeleton`, `CategoryTile`, `CategoryIconTab`, `CategoryPickerSheet`, `home_all_sections`, `home_brand_store_sections`, `chip_store_sections`, `listing_common` | Live rating/discount/veg, stock-aware ADD / stepper, `"N options"` when `variantCount > 1` |
| Buying | `VariantSheet`, `CartAction`, `checkout_address_sheets`, `DeliveryAddressSheet` | Per-variant stock check (`product.canAddMore(variantId:)`) |
| Media | `ProductHero`, `ProductGallery`, `AppNetworkImage`, `AdaptiveImage` | Cached gallery, initials fallback |
| Search & AI | `VoiceSearchButton`, `VoiceSearchSheet`, `AiDraftReviewSheet` | AI copy is always editable draft + unknown-facts list before "Use this text" |
| Delivery | `run_stops.dart`, `partner_profile.dart`, `OsmAttribution` | Pickup/drop stop checklist & route sequencing |
| Store customization | `EditBadge`, `EditTools` (`EditModeProvider`) | In-place storefront/festival editing affordances |
| System | `Pressable`, `LiveEntrance`, `AppLifecycleRecovery`, `FormSection`, `NotificationBell` | Shared interaction & resume behavior |

### 6.3 Non-negotiable UI house rules

1. **No silent failures:** no empty `catch {}` on user-visible actions; revert optimistic state and announce via `roleSay` or inline error (`silent_catch_test`).
2. **No new hard-coded color aliases:** use `context.tokens`; measurements from `AppSpacing`, `AppRadius`, `AppControl`, `AppDurations`, `AppType`.
3. **Single-line chrome:** `maxLines: 1` + ellipsis in controls/bars/cards (`one_line_rule_test`).
4. **Strings via l10n:** add key + `@key` description + placeholders in `app_en.arb`, run `flutter gen-l10n` / `flutter pub get`, reference `l10n.<key>`.
5. **Futures named intentionally:** `unawaited_futures: true` — either `await` or wrap deliberate fire-and-forget in `unawaited(...)` (`analysis_options.yaml`).
6. **Mounted-safe async gaps:** use `SafeState` / `safeSetState` / `if (!mounted) return;` and `context.mounted` across awaits.
7. **No `TODO` / `FIXME` left in `lib/**.dart`:** `Code Quality` fails on them; track work in issues/roadmap instead.

---

## 7. Client architecture & state ownership

### 7.1 Layered view

```mermaid
flowchart LR
    subgraph UI["Presentation (lib/screens, lib/widgets, lib/<festival>)"]
        S["Screens & shells"]
        W["Shared widgets (role_common, ProductCard, Pressable)"]
    end
    subgraph State["Application state (lib/providers, ChangeNotifier)"]
        P["Auth · Product · Cart · Order · Wishlist · Notification · Wallet · EditMode · DeliveryEta"]
    end
    subgraph Services["Integration & domain helpers (lib/services, lib/utils)"]
        SV["SupabaseService · PaymentService · DeliveryProofService · Push · SessionStore · Route/Geocode · Invoice · Analytics · ErrorReporter"]
        UT["checkout_math · delivery_pricing · tokens · format · indian_ids"]
    end
    subgraph Backend["Supabase & external providers"]
        API["PostgREST + RLS"]
        RPC["Guarded SQL RPCs & triggers"]
        RT["Realtime channels"]
        ST["Storage buckets"]
        EF["Deno Edge Functions"]
        EXT["Razorpay · FCM · OpenAI/Groq · OSM/OSRM/Nominatim · ML Kit"]
    end
    S --> P
    W --> P
    P --> SV
    P --> UT
    SV --> API
    SV --> RPC
    P --> RT
    SV --> ST
    SV --> EF
    SV --> EXT
```

Every backend call goes through `SupabaseService.client` (nothing caches a private copy), so tests can inject a mock-HTTP `SupabaseClient` via `SupabaseService.client = …` and restore with `SupabaseService.reset()`.

### 7.2 Provider ownership

| Provider | Owns | Sync / realtime & failure contract |
| --- | --- | --- |
| `AuthProvider` | Session, `userId`, `UserRole`, profile fields, guest flag, `profileStale`, addresses, seller/rider onboarding & `_isOnline` | Keystore queue (`_sessionQueue`); profile retry backoff (2 s / 6 s / 15 s) + `profileStale`; rider `setOnlineStatus` → `set_rider_online` RPC (reverts `_isOnline = !online` on failure); `addAddress`/`updateAddress` rely on DB single-default trigger; `setDefaultAddress` → `set_default_address` RPC |
| `ProductProvider` | Paged active catalogue (with active `product_variants` embedded), categories/sub-categories/icons/card images, store brand names, `_variantCounts`, `usingLiveData`, `loadFailed` | Bounded `.range(from, from + pageSize - 1)` up to `maxProducts`; change-only Realtime channel on `products` + `product_variants` → 350 ms debounced silent reload; keeps previous data on failure; `autoload: false` for tests |
| `CartProvider` | `List<CartItem>` keyed by `cartKey`, quantities, per-variant stock caps, `_loadedFor`, `loadFailed`, `syncFailedInternal` | Local-first add/update; server upsert on `(customer_id, product_id, variant_id)`; `loadCart` drops inactive/zero-stock variant rows, clamps over-stock quantities, merges guest lines by `cartKey` within stock; plain-line delete filters `variant_id IS NULL`; `chooseVariant` deletes replaced composite key; `retrySync()` re-sends |
| `OrderProvider` | Customer orders (`Order.fromSupabaseRow`), `isLoading`, `lookupFailed`, `lastError`, static `DeliveryPricing` (`loadPricing`) | Selects `Order.selectColumns`; `placeOrder` → `place_order` RPC (captures `PostgrestException.message` in `lastError`); `updateOrderStatus` optimistic with rollback (`_orders[at] = before`), routes `'cancelled'` → `cancel_order`; `copyWith(status:)` preserves all money/tax fields; single-order & all-order status streams cleaned up in `dispose` |
| `WishlistProvider` | Saved product ids/items | Loads per user; `resetLocal` on sign-out |
| `NotificationProvider` | In-app inbox, unread state | `loadNotifications`, `watchLive`, foreground push refresh, `resetLocal` |
| `WalletProvider` | Balance & `wallet_transactions` history | `loadTransactions`, `resetLocal` |
| `EditModeProvider` | Storefront edit-mode toggle | Drives `EditBadge` / `EditTools` |
| `DeliveryEtaProvider` | Rough per-seller ETA from customer delivery lat/lng & seller set | `ChangeNotifierProxyProvider2<AuthProvider, ProductProvider, …>` via `setInputs` (full app only) |

### 7.3 Service layer (`lib/services/`)

- **Backend & session:** `SupabaseService`, `SessionStore`, `GoogleAuthService`, `PwnedPasswordService`.
- **Commerce & documents:** `PaymentService` (Razorpay sheet + verify/claim), `UpiAppsService`, `InvoiceService` + conditional `invoice_file_saver.dart` (web/in-memory) / `invoice_file_saver_io.dart` (`dart:io` temp file), `ProductDescriptionService` (AI draft + mandatory review sheet), `BackgroundRemovalService` (ML Kit subject segmentation + admin batch cutouts).
- **Fulfillment & geo:** `DeliveryProofService` (code + photo → `complete_delivery_with_proof`), `DeviceLocationService`, `LocationTrackingService`, `GeocodingService` (Nominatim), `RouteService` (OSRM).
- **Discovery & media:** `VisualSearchService` (ML Kit image labeling / text recognition / cutout), `SearchHistory`, `VoiceSound`.
- **Platform & ops:** `PushService` (FCM + local notifications + token claim/release), `DeepLinkService`, `Analytics` (`app_events`), `ErrorReporter` (`app_errors`), `SystemBarsService`.

---

## 8. Domain model & money design

### 8.1 Entity overview

```mermaid
erDiagram
    PROFILES ||--o{ ADDRESSES : has
    PROFILES ||--|| SELLERS : "may be"
    PROFILES ||--|| DELIVERY_PARTNERS : "may be"
    SELLERS ||--o| STORES : brands
    SELLERS ||--o{ SELLER_DOCUMENTS : uploads
    DELIVERY_PARTNERS ||--o{ DELIVERY_PARTNER_DOCUMENTS : uploads
    PROFILES ||--o{ APPROVAL_REQUESTS : "reviewed via"
    CATEGORIES ||--o{ PRODUCTS : groups
    SELLERS ||--o{ PRODUCTS : lists
    PRODUCTS ||--o{ PRODUCT_VARIANTS : "sizes (cascade)"
    PROFILES ||--o{ CART_ITEMS : "product + nullable variant"
    PRODUCTS ||--o{ CART_ITEMS : selected
    PRODUCT_VARIANTS |o--o{ CART_ITEMS : selected
    PROFILES ||--o{ ORDERS : places
    SELLERS ||--o{ ORDERS : fulfills
    DELIVERY_PARTNERS |o--o{ ORDERS : delivers
    ORDERS ||--o{ ORDER_ITEMS : "frozen lines"
    PRODUCTS |o--o{ ORDER_ITEMS : "live join (cascade FK)"
    ORDERS |o--o| DELIVERY_PROOFS : "code + photo"
    ORDERS ||--o{ DELIVERY_EARNINGS : "per component"
    PROFILES ||--o{ WALLET_TRANSACTIONS : "credit / debit ledger"
    SELLERS ||--o{ PAYOUT_REQUESTS : requests
```

Other operational groups: `wishlist_items`, `reorder_schedules`, `coupons` + `coupon_usages`, loyalty & referrals (`apply_referral`), seller promotions & boost/sponsored slots, `verified_payments`, `order_cancellations`, `delivery_tracking`, `delivery_runs` / `delivery_run_stops`, `delivery_ratings`, product reviews & views, support conversations/messages, order issues & return requests, risk alerts, reliability admin views, `platform_config`, `device_tokens`, `login_rate_limits`, `app_events`, `app_errors`, `app_feedback`. Live-only additions (settlement, slots, refunds, COD collections) are listed in §11.3.

### 8.2 Units & money conventions

| Quantity | Storage / type | Convention |
| --- | --- | --- |
| Catalogue & order amounts | `numeric` in SQL / `double` in Dart | Rupees (`price`, `discount_price`, `subtotal`, `discount`, `delivery_fee`, `tip`, `total_amount`, `commission_amount`, `seller_payout`) |
| Wallet | `wallet_transactions.amount integer` (`> 0`, `type` CREDIT/DEBIT); `p_wallet_amount integer` | Whole rupees; balance = `sum(CREDIT) - sum(DEBIT)`; `walletUseFor` floors `min(payableWithoutTip, balance)` |
| Razorpay boundary | `amount` in paise (`int`) | Convert only at Edge/Razorpay boundary; verify exact paise against server quote |
| Rider earnings | `delivery_earnings.amount integer` | Whole rupees per component (`round(component)::int`); tip credited in full rounded rupees |
| Tolerance | `chargedDiffersFromPromise(promised, charged)` | `abs(diff) > 0.5` ₹ is a real mismatch; ≤ ₹0.50 is rounding |

### 8.3 Checkout math (`lib/utils/checkout_math.dart` & `delivery_pricing.dart`)

- **Per-seller split:** one cart produces one `orders` row per seller; multi-seller checkout can share one `payment_id` across those child orders (so `orders.payment_id` is deliberately **not** globally unique).
- **Delivery fee:** read from `platform_config` by DB, `create-razorpay-order`, and `OrderProvider.loadPricing()` using the same keys (`delivery_pricing_test`):
  - `delivery.free_threshold` (default **₹299**)
  - `delivery.base_fee` (default **₹29**)
  - `delivery.charge_per_store` (default **`true`**: charged per seller whose goods subtotal is below the threshold; `false`: once per cart)
- **Coupon:** `couponDiscountFor` = `(subtotal * discount_percent / 100)` clamped to `[0, max_discount]`; single-use per `(coupon_id, user_id)`.
- **Wallet:** never exceeds the bill without tip or the available balance; whole rupees.
- **Tip:** `tipOptions = [10, 20, 30, 50]`, server bounds `1..500` (`MAX_TIP = 500`); goes to the rider, never reduces seller payout; wallet does not pay the tip.
- **Promise:** `payableTotalFor = subtotal + deliveryFee - discount - walletUsed + tip`.
- **Loyalty:** delivered orders earn **1 point per ₹100**; redemption in **100-point steps → ₹10** wallet credit per 100 points, recorded atomically in wallet + ledger.

### 8.4 Variants & composite cart keys (enforced)

- DB `product_variants` columns: `id`, `product_id`, `name`, `price`, nullable `mrp`, `stock_qty`, `image_url`, `is_active`. `ProductVariant.fromMap` reads `name` (fallback `label`), `mrp ?? price`, `stock_qty` (fallback `stock`), `is_active` (fallback `is_available`) so a null MRP never drops every variant.
- `ProductProvider` embeds `product_variants(id, name, price, mrp, stock_qty, is_active, image_url)` in paged product selects and derives `_variantCounts` from active variants — no separate full-table count scan.
- `CartItem.cartKey` = `productId:variantId` when `variantId != null`, else `productId`; backed by `cart_items` `UNIQUE NULLS NOT DISTINCT (customer_id, product_id, variant_id)`.
- Stock precedence: active variant → `variant.stock_qty`; unknown/inactive variant on a variant-backed product → refused; plain line → base `product.stock` (`isAvailable`). Base `products.stock == 0` does not block an in-stock variant.
- Guest → account merge matches `cartKey` (never `product.id` alone) and clamps to stock; `chooseVariant` checks target stock and deletes the replaced server key; deleting a plain line adds `.isFilter('variant_id', null)` so it cannot wipe sibling variants.

### 8.5 Frozen order lines, invoices & reorder (enforced since PR #30)

- `Order.selectColumns` fetches `order_items` snapshots: `product_id`, `quantity`, `price_at_purchase`, `product_name`, `variant_id`, `variant_name`, `variant`, `hsn_code`, `tax_rate`, `taxable_value`, `tax_amount`, `cgst`, `sgst`, `igst`, plus today's `products(…)` join for photos/reorder.
- `CartItem.unitPrice = purchasePrice ?? variantPrice ?? product.price`; historical lines never carry today's `variantPrice`.
- `displayName` prefers frozen `product_name`; `displayVariant` prefers `variant_name`.
- **Missing joined product (`products == null`):** `Order.fromSupabaseRow` builds an unavailable stand-in `Product` from the snapshot (`hasLiveProduct = false`) so the line stays on the bill at what was paid; review/reorder skip it.
  - **Schema caveat:** `order_items_product_id_fkey` is `ON DELETE CASCADE` — hard-deleting a `products` row still deletes its `order_items` rows in SQL. Prefer deactivating products (`is_active = false`) to preserve order history; snapshot stand-ins cover unreadable/hidden joins and client resilience.
- **Order header money & tax:** `subtotal`, `discount`, `delivery_fee`, `wallet_used`, `tip`, `total_amount`, `payment_method`, `payment_status`, `seller_gstin`, `place_of_supply_state`, `tax_invoice_number`, `tax_invoice_issued_at`, `legacy_invoice`, `delivered_at`. `effectiveDiscount` uses recorded `discount > 0`, else derives the remainder `(subtotal ?? itemsSubtotal) + fee + tip - wallet - total` when `> ₹0.009`.
- **PDF invoice:** prints `TAX INVOICE` + invoice number when issued and non-legacy (else `ORDER INVOICE`), seller GSTIN & place of supply, frozen item/variant names, HSN/GST column when snapshots exist, frozen unit rates, recorded discount, fee, tip, wallet, total, and **non-double-counted** `Incl. IGST` or `Incl. CGST` + `Incl. SGST` lines. File sharing is chosen at compile time (`if (dart.library.io)`): temp-file `XFile(path)` on IO platforms, in-memory `XFile.fromData` on web.
- **Reorder:** looks up today's catalogue product (`hasLiveProduct`), resolves today's active `current.getVariant(variantId)` and its current price/stock, adds up to available stock, and reports added vs skipped counts — never reuses old paid prices.

### 8.6 Seller commission & payouts (enforced)

- Net goods = `subtotal - discount` (legacy fallback `total + wallet_used - delivery_fee - tip`).
- Trigger order on `orders`: `trg_protect_order_money` (`p`) runs before `trg_set_order_commission` (`s`), so clients cannot tamper with `subtotal`, `discount`, `commission_amount`, `seller_payout`, `total_amount`, `delivery_fee`, `tip`, or `wallet_used` — including same-status updates.
- `commission_amount = round(net_goods * commission_percent / 100, 2)`; `seller_payout = net_goods - commission_amount` (fee, tip, and wallet mechanics are excluded from commissionable net goods as defined by the function).
- `sellers.commission_percent` cannot be self-set on `INSERT` or `UPDATE` (`aaa_guard_seller_review`); default is `0` until admin sets it.
- `request_payout(p_amount, p_method, p_note)` locks the seller's payable rows/balance (`SQLSTATE 914002` on insufficient/unavailable balance) and records `payout_requests` for admin processing; `payout_balance()` reports available/locked figures.

### 8.7 Rider earnings formula (enforced, definer-only)

Configured through `platform_config` with defaults in `_infinity_rider_*()`:

| Component | `component` key | Rule (defaults) |
| --- | --- | --- |
| Base | `'base'` | `rider.base_fee` = **₹15** |
| Distance | `'distance'` | `round(min(km, rider.max_pay_km=12) * rider.per_km=₹6, 2)` where `km = haversine(pickup, drop) * 1.3` road factor from run-stop coordinates (`0` when coordinates missing) |
| On-time incentive | `'incentive'` | `+ rider.on_time_bonus` (**₹10**) when both stop timestamps exist and elapsed `ceil` minutes ≤ `rider.on_time_minutes` (**30**) |
| Late deduction | `'deduction'` | `− rider.late_penalty` (**₹5**) when elapsed minutes > `rider.on_time_minutes` |
| Tip | `'tip'` | `orders.tip` (> 0) |

Idempotency & integrity: partial unique index `delivery_earnings_order_component_uidx ON (order_id, component) WHERE order_id IS NOT NULL AND component IS NOT NULL` + `ON CONFLICT … DO NOTHING`. Only `credit_rider_tip` (AFTER status → `delivered`) calls `_infinity_run_write_earnings(order_id)`; client `INSERT`/`UPDATE`/`DELETE` grants on `delivery_earnings` are revoked (`SELECT` remains for partner dashboards). Clients never insert `'Delivery fee'` rows (`silent_catch_test`).

---

## 9. State machines & transactional invariants

### 9.1 Order lifecycle

Valid `orders.status` values: `pending`, `confirmed`, `preparing`, `ready_for_pickup`, `out_for_delivery`, `delivered`, `cancelled`. **`accepted` is not a valid status** (admin UI uses `confirmed`).

```mermaid
stateDiagram-v2
    [*] --> pending : place_order (per seller)
    pending --> confirmed : seller / admin confirm
    pending --> cancelled : cancel_order
    confirmed --> preparing : seller starts prep
    confirmed --> cancelled : cancel_order
    preparing --> ready_for_pickup : packed
    preparing --> cancelled : cancel_order (guarded)
    ready_for_pickup --> out_for_delivery : rider pickup / dispatch
    out_for_delivery --> delivered : complete_delivery_with_proof (or admin)
    delivered --> [*]
    cancelled --> [*]
```

- Customer UI stepper (`Order.stepIndexFor`): `cancelled → -1`; `pending`/`confirmed → 0` (Placed); `preparing`/`ready_for_pickup → 1` (Preparing); `out_for_delivery → 2` (On Way); `delivered → 3` (Delivered).
- `guard_order_status` enforces legal transitions and role authority; `'cancelled'` from client requires `USE_CANCEL_ORDER`, routing customer/seller/admin through `cancel_order`.
- `guard_delivery_completion` requires `app.delivery_proof_verified = 'true'` for the transaction **or** `public.is_admin()`.

### 9.2 Payment, placement & cancellation sequence

```mermaid
sequenceDiagram
    actor C as Customer (Flutter)
    participant EF1 as create-razorpay-order
    participant RZ as Razorpay
    participant EF2 as verify / claim / webhook
    participant DB as PostgreSQL (RLS + RPCs)

    C->>DB: Sync cart_items (customer_id, product_id, variant_id, qty)
    alt Online (UPI / card)
        C->>EF1: Create order (tip, wallet, coupon, address…)
        EF1->>DB: Quote server cart + platform_config fees
        EF1->>RZ: Create Razorpay order (paise)
        EF1-->>C: order_id + amount + key_id
        C->>RZ: Open checkout sheet
        RZ-->>C: payment_id / order_id / signature (or dismiss)
        C->>EF2: verify-razorpay-payment (or claim-razorpay-payment)
        RZ->>EF2: razorpay-webhook (payment.captured, HMAC)
        EF2->>DB: Record verified_payments
    end
    C->>DB: place_order(p_address, p_address_id, p_coupon_code, p_wallet_amount, p_payment_method, p_payment_id, p_delivery_note, p_tip)
    DB-->>C: Per-seller orders (check chargedDiffersFromPromise)
    Note over C,DB: Later cancellation (any allowed actor)
    C->>DB: cancel_order(p_order_id, p_reason)
    DB->>DB: Restore products.stock + product_variants.stock_qty; release coupon_usages
    DB->>DB: Credit wallet_used once; set gateway_refund_due / refund_pending for gateway part
    DB->>DB: Insert order_cancellations audit + notifications; repeat call -> already_cancelled
```

**Enforced today:** server-derived order rows; `protect_order_money`; `cancel_order` atomic stock/variant restore, coupon release, single wallet credit, gateway refund-due marking (`gateway_refund_due = total_amount` on gateway cancel, split-wallet test asserts wallet `30 → 60` and `gateway_refund_due = 200` / `refund_pending`), idempotency, audit row, and saved/restored `infinity.server_side`. `razorpay-webhook` independently records captured payments (live audit showed unconsumed `verified_payments` rows exist).

**Open (P1-7 — do not assume complete yet):**

- `place_order` must lock and consume `verified_payments` **once** for the **exact** amount (currently accepts `amount_paise >= due` post-capture; no `orders(payment_id)` unique index because multi-seller orders share a payment).
- `create-razorpay-order` needs `platform_config.effective_from`/scoping, fail-closed config reads, and pre-capture active/stock/variant/coupon validation.
- `verify-razorpay-payment` needs explicit `notes.user_id`, `amount_paid`, and `captured` status checks.
- `PaymentService` holds pending Razorpay `_orderId` only in memory — persist across process death/relaunch; surface `OrderProvider.lastError` on checkout; set `_placingOrder` **before** the first `await` in `cart_screen` to close the double-tap window; add Deno payment tests and relaunch/double-tap Dart tests.

### 9.3 Onboarding, KYC & account review

Mirror statuses on `sellers` / `delivery_partners` are uppercase (`PENDING` / `UNDER_REVIEW`, `APPROVED`, `REJECTED`, `SUSPENDED`); `approval_requests.status` ledger decisions are lowercase (`pending`, `approved`, `rejected`, `suspended`).

```mermaid
stateDiagram-v2
    [*] --> PENDING : role application / upgrade
    PENDING --> UNDER_REVIEW : docs uploaded / reopened
    UNDER_REVIEW --> APPROVED : admin_review_account (KYC gate)
    UNDER_REVIEW --> REJECTED : admin_review_account + reason
    APPROVED --> SUSPENDED : admin_review_account + reason
    REJECTED --> UNDER_REVIEW : reopen / resubmit
    SUSPENDED --> UNDER_REVIEW : reopen
```

- **Self-review & commission guard:** single `BEFORE INSERT OR UPDATE` triggers `aaa_guard_seller_review` / `aaa_guard_partner_review` run before legacy `'s'`/`'t'` triggers, blocking non-admin status/commission self-edits while allowing admin or definer mirror updates (`app.review_bypass` saved & restored).
- **One admin decision path:** `admin_review_account(p_subject_type 'seller'|'delivery', p_user_id, p_status 'APPROVED'|'REJECTED'|'SUSPENDED'|'UNDER_REVIEW', p_reason)` requires `is_admin()`, enforces reason on reject/suspend, checks `kyc_missing_docs` on approve (raises `KYC_NOT_VERIFIED:CODE1,CODE2`, `42501`), locks/inserts the pending `approval_requests` row, updates ledger + mirror + `stores.is_approved` in one transaction.
- **Role-correct KYC document sets** (`::text` comparison across distinct enums):

| Role | Required (`kyc_required_docs`) | Optional |
| --- | --- | --- |
| Seller (`seller_documents`) | `PAN`, `BANK_PROOF`, `ADDRESS_PROOF` | `GST_CERTIFICATE`, `FSSAI_LICENSE` |
| Rider (`delivery_partner_documents`) | `PAN`, `DRIVING_LICENCE`, `AADHAAR`, `BANK_PROOF` | `VEHICLE_RC`, `VEHICLE_INSURANCE` |

- `KycDocumentsScreen` renders the matching set (`isRider: table == 'delivery_partner_documents'`); admin approves see missing docs as titled labels in `adminApprovalsKycMissing(docs)`. Document files are viewed through **signed URLs** from private KYC buckets; Storage "own folder" policies compare folder text before uuid casts (v1.0.1 fix).
- **Rider online:** `set_rider_online(p_online)` (`914004` when unapproved) updates `profiles.is_online` + `delivery_partners.is_online` together and refuses unapproved riders going live.

### 9.4 Dispatch & proof of delivery

- `trg_dispatch_ready_order` / `dispatch_waiting_ready_orders` look for an **approved, online** rider within store radius whose `location_updated_at >= now() - interval '3 minutes'` and who has **< 3** active (`ready_for_pickup`, `out_for_delivery`) orders; dispatch happens only when an eligible rider exists. Manual claim uses `.update(...).select('id')` so a lost race is detected and announced (`deliveryOrdersClaimLost`).
- Moving to `out_for_delivery` issues a short customer verification code. Rider uploads a photo to the private `delivery-proofs` bucket and submits code + path via `complete_delivery_with_proof(p_order_id, p_code, p_photo_path)`.
- The RPC validates ownership/code/path, writes `delivery_proofs`, sets transaction-local `app.delivery_proof_verified`, and marks `orders` delivered atomically → `credit_rider_tip` writes the earnings breakdown in the same commit. A failed/cancelled proof attempt leaves the order undelivered and tells the rider.

### 9.5 Wallet, addresses & promotions

- **Wallet:** `wallet_transactions` enforces `CHECK (amount > 0)` (0 live violations at audit); `wallet_debit(p_user_id, p_amount, p_title)` locks balance (`914001` insufficient funds), closing the negative-`DEBIT` mint vector.
- **Addresses:** one default per user enforced transactionally (`trg_single_default_address`, `914003` where applicable); client no longer issues non-atomic "clear all defaults, then set" writes; `set_default_address(p_address_id)` checks ownership (`ADDRESS_NOT_YOURS`).
- **Seller promotions:** `sync_seller_promotion_price` verifies product ownership and handles `INSERT`, `UPDATE` (including `%`/cap changes without capturing its own discounted price), and `DELETE` (restores a valid prior `original_discount_price < price`, else clears `discount_price`), covered in `security_lifecycle.sql`.

---

## 10. Security & trust boundaries

### 10.1 Boundary model

```mermaid
flowchart TB
    subgraph U["Untrusted client boundary"]
        APP["Flutter app (public SUPABASE_ANON_KEY, GOOGLE_SERVER_CLIENT_ID)"]
    end
    subgraph SUPA["Supabase project rtceqrzicxrxaajfrerl (ap-south-1)"]
        GW["API / Edge gateway (per-function verify_jwt)"]
        RLS["PostgREST + RLS policies (auth.uid(), is_admin(), approved-partner helpers)"]
        GRD["BEFORE triggers & SECURITY DEFINER RPCs (search_path = public, pg_temp; GUC save/restore)"]
        DB[("PostgreSQL tables & ledgers")]
        STR["Storage: public product/avatar media vs private KYC & delivery-proofs (signed URLs)"]
    end
    subgraph PRIV["Privileged server-only secrets"]
        EF["Edge Functions (service-role / provider keys)"]
    end
    APP -->|"HTTPS + user JWT / anon"| GW
    GW --> RLS --> GRD --> DB
    APP -->|"scoped uploads / signed URLs"| STR
    APP -->|"HTTPS + JWT / shared secret / webhook HMAC"| EF
    EF -->|"service role (bypasses RLS — must authorize in code)"| DB
```

### 10.2 Authorization & privilege rules

- The **anon key is public by design**; RLS and DB guards protect data. Currently `SupabaseService` falls back to compiled-in production URL/anon defaults when `--dart-define` is omitted — **always** pass staging/dev defines for non-production work (making missing prod defines fail closed is an open hardening item).
- `SECURITY DEFINER` functions pin `SET search_path = public, pg_temp`, validate caller (`auth.uid()` / `public.is_admin()`), lock rows (`FOR UPDATE`) where balance/stock/earnings idempotency matters, and revoke execute from `public`/`anon`/`authenticated` on internal helpers (`_infinity_run_write_earnings`, `dispatch_ready_order`, etc.).
- Transaction GUCs used as trusted bypasses — `infinity.server_side`, `app.review_bypass`, `app.delivery_proof_verified` — are set with `is_local = true` inside definer functions and previous values are restored so a transaction cannot leak privileges to subsequent statements.
- Service-role keys, Razorpay secrets, Firebase service-account JSON, webhook secrets, and AI provider keys live **only** in Supabase Function secrets / Vault, never in Dart or Git.
- Stable SQLSTATE / error contracts surfaced to UI:

| Code / prefix | Raised by | Meaning |
| --- | --- | --- |
| `914001` | `wallet_debit` | Insufficient wallet balance under lock |
| `914002` | `request_payout` | Payout exceeds locked available balance |
| `914003` | Single-default address enforcement | Invalid default-address invariant |
| `914004` | `set_rider_online` | Unapproved/ineligible rider cannot go online |
| `USE_CANCEL_ORDER` | `guard_order_status` | Direct client status → `cancelled` update refused; call `cancel_order` |
| `KYC_NOT_VERIFIED:<DOCS>` | `admin_review_account` | Required role-specific KYC docs not verified |
| `ADDRESS_NOT_YOURS` | `set_default_address` | Address does not belong to caller |
| `NOT_AN_ADMIN` / `42501` | Admin RPCs | Caller lacks admin authority |

### 10.3 Known open security & privacy items (tracked honestly)

- **P1-7 payment gaps** listed in §9.2.
- **Live exposure:** live-only `diag-groq-models` runs with `verify_jwt = false` and reads `GROQ_API_KEY`; five live Edge Functions are untracked in Git. Remove/disable only with owner sign-off.
- **Auth & rate limits:** HIBP outage path (`auth_provider`) should fail closed for new passwords; `phone-login` limiter error path should fail closed; `DeepLinkService` should validate scheme as well as host and handle absent navigator context safely.
- **Rider & AI:** `location_tracking_service.dart` still writes `delivery_partners` location directly (move behind a scoped RPC/RLS check); `generate-product-description` should restrict callers to eligible sellers/admin with server-side quota enforcement.
- **Push & observability:** `PushService` token/tap handling should guard cross-account `order_id` taps; `send-push` needs payload schema guard, cached OAuth token, and bounded concurrency; `ErrorReporter` needs PII redaction and guest-safe reporting; `Analytics` / `ErrorReporter` still import `dart:io` (breaks web compile if reachable on web).
- **Repo & release hygiene:** empty tracked root `.env` (and root `.env*` not ignored — Flutter does not auto-load `.env`); release workflow lacks analyze/test/migration gates and permits debug-signed release fallback with warning; `google-services.json` lacks `.rider` and no iOS `GoogleService-Info.plist` is checked in; public OSRM/Nominatim endpoints need usage-policy-compliant throttling or self-hosted proxies before high traffic.

---

## 11. Backend catalog & live-vs-repo drift

### 11.1 Tracked Edge Functions (`supabase/functions/`, Deno)

`verify_jwt` below is the **repo `supabase/config.toml`** gateway setting. Functions with `verify_jwt = false` MUST authenticate/authorize inside the handler (user JWT, shared webhook secret, or Razorpay HMAC).

| Function | `verify_jwt` | Called by | Purpose | Required / optional secrets (beyond auto `SUPABASE_*`) |
| --- | --- | --- | --- | --- |
| `phone-login` | `false` (self-validates + SQL rate limit) | `AuthProvider.signInWithPhone` | Phone OTP login/signup; `login_rate_hit` (8 / phone, 40 / IP per 15 min) → `429 too_many_attempts` | `SUPABASE_SERVICE_ROLE_KEY` |
| `create-razorpay-order` | `false` (validates user JWT itself) | `PaymentService` | Server-priced Razorpay order in paise (`MAX_TIP = 500`, `platform_config` delivery keys) | `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET` |
| `verify-razorpay-payment` | `true` | `PaymentService` callback | Verify `razorpay_signature` HMAC and record payment | `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `SUPABASE_SERVICE_ROLE_KEY` |
| `claim-razorpay-payment` | `true` | `PaymentService` recovery | Fetch captured payment by order id after client error & claim for user | `RAZORPAY_KEY_ID`, `RAZORPAY_KEY_SECRET`, `SUPABASE_SERVICE_ROLE_KEY` |
| `razorpay-webhook` | `false` (checks `RAZORPAY_WEBHOOK_SECRET` HMAC) | Razorpay webhooks | Independently record captured payments | `RAZORPAY_WEBHOOK_SECRET`, `SUPABASE_SERVICE_ROLE_KEY` |
| `send-push` | `false` (checks `x-webhook-secret`) | DB webhook (`notifications_push.sql`) | Mint Google OAuth from service account & send FCM to `device_tokens` | `WEBHOOK_SHARED_SECRET` (matches Vault `push_webhook_secret`), `FIREBASE_SERVICE_ACCOUNT_JSON`, `SUPABASE_SERVICE_ROLE_KEY` |
| `generate-product-description` | `true` | `ProductDescriptionService` (seller Add Product) | One OpenAI/Groq-compatible call → 1–2 sentence summary + 3–4 bullets (<110 words), unknown-facts list; deterministic fallback without key | `AI_API_KEY` (or `OPENAI_API_KEY`, or `GROQ_API_KEY` → Groq defaults), `AI_MODEL` (`gpt-4o-mini`), `AI_BASE_URL`, `AI_TEMPERATURE` (`0.4`), `AI_REQUEST_TIMEOUT_MS` (`40000`), `AI_BUDGET_MS` (`50000`), `AI_MAX_TOKENS`, `AI_RATE_MAX` |
| `admin-delete-user` | `false` (self-authorizes admin) | Admin user management | Delete auth user + dependent records after admin check | `SUPABASE_SERVICE_ROLE_KEY` |

> **Config drift note:** `supabase/.env.example` omits the `RAZORPAY_*` secrets and still lists older AI tuning examples (`AI_MAX_PASSES`, higher budgets) superseded by the function header & `CHANGELOG` [Unreleased]. Do not pass blank secrets via CLI (`supabase secrets set` overwrites values).

### 11.2 Key client-facing SQL RPCs

| RPC | Caller | Contract |
| --- | --- | --- |
| `place_order(p_address, p_address_id, p_coupon_code, p_wallet_amount, p_payment_method, p_payment_id, p_delivery_note, p_tip)` | `OrderProvider.placeOrder` | Creates per-seller orders from server cart; live version additionally handles slots, GST snapshots, and `platform_config` fees (9 params live; see §11.3) |
| `cancel_order(p_order_id uuid, p_reason text default null)` | `OrderProvider.updateOrderStatus`, seller & admin order screens | Guarded atomic cancellation, restock (product + variant), wallet credit, refund-due state, audit & notifications; idempotent |
| `complete_delivery_with_proof(p_order_id uuid, p_code text, p_photo_path text)` | `DeliveryProofService` | Verifies rider/code/photo, records proof, marks delivered, triggers rider earnings |
| `admin_review_account(p_subject_type text, p_user_id uuid, p_status text, p_reason text default null)` | `AdminApprovalsScreen` | Atomic KYC-gated review decision across ledger, mirror, and store approval |
| `set_rider_online(p_online boolean)` | `AuthProvider.setOnlineStatus` (delivery role) | Approved-rider gate + updates both online mirrors |
| `set_default_address(p_address_id uuid)` | `AuthProvider.setDefaultAddress` | Ownership-checked single-default switch |
| `wallet_debit(p_user_id uuid, p_amount integer, p_title text)` | Server flows | Locked positive wallet debit (`914001`) |
| `request_payout(p_amount numeric, p_method text, p_note text)` / `payout_balance()` | Seller earnings / payouts | Locked payout request (`914002`) & balance quote |
| `use_coupon(p_coupon_code, p_user_id, p_subtotal)` / `apply_referral(p_new_user_id, p_referral_code)` | Checkout / referral | Locked single-use coupon & referral rewards |
| `claim_device_token(p_token, p_platform)` / `release_device_token(p_token)` | `PushService` | Per-account FCM token ownership |

### 11.3 Migration chain & live drift

- **Repo chain:** `66` forward migrations under `supabase/migrations/` (through `20261210120000_security_lifecycle_and_rider_earnings.sql`, merged in PR #30), replayed from empty PostgreSQL 15+/16 by `supabase/tools/check_migrations.sh` over `tools/supabase_stub.sql`, then verified by 3 rollback-only suites (`order_status_guard.sql`, `protect_order_money.sql`, `security_lifecycle.sql`).
- **Immutable history:** never edit an applied migration; fix forward with a new timestamped migration starting from the live definition. Standalone `supabase/*.sql` files are historical one-offs, not fresh-setup inputs.
- **Verified live-vs-repo drift (read-only audit, 2026-12-10):**
  - Live ledger had **66** migrations through `20261205073714` before `20261210120000` is deployed; live catalog has ~**84 tables**, ~**247 functions**, and **13 active Edge Functions** vs **8** tracked in Git.
  - Live `place_order` (9 parameters, slot reservations, GST snapshots, `platform_config` fees) and tables such as `platform_config`, `delivery_slots`, `settlement_*`, `refunds`, `cod_collections` were applied outside the repo chain; the chain's older 7-arg `place_order` (`20260920140153`) must **never** be pushed over live.
  - Consequence: a scratch DB built only from this repo chain exercises catalogue, cart, auth, review/KYC, wallet, cancel, promo, address, and order-status/proof guards, **not** full live checkout. Reconcile via reviewed `supabase db pull` / forward migrations that preserve live bodies.
  - Untracked live functions observed: `tmp-banner-upload`, `reconcile-payments`, `refund-payment`, `reconcile-settlement`, `diag-groq-models` (`verify_jwt = false`).

---

## 12. External integrations

| Provider | Used for | Where | Failure / config behavior |
| --- | --- | --- | --- |
| **Supabase** (`rtceqrzicxrxaajfrerl`, `ap-south-1`, PG 17 live) | Auth, PostgREST, RLS/RPCs, Realtime, Storage, Edge Functions | `SupabaseService`, providers, `supabase/` | Reads keep last good data & set `loadFailed`/`profileStale`; writes revert & announce |
| **Razorpay** | UPI/cards/netbanking orders, HMAC verify & webhooks | `razorpay_flutter`, `PaymentService`, 4 Razorpay functions | Dismiss/error leaves cart intact; `claim-razorpay-payment` + webhook recovery (durable relaunch recovery open) |
| **Firebase Core / Cloud Messaging** | Push notifications & device tokens | `PushService`, `send-push`, `google-services.json` | Push off until configured; Rider skips Google Services plugin until `.rider` client exists; permission asked post-login |
| **Google Sign-In** | OAuth sign-in & account chooser on sign-out | `GoogleAuthService`, `GoogleAuthButton` | Hidden unless `GOOGLE_SERVER_CLIENT_ID` dart-define set |
| **Google Fonts (offline bundle)** | Poppins & Playfair Display | `AppFonts`, `assets/fonts/` | Runtime fetching disabled; missing face falls back to system font in dev & fails `fonts_test` |
| **OpenStreetMap + OSRM + Nominatim** | Map tiles, road routing & per-stop ETA, geocoding | `flutter_map`, `RouteService`, `GeocodingService`, `DeliveryEtaProvider` | Nearest-stop heuristic locally; straight-line fallback when road route unavailable; public endpoints require polite throttling |
| **Device location** | Store radius ETA, dispatch freshness, active-delivery tracking | `geolocator`, `DeviceLocationService`, `LocationTrackingService` | Permission-gated; missing coordinates block navigation loudly rather than opening a blank map |
| **ML Kit & speech/TTS** | Subject cutout (background removal), image labels & OCR for visual search, voice search | `google_mlkit_*`, `speech_to_text`, `flutter_tts` | On-device; Android `minSdk 24` floor driven by subject segmentation |
| **OpenAI / Groq-compatible API** | Seller product description draft | `generate-product-description` | No key → deterministic composed fallback; seller must review/edit before use; long SEO prose intentionally removed |
| **Have I Been Pwned** (`crypto` k-anonymity range) | Compromised-password check | `PwnedPasswordService` | Fail-closed behavior on network error is an open item |
| **Share / PDF / dialer / UPI intents** | Invoice PDF share/download, external maps & calls, UPI app discovery | `pdf`, `share_plus`, `url_launcher`, `UpiAppsService` | Conditional IO/web invoice saver; `LaunchActions` wraps external intents |

---

## 13. Platform, build & release design

### 13.1 Target support matrix

| Target | Status | Key configuration & caveats |
| --- | --- | --- |
| **Android** | Primary (full + Rider) | `namespace` / `applicationId com.infinitystore.app`, `.rider` suffix for Rider; `minSdk 24`, `compileSdk 36`, `targetSdk` from Flutter, NDK `28.2.13676358`; Java/Kotlin target **11** with `coreLibraryDesugaringEnabled` (for `flutter_local_notifications` `java.time`), built on **JDK 17** in CI for Gradle 8.12.1; release enables R8 `minifyEnabled` + `shrinkResources` + ProGuard rules; **every** Android command requires `--flavor customer` or `--flavor rider` |
| **iOS** | Builds unsigned | Bundle `com.infinitystore.app`; CI/release use `flutter build ios --release --no-codesign`; no `GoogleService-Info.plist` checked in; TestFlight/App Store needs Apple signing & Firebase iOS setup |
| **Web** | Secondary / partial | No flavors; invoice sharing is web-safe via conditional import, but `analytics.dart` / `error_reporter.dart` still use `dart:io` and `web/manifest.json` retains template `#0175C2` colors / `"A new Flutter project."` description; Razorpay/ML Kit flows are mobile-oriented |
| **Windows** | Portable x64 zip in release | Unsigned; `pubspec.yaml` description still template text; mobile plugins are limited |
| macOS / Linux | Not enabled | No runner folders checked in |

### 13.2 Android signing & Firebase gating

- Local release signing reads untracked `android/key.properties` (see `android/key.properties.example`) pointing at the release keystore. If missing, Gradle prints a loud `WARNING` and signs with the **debug** key so local/CI builds still work — **debug-signed builds cannot go to Play**.
- In GitHub Actions, `ANDROID_KEYSTORE_BASE64`, `ANDROID_STORE_PASSWORD`, `ANDROID_KEY_PASSWORD`, `ANDROID_KEY_ALIAS` materialize `infinity-release.jks` + `key.properties` at build time; otherwise logs state the build is debug-signed.
- `google-services.json` is parsed with `JsonSlurper`: applied when building customer, or for Rider only if `.rider` is present. Detection checks task names containing `"rider"` — invoke Rider builds with explicit flavor tasks (as `flutter build --flavor rider` does).

### 13.3 CI pipeline (`.github/workflows/flutter-ci.yml`)

Minutes are metered on the private repo: PRs run once, pushes run on `main`/`master`, and `concurrency` cancels superseded runs.

```mermaid
flowchart TD
    T["PR or push to main"] --> B["Build and Test (ubuntu, Flutter 3.47.0, JDK 17)"]
    T --> D["Migrations replay (Postgres 16 service)"]
    T --> Q["Code Quality (format delta + analyze + TODO/FIXME)"]
    Q -->|"format failed"| FR["Format report: publish exact -U0 dart format diff check-run"]
    B -->|"analyze/test failure"| AN["Annotations + Failing tests digest + ci-output artifact"]
    B -->|"workflow_dispatch release_build"| REL["Build Release: customer APK/AAB + Rider split-ABI APKs + iOS unsigned"]
    T -->|"opt-in ios_build / [ios]"| IOS["Build iOS (macOS, opt-in: 10x minutes)"]
    B -->|"push to main only"| APK["Upload app-debug-apk (1-day retention; quota hygiene)"]
```

- **Build and Test:** frees hosted-runner disk (removes unused toolchains before Gradle), `flutter pub get` → `flutter analyze --no-fatal-infos` → `flutter test` (machine reporter → annotations + full failing-test digest check-run + `login_layout_test` timer dump + `ci-output` artifact) → `flutter build apk --debug --flavor customer` and `--flavor rider -t lib/main_rider.dart --target-platform android-arm64` → APK size table in step summary. Only `push` to `main`/`master` uploads `app-debug-apk` with 1-day retention (agent-branch uploads previously exhausted the 500 MB artifact quota).
- **Migrations replay:** runs `supabase/tools/check_migrations.sh` against a scratch `postgres:16` service.
- **Code Quality:** changed-file format rule — files already formatted at base (and all newly added Dart files) must pass `dart format --set-exit-if-changed`, avoiding a repo-wide legacy reformat; then `flutter analyze --no-fatal-infos` and the `lib/` TODO/FIXME ban. On format failure, `Format report` runs `dart format` and publishes the exact `-U0` patch as `Formatting diff i/n` check-runs (attached to the PR merge SHA on `pull_request` runs).
- **Known CI/tooling drift (open):** `actions/checkout@v4` / `setup-java@v4` emit Node-20 → Node-24 deprecation warnings (`setup-java@v5` recommended); `build.gradle` comments say Java 17 while `compileOptions` target 11; CI `Upload APK artifact` expects `app-debug.apk` whereas flavored outputs are flavor-named; `.gitlab-ci.yml` is a secondary/older pipeline (floating `stable`, Java 21, stale `DUGGUSTORE-master` references, debug fallback) kept aligned at least on `GOOGLE_SERVER_CLIENT_ID` (`google_auth_test`).

### 13.4 Release design (`.github/workflows/release.yml`)

- Triggered by tag `v*` or manual dispatch with `version` (creates tag); stamps `--build-number=${{ github.run_number }}` and passes `GOOGLE_SERVER_CLIENT_ID` (repo variable or built-in default).
- Publishes `infinity-<version>-<platform>.*`: customer Android APK + AAB, `infinity-rider-<version>-android-<abi>.apk` + Rider AAB, unsigned iOS IPA, portable Windows x64 zip, and web bundle.
- **Open release gap:** `v1.0.1` (`e6aa4b1`, run `47272720845`) built green but `Publish GitHub Release` failed, leaving `assets: []` despite notes listing five artifacts. Before the next tag: gate releases on analyze/tests/migration replay, fail the workflow if keystore secrets are absent for Play-bound artifacts, verify uploaded asset count before publishing notes, and reconcile `pubspec.yaml` version (`1.0.1+2`) / `CHANGELOG.md`.
- Windows helper: `scripts/build_android_release.ps1` supports local Windows release builds.

---

## 14. Testing & quality strategy

### 14.1 Test layers (42 Dart test files + 3 SQL suites)

| Layer | Examples | What it protects |
| --- | --- | --- |
| Pure model & math unit tests | `models_test`, `product_variant_test`, `checkout_math_test`, `delivery_pricing_test`, `indian_ids_test`, `search_match_test`, `description_sections_test`, `product_description_ai_test` | Parsing real DB shapes (nullable MRP, active variants), money clamps, ₹0.50 mismatch rule, Indian IDs |
| Frozen orders & session unit tests | `order_detail_test`, `session_store_test`, `cart_provider_test`, `variant_choice_test` | Deleted-product snapshot lines, no repricing after discount/rename, GST sums, keystore-failure legacy retention, composite cart keys & variant stock caps |
| Widget / layout / theme tests | `login_layout_test`, `nav_tokens_test`, `tokens_test`, `product_card_test`, `product_card_rating_test`, `category_picker_test`, `checkout_address_test`, `widget_test` | 720×1560 phone layout without overlap, ≥4.5:1 orange-button contrast, 48 dp floor, light/dark token `lerp`, pending-timer cleanup (`stopAutoRefresh`) |
| Source-pin / contract tests | `security_pins_test`, `silent_catch_test`, `one_line_rule_test`, `l10n_test`, `fonts_test`, `theme_mode_test`, `app_edition_test`, `order_status_watch_test`, `customer_states_test`, `role_screens_test`, `delivery_in_app_navigate_test`, `payouts_test`, `festival_*` | Cross-file contracts that unit mocks cannot see: RLS/keystore choices, no client rider-earnings writes (reads allowed), rollback on failed status write, ARB coverage, bundled font faces, Rider exclusion of store code |
| SQL behavioral replay suites | `order_status_guard.sql`, `protect_order_money.sql`, `security_lifecycle.sql` | Legal/illegal transitions, money/tip tamper loop, wallet mint block & `914001`, review INSERT/UPDATE self-approval & commission guards, KYC gate + `admin_review_account`, unapproved-rider online/claim refusal (post-state under RLS), split wallet+UPI & COD cancel idempotency, proof/admin delivery + net-goods commission & 4 earnings components, promo INSERT/UPDATE/DELETE restore, single default address |

**Working with source pins:** pins are intentional refactor alarms, not snapshots to delete. When behavior legitimately changes (e.g., allowing `delivery_earnings` **reads** while forbidding client **writes**), narrow the pin to the real invariant in the same commit.

### 14.2 Commands

```bash
flutter pub get
flutter analyze --no-fatal-infos
flutter test

# Format only files your branch adds or that were already formatted at base:
dart format --output=none --set-exit-if-changed <files>

# Destructive to public/auth/storage/vault/net — scratch Postgres 15+ ONLY:
DATABASE_URL=postgres://postgres:postgres@localhost:5432/postgres \
  supabase/tools/check_migrations.sh
```

**Planned test additions:** Deno tests for Razorpay create/verify/claim/webhook & single-spend `place_order`; mocked Dart tests for paid-unplaced relaunch recovery and pre-await double-tap prevention.

---

## 15. Performance, resilience & observability

- **Bounded catalogue reads:** paged `.range` up to `maxProducts` with embedded active variants and store-name lookup; avoids N+1 variant queries and full-table variant scans.
- **Change-only Realtime:** `.channel(...).onPostgresChanges(...)` without initial table dump on `products` / `product_variants`, coalesced by a **350 ms** debounce into silent reloads; single-order status streams avoid re-joining `order_items`; channels/timers cancel in `dispose()`.
- **Frame & memory discipline:** bundled first-frame fonts (no network FOIT), cached network images with lightweight initials fallback, lazy keep-alive customer tabs, list bottom clearance over floating navs.
- **Write honesty under weak networks:** optimistic status/online updates roll back on error; cart keeps local intent and exposes `syncFailed` + `retrySync`; profile reads back off (2 s / 6 s / 15 s) and surface `RoleInlineError` with manual refresh.
- **Lifecycle recovery:** `AppLifecycleRecovery` (wrapped by `appChrome`) handles resume/token-refresh after OS suspension; keystore session queue prevents refresh-after-signout races.
- **Observability:** `Analytics` records allow-listed first-party events (`app_events`) for signed-in users (seller funnel: views, cart adds, orders, conversion over 30 days); `ErrorReporter` captures errors (`app_errors`); Edge AI function has per-account rate limit (`AI_RATE_MAX`), request/budget timeouts, and key/provider error codes (`AI_BAD_KEY`, `AI_PROVIDER_LIMIT`).
- **Rule-based helpers (not ML claims):** on-device personalized ranking from recent purchase/wishlist categories; seller Copilot (sold-out/low-stock/low-rating rules); 7-day restock estimate from 8-week weekday averages; support quick-help & triage (30 min / 4 h / 24 h targets) and risk alerts (repeat issue/COD-cancel review prompts, not automated fraud verdicts); 30-day admin reliability view (delivery/cancel rates, median delivery time, >2 h open orders, open issues).

---

## 16. Decision log (ADRs) & open roadmap

### 16.1 Key decisions

| # | Decision | Rationale | Enforced by |
| --- | --- | --- | --- |
| ADR-01 | Two editions selected by `AppEdition` role→builder map, not string defines | Rider never links store/seller/admin homes through `RootRouter`; wrong-role sign-in gets a clear screen | `app_edition.dart`, `app_edition_test.dart` |
| ADR-02 | Ship light-only while `AppTokens.dark` matures | Half-dark/half-pale screens are worse than one coherent light look; migrate screen-by-screen to `context.tokens` | `theme_mode_test.dart`, `tokens_test.dart` |
| ADR-03 | One 10 pt radius & dark ink on `#FF7A1A` | Unified surfaces; dark-on-orange passes ≥4.5:1 where white would not | `AppRadius`, `app_theme.dart`, `tokens_test.dart` |
| ADR-04 | Bundle fonts & disable runtime fetching | No first-frame system-font snap; offline phones get real Poppins; licenses shipped | `AppFonts`, `fonts_test.dart` |
| ADR-05 | Money, review, cancel, default-address, rider-online & earnings decisions in guarded SQL | Client tables/RLS alone allowed wallet minting, commission tampering, non-atomic cancels, double-paid/missed rider fees, and unapproved riders going live | `20261210120000`, `security_lifecycle.sql`, `protect_order_money.sql` |
| ADR-06 | Historical orders/invoices read frozen `order_items` snapshots; reorder re-quotes today | Paid receipts are immutable legal records; reordering is a fresh purchase | `Order`, `CartItem`, `InvoiceService`, `order_detail_test.dart` |
| ADR-07 | Composite cart identity `(product, variant)` everywhere | Merging by product alone mixed sizes; null-variant deletes wiped all sizes; variant switch orphaned server rows | `CartProvider`, `cart_items` `NULLS NOT DISTINCT` key, `cart_provider_test.dart` |
| ADR-08 | Keystore session with failure-safe legacy migration & serialized queue | Deleting prefs before keystore write signed users out; unqueued refresh could resurrect a signed-out session | `SessionStore`, `AuthProvider`, `session_store_test.dart` |
| ADR-09 | AI product copy = short single-pass draft + mandatory human review | Long unverifiable SEO prose hurt trust and `pg_trgm` search; seller vouches for final facts | `generate-product-description`, `AiDraftReviewSheet`, `product_description_ai_test.dart` |
| ADR-10 | Changed-file format gate + published formatter diff | Enforces consistency on touched/new code without burying PRs in whole-repo reformat churn | `flutter-ci.yml` (`Code Quality`, `Format report`) |
| ADR-11 | Conditional `dart:io` invoice file saver | `kIsWeb` alone cannot hide a top-level `dart:io` import from web compilation | `invoice_service.dart`, `invoice_file_saver*.dart` |

### 16.2 Prioritized open roadmap

| Priority | Workstream | Scope |
| --- | --- | --- |
| **P1 (next)** | Payments & checkout recovery | Exact-amount single-spend `verified_payments` lock/consume in `place_order`; pre-capture stock/variant/coupon & versioned `platform_config` checks in `create-razorpay-order`; `notes.user_id`/`amount_paid`/`captured` checks in verify; durable pending Razorpay order id + auto-claim on relaunch; surface `OrderProvider.lastError`; pre-await `_placingOrder` guard; Deno + Dart tests |
| **P1** | Live↔repo reconciliation & exposure | Pull live `place_order` / GST / slots / settlement / refund / `platform_config` definitions into reviewed migrations; reconcile grants & `security_remediation.sql` live-only overload; owner decision on untracked live functions incl. `diag-groq-models` (`verify_jwt=false`); add `RAZORPAY_*` & current AI keys to `supabase/.env.example` |
| **P1** | Release trust | Gate `release.yml` on analyze/tests/migration replay; fail closed on missing release keystore for store artifacts; verify asset upload (avoid empty `v1.0.1`-style releases); update action majors (`checkout`, `setup-java`), flavored APK artifact path, `.gitlab-ci.yml`; update `pubspec.yaml` & `web/manifest.json` template metadata |
| **P2** | Rider, auth, push & AI hardening | Scoped RPC for rider location writes; add `.rider` Firebase client + iOS plist; fail-closed HIBP & login limiter; deep-link scheme/context checks; push cross-account tap guard & `send-push` token caching/concurrency/schema validation; seller/admin authorization & quota on AI description |
| **P2** | Web, privacy & UX polish | Remove `dart:io` from `analytics.dart` / `error_reporter.dart` for web; PII redaction & guest-safe error reporting; analytics start after session restore; OSRM/Nominatim throttling/proxy; semantics/reduced-motion/large-text pass; continue `AppConstants` → `context.tokens` migration toward opt-in dark mode; split store-only plugins out of Rider |
| **P2** | Data retention & docs | Prefer product deactivation or change `order_items.product_id` FK to `ON DELETE SET NULL` (after live impact review) so hard product deletes cannot cascade away invoice lines; refresh legacy DugguStore/pre-flavor references in `API.md`, `DATABASE.md`, `CONTRIBUTING.md`, `DEPLOYMENT.md`, `SECURITY.md`; remove stray `package-lock.json` / `product_card_parts.html` / empty tracked root `.env` and ignore root `.env*` |

---

## 17. Design checklists for new work

### New screen or flow
- [ ] Correct shell or pushed task route; customer tab state uses `MainShell.goTo` where appropriate; Rider compatibility checked (optional customer providers only).
- [ ] Colors from `context.tokens` (`AdminScope` inside admin); spacing/radii/type/motion from `AppSpacing` / `AppRadius` / `AppType` / `AppControl` / `AppDurations`.
- [ ] Primary CTA is singular, ≥48 dp, dark-on-orange, wrapped in `Pressable` where appropriate; single-line chrome text with ellipsis.
- [ ] Four read states handled (`RoleBody` / `RoleInlineError` / `RoleEmpty`); failed writes revert and call `roleSay`; async gaps are mounted-safe; futures `await`ed or `unawaited`.
- [ ] All copy in `app_en.arb` (+ `@key` description/placeholders) with regenerated localizations; currency via `formatRupees`.
- [ ] Widget/unit test added (and any affected source pins updated intentionally); `dart format` run on touched formatted/new files; no `TODO`/`FIXME`.

### New money, stock, review, or lifecycle operation
- [ ] Authoritative check in PostgreSQL (`SECURITY DEFINER` + `SET search_path = public, pg_temp` + row locks where concurrent), never client-computed writes to protected columns.
- [ ] RLS & `GRANT`/`REVOKE` reviewed for `public`, `anon`, `authenticated`, `service_role`; GUC bypasses (`infinity.server_side`, `app.review_bypass`, `app.delivery_proof_verified`) set locally and restored.
- [ ] Forward-only migration that starts from the **live** function definition when one exists; never edits applied migrations or overwrites live-only `place_order`.
- [ ] Idempotency & concurrency test added to `supabase/tests/*.sql` (including RLS post-state assertions where `UPDATE 0` is silent); `check_migrations.sh` green on scratch Postgres.
- [ ] Client handles SQLSTATE/message allowlist with localized copy and leaves frozen history untouched.

### New Edge Function or secret
- [ ] Checked into `supabase/functions/<name>/index.ts` with explicit `verify_jwt` entry in `supabase/config.toml`; if `false`, handler authenticates caller/webhook itself and fails closed.
- [ ] No secret in Dart or Git; documented in `supabase/.env.example` (commented out when optional so blank deploys never overwrite live secrets) and in §11.1.
- [ ] Input schema validation, timeouts, bounded retries/concurrency, and provider error mapping tested before deploy.
