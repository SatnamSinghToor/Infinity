import 'package:flutter/material.dart';

import 'janmashtami_data.dart';
import 'janmashtami_painters.dart';
import 'janmashtami_product_card.dart';
import 'janmashtami_reveal.dart';
import 'janmashtami_store.dart';
import 'janmashtami_theme.dart';

/// The scrolling body of the Janmashtami storefront. [JanmashtamiHomePage] owns
/// the scaffold, header overlay, nav and cart; this widget is just the list.
class JanmashtamiStorefrontBody extends StatelessWidget {
  const JanmashtamiStorefrontBody({
    super.key,
    required this.scrollController,
    required this.onSearchTap,
    required this.onCartTap,
    required this.onCategoryTap,
    required this.onTabTap,
    required this.onProductTap,
  });

  final ScrollController scrollController;
  final VoidCallback onSearchTap;
  final VoidCallback onCartTap;
  final ValueChanged<String> onCategoryTap;
  final ValueChanged<int> onTabTap;
  final ValueChanged<JanmashtamiProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    final layout = JanmashtamiLayout(MediaQuery.sizeOf(context).width);

    return ListView(
      controller: scrollController,
      padding: EdgeInsets.zero,
      children: [
        // Dark hero with gradient background
        _HeroSection(layout: layout, onSearchTap: onSearchTap, onCartTap: onCartTap, onTabTap: onTabTap, onProductTap: onProductTap),

        // Festive vibes rail
        _ProductRail(
          title: 'FESTIVE VIBES',
          products: JanmashtamiCatalog.festiveVibes,
          layout: layout,
          onProductTap: onProductTap,
        ),

        // Entrance rail
        _ProductRail(
          title: 'ENTRANCE ESSENTIALS',
          products: JanmashtamiCatalog.entrance,
          layout: layout,
          onProductTap: onProductTap,
        ),

        // Gifts rail
        _ProductRail(
          title: 'FESTIVE GIFTING',
          products: JanmashtamiCatalog.gifts,
          layout: layout,
          onProductTap: onProductTap,
        ),

        
        // PRASAD rail
        _ProductRail(
          title: 'PRASAD',
          products: JanmashtamiCatalog.prasad,
          layout: layout,
          onProductTap: onProductTap,
        ),
        // DAHIHANDI rail
        _ProductRail(
          title: 'DAHIHANDI',
          products: JanmashtamiCatalog.dahihandi,
          layout: layout,
          onProductTap: onProductTap,
        ),

        // Festive shopping arches
        _ArchSection(
          title: 'SHOP BY CATEGORY',
          items: JanmashtamiCatalog.festiveShopping,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Vibrant decor arches
        _ArchSection(
          title: 'DECOR & MORE',
          items: JanmashtamiCatalog.vibrantDecor,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Janmashtami gifting arches
        _ArchSection(
          title: 'GIFTING',
          items: JanmashtamiCatalog.janmashtamiGifting,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Gift chips
        JanmashtamiGiftChipRow(
          items: JanmashtamiCatalog.giftChips,
          onTap: onCategoryTap,
        ),

        // Diamonds row
        _DiamondsRow(
          items: JanmashtamiCatalog.colorsAndDiamonds,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Calendar
        _CalendarSection(
          items: JanmashtamiCatalog.calendar,
          layout: layout,
        ),

        // Brands
        _BrandsRow(
          brands: JanmashtamiCatalog.brands,
          layout: layout,
        ),

        // Festive home tiles
        _SquareTileGrid(
          title: 'JANMASHTAMI AT HOME',
          tiles: JanmashtamiCatalog.festiveHome,
          layout: layout,
          onTap: onCategoryTap,
        ),

        const SizedBox(height: 100), // Space for cart bar + bottom nav
      ],
    );
  }
}

/// Dark hero section with gradient, title, and tab strip.
class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.layout,
    required this.onSearchTap,
    required this.onCartTap,
    required this.onTabTap,
    required this.onProductTap,
  });

