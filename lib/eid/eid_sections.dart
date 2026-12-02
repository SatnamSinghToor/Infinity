import 'package:flutter/material.dart';

import 'eid_data.dart';
import 'eid_painters.dart';
import 'eid_product_card.dart';
import 'eid_reveal.dart';
import 'eid_store.dart';
import 'eid_theme.dart';

/// The scrolling body of the Eid storefront. [EidHomePage] owns
/// the scaffold, header overlay, nav and cart; this widget is just the list.
class EidStorefrontBody extends StatelessWidget {
  const EidStorefrontBody({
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
  final ValueChanged<EidProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    final layout = EidLayout(MediaQuery.sizeOf(context).width);

    return ListView(
      controller: scrollController,
      padding: EdgeInsets.zero,
      children: [
        // Dark hero with gradient background
        _HeroSection(layout: layout, onSearchTap: onSearchTap, onCartTap: onCartTap, onTabTap: onTabTap, onProductTap: onProductTap),

        // Festive vibes rail
        _ProductRail(
          title: 'FESTIVE VIBES',
          products: EidCatalog.festiveVibes,
          layout: layout,
          onProductTap: onProductTap,
        ),

        // Entrance rail
        _ProductRail(
          title: 'ENTRANCE ESSENTIALS',
          products: EidCatalog.entrance,
          layout: layout,
          onProductTap: onProductTap,
        ),

        // Gifts rail
        _ProductRail(
          title: 'FESTIVE GIFTING',
          products: EidCatalog.gifts,
          layout: layout,
          onProductTap: onProductTap,
        ),

        
        // SWEETS rail
        _ProductRail(
          title: 'SWEETS',
          products: EidCatalog.sweets,
          layout: layout,
          onProductTap: onProductTap,
        ),
        // PRAYER rail
        _ProductRail(
          title: 'PRAYER',
          products: EidCatalog.prayer,
          layout: layout,
          onProductTap: onProductTap,
        ),

        // Festive shopping arches
        _ArchSection(
          title: 'SHOP BY CATEGORY',
          items: EidCatalog.festiveShopping,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Vibrant decor arches
        _ArchSection(
          title: 'DECOR & MORE',
          items: EidCatalog.vibrantDecor,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Eid gifting arches
        _ArchSection(
          title: 'GIFTING',
          items: EidCatalog.eidGifting,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Gift chips
        EidGiftChipRow(
          items: EidCatalog.giftChips,
          onTap: onCategoryTap,
        ),

        // Diamonds row
        _DiamondsRow(
          items: EidCatalog.colorsAndDiamonds,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Calendar
        _CalendarSection(
          items: EidCatalog.calendar,
          layout: layout,
        ),

        // Brands
        _BrandsRow(
          brands: EidCatalog.brands,
          layout: layout,
        ),

        // Festive home tiles
        _SquareTileGrid(
          title: 'EID AT HOME',
          tiles: EidCatalog.festiveHome,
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

  final EidLayout layout;
  final VoidCallback onSearchTap;
  final VoidCallback onCartTap;
  final ValueChanged<int> onTabTap;
  final ValueChanged<EidProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: layout.heroHeight,
      decoration: BoxDecoration(gradient: EidColors.heroGradient),
      child: Stack(
        children: [
          // Hero content
          Center(
            child: Column(
              children: [
                const SizedBox(height: 60),
                // Title
                EidReveal(
                  child: Text(
                    'EID',
                    style: EidText.displayStyle(layout.heroWord),
                  ),
                ),
                const SizedBox(height: 12),
                // Subtitle
                EidReveal(
                  offset: 0.2,
                  child: Text(
                    'CELEBRATE THE FESTIVAL',
                    style: EidText.eyebrow.copyWith(color: EidColors.primaryLight),
                  ),
                ),
                const SizedBox(height: 24),
                // Tab strip
                EidReveal(
                  offset: 0.25,
                  child: _TabStrip(layout: layout, onTabTap: onTabTap),
                ),
                const SizedBox(height: 16),
                // Hero tiles carousel
                Expanded(
                  child: EidReveal(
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
                EidCircleButton(
                  onTap: () => Navigator.maybePop(context),
                  icon: Icons.arrow_back_ios_new_rounded,
                  background: Colors.white.withOpacity(0.2),
                  color: Colors.white,
                ),
                EidCircleButton(
                  onTap: onSearchTap,
                  icon: Icons.search_rounded,
                  background: Colors.white.withOpacity(0.2),
                  color: Colors.white,
                ),
                EidCircleButton(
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

  final EidLayout layout;
  final ValueChanged<int> onTabTap;

  @override
  Widget build(BuildContext context) {
    final store = EidScope.of(context);
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: layout.pad),
        itemCount: EidCatalog.tabs.length,
        itemBuilder: (context, index) {
          final tab = EidCatalog.tabs[index];
          final selected = store.tabIndex == index;
          return GestureDetector(
            onTap: () {
              store.tabIndex = index;
              onTabTap(index);
            },
            child: AnimatedContainer(
              duration: EidMotion.quick,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                tab.label,
                style: EidText.body(
                  13,
                  color: selected ? EidColors.primary : Colors.white,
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

  final EidLayout layout;
  final ValueChanged<EidProduct> onTap;

  @override
  Widget build(BuildContext context) {
    final tiles = EidCatalog.heroTiles;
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
                  child: EidAssetImage(
                    asset: tile.asset,
                    cacheWidth: 400,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tile.label,
                style: EidText.body(13, color: Colors.white, weight: FontWeight.w600),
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
  final List<EidProduct> products;
  final EidLayout layout;
  final ValueChanged<EidProduct> onProductTap;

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
              Text(title, style: EidText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
              const Spacer(),
              TextButton(
                onPressed: () {},
                child: Text('SEE ALL', style: EidText.body(12, color: EidColors.primary, weight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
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
                child: EidReveal(
                  child: EidProductCard(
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
  final List<EidArchItem> items;
  final EidLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text(title, style: EidText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                child: EidReveal(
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
                                EidAssetImage(asset: item.asset, cacheWidth: 320),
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
                                      Text(item.title, style: EidText.body(14, color: Colors.white, weight: FontWeight.w700)),
                                      Text(item.subtitle, style: EidText.body(11, color: Colors.white70)),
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
class EidGiftChipRow extends StatelessWidget {
  const EidGiftChipRow({required this.items, required this.onTap});

  final List<EidGiftChip> items;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final layout = EidLayout(MediaQuery.sizeOf(context).width);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('GIFTING', style: EidText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                        child: EidAssetImage(asset: chip.asset, width: 80, height: 80, cacheWidth: 200),
                      ),
                      const SizedBox(height: 6),
                      Text(chip.label, style: EidText.body(11, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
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

  final List<EidDiamond> items;
  final EidLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('FEATURED', style: EidText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                        child: EidAssetImage(asset: item.asset, width: 100, height: 100, cacheWidth: 240),
                      ),
                      const SizedBox(height: 6),
                      Text(item.label, style: EidText.body(11, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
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

  final List<EidCalendarItem> items;
  final EidLayout layout;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('CALENDAR', style: EidText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                      child: EidAssetImage(asset: item.asset, width: 70, height: 70, cacheWidth: 180),
                    ),
                    const SizedBox(height: 6),
                    Text(item.day, style: EidText.body(18, weight: FontWeight.w800, color: EidColors.primary)),
                    Text(item.month, style: EidText.body(10, color: EidColors.muted)),
                    const SizedBox(height: 2),
                    Text(item.label, style: EidText.body(10, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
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

  final List<EidBrand> brands;
  final EidLayout layout;

  @override
  Widget build(BuildContext context) {
    if (brands.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('BRANDS', style: EidText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                  child: EidAssetImage(asset: brand.asset, cacheWidth: 280),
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
  final List<EidTile> tiles;
  final EidLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text(title, style: EidText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                      child: EidAssetImage(asset: tile.asset, cacheWidth: 200),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(tile.label, style: EidText.body(12, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}