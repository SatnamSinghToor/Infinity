# Makar Sankranti home screen — Flutter implementation

The kite-flying and harvest festival storefront that ships **inside the app**, written entirely with
Flutter widgets and Dart. No HTML, no WebView, no new runtime dependency.

## Where it appears

| Entry point | What happens |
| --- | --- |
| **Home → "Makar Sankranti" chip** | `HomeScreen` swaps its scrolling body for the full-bleed storefront. The chip strip stays pinned, so "All" and the other storefronts are one tap away. |
| `Navigator.pushNamed(context, kMakarSankrantiRoute)` (`/makarsankranti`) | Opens the same storefront as a standalone route with its own bottom bar and a back arrow. Registered in `lib/main.dart`. |
| `kMakarSankrantiAsHome = true` in `makarsankranti_config.dart` | `MainShell` makes it the Home tab itself and hides its own bottom bar there. Off by default so the existing Home is untouched. |

## Files

| File | Responsibility |
| --- | --- |
| `makarsankranti_config.dart` | The single integration switch, asset root and route name. |
| `makarsankranti_theme.dart` | Sampled palette, bundled type styles, three breakpoints, spacing, radii and motion. |
| `makarsankranti_data.dart` | Immutable content models (products, arches, tiles, diamonds, calendar, brands) and the whole catalogue. A CMS swap replaces only this file. |
| `makarsankranti_store.dart` | A `ChangeNotifier` for cart, wishlist, search, address, tabs and voice, exposed through `MakarSankrantiScope` (`InheritedNotifier`). |
| `makarsankranti_painters.dart` | `CustomPainter`s for decorative elements and reusable glyphs. |
| `makarsankranti_icons.dart` | Hand-drawn line glyphs for tabs and bottom nav, plus the reusable circle button. |
| `makarsankranti_reveal.dart` | Scroll-triggered enter animation, hover lift and press feedback. Respects the OS reduced-motion flag. |
| `makarsankranti_product_card.dart` | Product tile (all states: measurement, wishlist, price-drop ribbon, rating, variants, low stock, ADD → stepper, "Similar"), section heading and the carousel. |
| `makarsankranti_sections.dart` | The scrolling page composition: hero, rails, arches, chips, diamonds, calendar, brands, square tiles. |
| `makarsankranti_decor_cards.dart` | Reusable decorative card widgets (banner, feature cards). |
| `makarsankranti_utils.dart` | Price formatting, voice/calendar enums. |
| `makarsankranti_home.dart` | The page scaffold: sticky header, search overlay, cart panel, bottom nav, product bottom sheet. |
| `README.md` | This file. |

## Assets

All images live under `assets/makarsankranti/` and are referenced by filename only
(by bare key such as `sweets-1`, `gift-1`, …). The `asset` getter on every model
prepends `makarsankranti_config.dart`'s asset root plus `.jpg`, so moving the folder is a
one-line change there plus the `pubspec.yaml` entry.

Images are loaded through [MakarSankrantiAssetImage] which provides:
- Consistent decode sizing (`cacheWidth`)
- Graceful fallback (cream placeholder + icon) if an asset is missing
- Medium filter quality for crisp downscaling

## Theming

The palette in `makarsankranti_theme.dart` uses saffron orange.
Every widget reads from `MakarSankrantiColors`, `MakarSankrantiText`,
`MakarSankrantiLayout`, `MakarSankrantiRadius` and `MakarSankrantiMotion`.
Changing a colour or a breakpoint ripples through the entire page
automatically.

## Adding a new festival

1. Copy this entire folder and rename `makarsankranti` → `<festival>`.
2. Update `makarsankranti_config.dart` (`k<Festival>AssetRoot`, `k<Festival>Route`).
3. Replace the palette in `makarsankranti_theme.dart` with the festival's colours.
4. Replace the catalogue in `makarsankranti_data.dart` with the festival's products.
5. Add `assets/<festival>/` to `pubspec.yaml` and drop images there.
6. Register `k<Festival>Route` in `lib/main.dart`.
7. Add a chip in `lib/providers/product_provider.dart` and a `case` in
   `HomeScreen._festivalHome` (`lib/screens/home_screen.dart`).
