import 'package:flutter/material.dart';

import 'baisakhi_data.dart';
import 'baisakhi_painters.dart';
import 'baisakhi_product_card.dart';
import 'baisakhi_reveal.dart';
import 'baisakhi_store.dart';
import 'baisakhi_theme.dart';

/// The scrolling body of the Baisakhi storefront. [BaisakhiHomePage] owns
/// the scaffold, header overlay, nav and cart; this widget is just the list.
class BaisakhiStorefrontBody extends StatelessWidget {
  const BaisakhiStorefrontBody({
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
  final ValueChanged<BaisakhiProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    final layout = BaisakhiLayout(MediaQuery.sizeOf(context).width);

    return ListView(
      controller: scrollController,
      padding: EdgeInsets.zero,
      children: [
        // Dark hero with gradient background
        _HeroSection(layout: layout, onSearchTap: onSearchTap, onCartTap: onCartTap, onTabTap: onTabTap, onProductTap: onProductTap),

        // Festive vibes rail
        _ProductRail(
          title: 'FESTIVE VIBES',
          products: BaisakhiCatalog.festiveVibes,
          layout: layout,
          onProductTap: onProductTap,
        ),

        // Entrance rail
        _ProductRail(
          title: 'BAISAKHI ESSENTIALS',
          products: BaisakhiCatalog.entrance,
          layout: layout,
          onProductTap: onProductTap,
        ),

        // Gifts rail
        _ProductRail(
          title: 'FESTIVE GIFTING',
          products: BaisakhiCatalog.gifts,
          layout: layout,
          onProductTap: onProductTap,
        ),

        
        // SWEETS rail
        _ProductRail(
          title: 'SWEETS',
          products: BaisakhiCatalog.sweets,
          layout: layout,
          onProductTap: onProductTap,
        ),
        // MUSIC rail
        _ProductRail(
          title: 'MUSIC',
          products: BaisakhiCatalog.music,
          layout: layout,
          onProductTap: onProductTap,
        ),

        // Festive shopping arches
        _ArchSection(
          title: 'SHOP BY CATEGORY',
          items: BaisakhiCatalog.festiveShopping,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Vibrant decor arches
        _ArchSection(
          title: 'DECOR & MORE',
          items: BaisakhiCatalog.vibrantDecor,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Baisakhi gifting arches
        _ArchSection(
          title: 'GIFTING',
          items: BaisakhiCatalog.baisakhiGifting,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Gift chips
        BaisakhiGiftChipRow(
          items: BaisakhiCatalog.giftChips,
          onTap: onCategoryTap,
        ),

        // Diamonds row
        _DiamondsRow(
          items: BaisakhiCatalog.colorsAndDiamonds,
          layout: layout,
          onTap: onCategoryTap,
        ),

        // Calendar
        _CalendarSection(
          items: BaisakhiCatalog.calendar,
          layout: layout,
        ),

        // Brands
        _BrandsRow(
          brands: BaisakhiCatalog.brands,
          layout: layout,
        ),

        // Festive home tiles
        _SquareTileGrid(
          title: 'BAISAKHI AT HOME',
          tiles: BaisakhiCatalog.festiveHome,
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

  final BaisakhiLayout layout;
  final VoidCallback onSearchTap;
  final VoidCallback onCartTap;
  final ValueChanged<int> onTabTap;
  final ValueChanged<BaisakhiProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: layout.heroHeight,
      decoration: BoxDecoration(gradient: BaisakhiColors.heroGradient),
      child: Stack(
        children: [
          // Hero content
          Center(
            child: Column(
              children: [
                const SizedBox(height: 60),
                // Title
                BaisakhiReveal(
                  child: Text(
                    'BAISAKHI',
                    style: BaisakhiText.displayStyle(layout.heroWord),
                  ),
                ),
                const SizedBox(height: 12),
                // Subtitle
                BaisakhiReveal(
                  offset: 0.2,
                  child: Text(
                    'CELEBRATE THE FESTIVAL',
                    style: BaisakhiText.eyebrow.copyWith(color: BaisakhiColors.primaryLight),
                  ),
                ),
                const SizedBox(height: 24),
                // Tab strip
                BaisakhiReveal(
                  offset: 0.25,
                  child: _TabStrip(layout: layout, onTabTap: onTabTap),
                ),
                const SizedBox(height: 16),
                // Hero tiles carousel
                Expanded(
                  child: BaisakhiReveal(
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
                BaisakhiCircleButton(
                  onTap: () => Navigator.maybePop(context),
                  icon: Icons.arrow_back_ios_new_rounded,
                  background: Colors.white.withOpacity(0.2),
                  color: Colors.white,
                ),
                BaisakhiCircleButton(
                  onTap: onSearchTap,
                  icon: Icons.search_rounded,
                  background: Colors.white.withOpacity(0.2),
                  color: Colors.white,
                ),
                BaisakhiCircleButton(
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

  final BaisakhiLayout layout;
  final ValueChanged<int> onTabTap;

  @override
  Widget build(BuildContext context) {
    final store = BaisakhiScope.of(context);
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: layout.pad),
        itemCount: BaisakhiCatalog.tabs.length,
        itemBuilder: (context, index) {
          final tab = BaisakhiCatalog.tabs[index];
          final selected = store.tabIndex == index;
          return GestureDetector(
            onTap: () {
              store.tabIndex = index;
              onTabTap(index);
            },
            child: AnimatedContainer(
              duration: BaisakhiMotion.quick,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                tab.label,
                style: BaisakhiText.body(
                  13,
                  color: selected ? BaisakhiColors.primary : Colors.white,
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

  final BaisakhiLayout layout;
  final ValueChanged<BaisakhiProduct> onTap;

  @override
  Widget build(BuildContext context) {
    final tiles = BaisakhiCatalog.heroTiles;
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
                  child: BaisakhiAssetImage(
                    asset: tile.asset,
                    cacheWidth: 400,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tile.label,
                style: BaisakhiText.body(13, color: Colors.white, weight: FontWeight.w600),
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
  final List<BaisakhiProduct> products;
  final BaisakhiLayout layout;
  final ValueChanged<BaisakhiProduct> onProductTap;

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
              Text(title, style: BaisakhiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
              const Spacer(),
              TextButton(
                onPressed: () {},
                child: Text('SEE ALL', style: BaisakhiText.body(12, color: BaisakhiColors.primary, weight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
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
                child: BaisakhiReveal(
                  child: BaisakhiProductCard(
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
  final List<BaisakhiArchItem> items;
  final BaisakhiLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text(title, style: BaisakhiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                child: BaisakhiReveal(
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
                                BaisakhiAssetImage(asset: item.asset, cacheWidth: 320),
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
                                      Text(item.title, style: BaisakhiText.body(14, color: Colors.white, weight: FontWeight.w700)),
                                      Text(item.subtitle, style: BaisakhiText.body(11, color: Colors.white70)),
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
class BaisakhiGiftChipRow extends StatelessWidget {
  const BaisakhiGiftChipRow({required this.items, required this.onTap});

  final List<BaisakhiGiftChip> items;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final layout = BaisakhiLayout(MediaQuery.sizeOf(context).width);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('GIFTING', style: BaisakhiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                        child: BaisakhiAssetImage(asset: chip.asset, width: 80, height: 80, cacheWidth: 200),
                      ),
                      const SizedBox(height: 6),
                      Text(chip.label, style: BaisakhiText.body(11, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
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

  final List<BaisakhiDiamond> items;
  final BaisakhiLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('FEATURED', style: BaisakhiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                        child: BaisakhiAssetImage(asset: item.asset, width: 100, height: 100, cacheWidth: 240),
                      ),
                      const SizedBox(height: 6),
                      Text(item.label, style: BaisakhiText.body(11, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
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

  final List<BaisakhiCalendarItem> items;
  final BaisakhiLayout layout;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('CALENDAR', style: BaisakhiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                      child: BaisakhiAssetImage(asset: item.asset, width: 70, height: 70, cacheWidth: 180),
                    ),
                    const SizedBox(height: 6),
                    Text(item.day, style: BaisakhiText.body(18, weight: FontWeight.w800, color: BaisakhiColors.primary)),
                    Text(item.month, style: BaisakhiText.body(10, color: BaisakhiColors.muted)),
                    const SizedBox(height: 2),
                    Text(item.label, style: BaisakhiText.body(10, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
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

  final List<BaisakhiBrand> brands;
  final BaisakhiLayout layout;

  @override
  Widget build(BuildContext context) {
    if (brands.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('BRANDS', style: BaisakhiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                  child: BaisakhiAssetImage(asset: brand.asset, cacheWidth: 280),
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
  final List<BaisakhiTile> tiles;
  final BaisakhiLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text(title, style: BaisakhiText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                      child: BaisakhiAssetImage(asset: tile.asset, cacheWidth: 200),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(tile.label, style: BaisakhiText.body(12, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}