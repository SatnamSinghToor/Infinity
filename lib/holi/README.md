# Holi home screen — Flutter implementation

The festive storefront that ships **inside the app**, written entirely with
Flutter widgets and Dart. No HTML, no WebView, no new runtime dependency.

## Where it appears

| Entry point | What happens |
| --- | --- |
| **Home → "Holi" chip** | `HomeScreen` swaps its scrolling body for the full-bleed storefront. The chip strip stays pinned, so "All" and the other storefronts are one tap away. |
| `Navigator.pushNamed(context, kHoliRoute)` (`/holi`) | Opens the same storefront as a standalone route with its own bottom bar and a back arrow. Registered in `lib/main.dart`. |
| `kHoliAsHome = true` in `holi_config.dart` | `MainShell` makes it the Home tab itself and hides its own bottom bar there. Off by default so the existing Home is untouched. |

## Files

| File | Responsibility |
| --- | --- |
| `holi_config.dart` | The single integration switch, asset root and route name. |
| `holi_theme.dart` | Sampled palette, bundled type styles, three breakpoints, spacing, radii and motion. |
| `holi_data.dart` | Immutable content models (products, arches, tiles, diamonds, calendar, brands) and the whole catalogue. A CMS swap replaces only this file. |
| `holi_store.dart` | A `ChangeNotifier` for cart, wishlist, search, address, tabs and voice, exposed through `HoliScope` (`InheritedNotifier`). |
| `holi_painters.dart` | `CustomPainter`s for decorative elements and reusable glyphs. |
| `holi_icons.dart` | Hand-drawn line glyphs for tabs and bottom nav, plus the reusable circle button. |
| `holi_reveal.dart` | Scroll-triggered enter animation, hover lift and press feedback. Respects the OS reduced-motion flag. |
| `holi_product_card.dart` | Product tile (all states: measurement, wishlist, price-drop ribbon, rating, variants, low stock, ADD → stepper, "Similar"), section heading and the carousel. |
| `Holi_sections.dart` | The scrolling page composition: hero, rails, arches, chips, diamonds, calendar, brands, square tiles. |
| `holi_decor_cards.dart` | Reusable decorative card widgets (banner, feature cards). |
| `holi_utils.dart` | Price formatting, voice/calendar enums. |
| `holi_home.dart` | The page scaffold: sticky header, search overlay, cart panel, bottom nav, product bottom sheet. |
| `README.md` | This file. |

## Assets

All images live under `assets/holi/` and are referenced by filename only
(`colors-1.jpg`, `pichkari-1.jpg`, …). The `asset` getter on every model
prepends the root, so moving the folder is a one-line change in
`holi_config.dart` plus the `pubspec.yaml` entry.

Images are loaded through [HoliAssetImage] which provides:
- Consistent decode sizing (`cacheWidth`)
- Graceful fallback (cream placeholder + icon) if an asset is missing
- Medium filter quality for crisp downscaling

## Theming

The palette in `holi_theme.dart` is sampled from the design reference.
Every widget reads from `HoliColors`, `HoliText`,
`HoliLayout`, `HoliRadius` and `HoliMotion`.
Changing a colour or a breakpoint ripples through the entire page
automatically.

## Adding a new festival

1. Copy this entire folder and rename `holi` → `<festival>`.
2. Update `holi_config.dart` (`k<Festival>AssetRoot`, `k<Festival>Route`).
3. Replace the palette in `holi_theme.dart` with the festival's colours.
4. Replace the catalogue in `holi_data.dart` with the festival's products.
5. Add `assets/<festival>/` to `pubspec.yaml` and drop images there.
6. Register `k<Festival>Route` in `lib/main.dart`.
7. (Optional) Add a chip in `lib/providers/product_provider.dart` if it
   should appear on Home year-round.