  final JanmashtamiLayout layout;
  final VoidCallback onSearchTap;
  final VoidCallback onCartTap;
  final ValueChanged<int> onTabTap;
  final ValueChanged<JanmashtamiProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: layout.heroHeight,
      decoration: BoxDecoration(gradient: JanmashtamiColors.heroGradient),
      child: Stack(
        children: [
          // Hero content
          Center(
            child: Column(
              children: [
                const SizedBox(height: 60),
                // Title
                JanmashtamiReveal(
                  child: Text(
                    'JANMASHTAMI',
                    style: JanmashtamiText.displayStyle(layout.heroWord),
                  ),
                ),
                const SizedBox(height: 12),
                // Subtitle
                JanmashtamiReveal(
                  offset: 0.2,
                  child: Text(
                    'CELEBRATE THE FESTIVAL',
                    style: JanmashtamiText.eyebrow.copyWith(color: JanmashtamiColors.primaryLight),
                  ),
                ),
                const SizedBox(height: 24),
                // Tab strip
                JanmashtamiReveal(
                  offset: 0.25,
                  child: _TabStrip(layout: layout, onTabTap: onTabTap),
                ),
                const SizedBox(height: 16),
                // Hero tiles carousel
                Expanded(
                  child: JanmashtamiReveal(
                    offset: 0.3,
                    child: _HeroTilesCarousel(layout: layout, onTap: onProductTap),
                  ),
                ),
              ],
            ),
          ),

          // Top actions (search, cart)
          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                JanmashtamiCircleButton(
                  onTap: () => Navigator.maybePop(context),
                  icon: Icons.arrow_back_ios_new_rounded,
                  background: Colors.white.withOpacity(0.2),
                  color: Colors.white,
                ),
                JanmashtamiCircleButton(
                  onTap: onSearchTap,
                  icon: Icons.search_rounded,
                  background: Colors.white.withOpacity(0.2),
                  color: Colors.white,
                ),
                JanmashtamiCircleButton(
                  onTap: onCartTap,
                  icon: Icons.local_mall_outlined,
                  background: Colors.white.withOpacity(0.2),
                  color: Colors.white,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tab strip in the hero.
class _TabStrip extends StatelessWidget {
  const _TabStrip({required this.layout, required this.onTabTap});

  final JanmashtamiLayout layout;
  final ValueChanged<int> onTabTap;

  @override
  Widget build(BuildContext context) {
    final store = JanmashtamiScope.of(context);
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: layout.pad),
        itemCount: JanmashtamiCatalog.tabs.length,
        itemBuilder: (context, index) {
          final tab = JanmashtamiCatalog.tabs[index];
          final selected = store.tabIndex == index;
          return GestureDetector(
            onTap: () {
              store.tabIndex = index;
              onTabTap(index);
            },
            child: AnimatedContainer(
              duration: JanmashtamiMotion.quick,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                tab.label,
                style: JanmashtamiText.body(
                  13,
                  color: selected ? JanmashtamiColors.primary : Colors.white,
                  weight: selected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Hero tiles carousel.
class _HeroTilesCarousel extends StatelessWidget {
  const _HeroTilesCarousel({required this.layout, required this.onTap});

  final JanmashtamiLayout layout;
  final ValueChanged<JanmashtamiProduct> onTap;

  @override
  Widget build(BuildContext context) {
    final tiles = JanmashtamiCatalog.heroTiles;
    return ListView.builder(
      scrollDirection: Axis.horizontal,
      padding: EdgeInsets.symmetric(horizontal: layout.pad),
      itemCount: tiles.length,
      itemBuilder: (context, index) {
        final tile = tiles[index];
        final width = MediaQuery.sizeOf(context).width * 0.6;
        return Container(
          width: width,
          margin: const EdgeInsets.only(right: 16),
          child: Column(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: JanmashtamiAssetImage(
                    asset: tile.asset,
                    cacheWidth: 400,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tile.label,
                style: JanmashtamiText.body(13, color: Colors.white, weight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Product rail with horizontal scroll.
class _ProductRail extends StatelessWidget {
  const _ProductRail({
    required this.title,
    required this.products,
    required this.layout,
    required this.onProductTap,
  });

  final String title;
  final List<JanmashtamiProduct> products;
  final JanmashtamiLayout layout;
  final ValueChanged<JanmashtamiProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    if (products.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Row(
            children: [
              Text(title, style: JanmashtamiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
              const Spacer(),
              TextButton(
                onPressed: () {},
                child: Text('SEE ALL', style: JanmashtamiText.body(12, color: JanmashtamiColors.primary, weight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
              ),
            ],
          ),
        ),
        SizedBox(
          height: layout.isCompact ? 280 : 320,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: layout.pad),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final product = products[index];
              return Container(
                width: layout.railItemWidth(layout.contentWidth - layout.pad * 2),
                margin: const EdgeInsets.only(right: 12),
                child: JanmashtamiReveal(
                  child: JanmashtamiProductCard(
                    product: product,
                    width: layout.railItemWidth(layout.contentWidth - layout.pad * 2),
                    onTap: () => onProductTap(product),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Arch section (category arches).
class _ArchSection extends StatelessWidget {
  const _ArchSection({
    required this.title,
    required this.items,
    required this.layout,
    required this.onTap,
  });

  final String title;
  final List<JanmashtamiArchItem> items;
  final JanmashtamiLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text(title, style: JanmashtamiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
        ),
        SizedBox(
          height: layout.isCompact ? 160 : 200,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: layout.pad),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return Container(
                width: layout.archItemWidth(layout.contentWidth - layout.pad * 2),
                margin: const EdgeInsets.only(right: 12),
                child: JanmashtamiReveal(
                  child: GestureDetector(
                    onTap: () => onTap(item.title),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Stack(
                              fit: StackFit.expand,
                              children: [
                                JanmashtamiAssetImage(asset: item.asset, cacheWidth: 320),
                                Container(
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(16),
                                    gradient: LinearGradient(
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                      colors: [Colors.transparent, Colors.black.withOpacity(0.6)],
                                    ),
                                  ),
                                ),
                                Positioned(
                                  bottom: 12,
                                  left: 12,
                                  right: 12,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item.title, style: JanmashtamiText.body(14, color: Colors.white, weight: FontWeight.w700)),
                                      Text(item.subtitle, style: JanmashtamiText.body(11, color: Colors.white70)),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Gift chips row.
class JanmashtamiGiftChipRow extends StatelessWidget {
  const JanmashtamiGiftChipRow({required this.items, required this.onTap});

  final List<JanmashtamiGiftChip> items;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final layout = JanmashtamiLayout(MediaQuery.sizeOf(context).width);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('GIFTING', style: JanmashtamiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
        ),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: layout.pad),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final chip = items[index];
              return GestureDetector(
                onTap: () => onTap(chip.label),
                child: Container(
                  width: 80,
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: JanmashtamiAssetImage(asset: chip.asset, width: 80, height: 80, cacheWidth: 200),
                      ),
                      const SizedBox(height: 6),
                      Text(chip.label, style: JanmashtamiText.body(11, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Diamonds row.
class _DiamondsRow extends StatelessWidget {
  const _DiamondsRow({required this.items, required this.layout, required this.onTap});

  final List<JanmashtamiDiamond> items;
  final JanmashtamiLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('FEATURED', style: JanmashtamiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
        ),
        SizedBox(
          height: 120,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: layout.pad),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return GestureDetector(
                onTap: () => onTap(item.label),
                child: Container(
                  width: 100,
                  margin: const EdgeInsets.only(right: 12),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: JanmashtamiAssetImage(asset: item.asset, width: 100, height: 100, cacheWidth: 240),
                      ),
                      const SizedBox(height: 6),
                      Text(item.label, style: JanmashtamiText.body(11, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Calendar section.
class _CalendarSection extends StatelessWidget {
  const _CalendarSection({required this.items, required this.layout});

  final List<JanmashtamiCalendarItem> items;
  final JanmashtamiLayout layout;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('CALENDAR', style: JanmashtamiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
        ),
        SizedBox(
          height: 100,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: layout.pad),
            itemCount: items.length,
            itemBuilder: (context, index) {
              final item = items[index];
              return Container(
                width: 70,
                margin: const EdgeInsets.only(right: 12),
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: JanmashtamiAssetImage(asset: item.asset, width: 70, height: 70, cacheWidth: 180),
                    ),
                    const SizedBox(height: 6),
                    Text(item.day, style: JanmashtamiText.body(18, weight: FontWeight.w800, color: JanmashtamiColors.primary)),
                    Text(item.month, style: JanmashtamiText.body(10, color: JanmashtamiColors.muted)),
                    const SizedBox(height: 2),
                    Text(item.label, style: JanmashtamiText.body(10, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Brands row.
class _BrandsRow extends StatelessWidget {
  const _BrandsRow({required this.brands, required this.layout});

  final List<JanmashtamiBrand> brands;
  final JanmashtamiLayout layout;

  @override
  Widget build(BuildContext context) {
    if (brands.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('BRANDS', style: JanmashtamiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
        ),
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: layout.pad),
            itemCount: brands.length,
            itemBuilder: (context, index) {
              final brand = brands[index];
              return Container(
                width: layout.brandItemWidth(layout.contentWidth - layout.pad * 2),
                margin: const EdgeInsets.only(right: 12),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: JanmashtamiAssetImage(asset: brand.asset, cacheWidth: 280),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Square tile grid.
class _SquareTileGrid extends StatelessWidget {
  const _SquareTileGrid({required this.title, required this.tiles, required this.layout, required this.onTap});

  final String title;
  final List<JanmashtamiTile> tiles;
  final JanmashtamiLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text(title, style: JanmashtamiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(horizontal: layout.pad),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: layout.squareTileColumns,
            mainAxisSpacing: 12,
            crossAxisSpacing: 12,
            childAspectRatio: 0.85,
          ),
          itemCount: tiles.length,
          itemBuilder: (context, index) {
            final tile = tiles[index];
            return GestureDetector(
              onTap: () => onTap(tile.label),
              child: Column(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: JanmashtamiAssetImage(asset: tile.asset, cacheWidth: 200),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(tile.label, style: JanmashtamiText.body(12, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}