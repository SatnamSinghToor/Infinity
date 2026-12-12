import 'package:flutter/material.dart';

import 'christmas_data.dart';
import 'christmas_painters.dart';
import 'christmas_product_card.dart';
import 'christmas_reveal.dart';
import 'christmas_store.dart';
import 'christmas_theme.dart';

class ChristmasStorefrontBody extends StatelessWidget {
  const ChristmasStorefrontBody({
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
  final ValueChanged<ChristmasProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    final layout = ChristmasLayout(MediaQuery.sizeOf(context).width);

    return ListView(
      controller: scrollController,
      padding: EdgeInsets.zero,
      children: [
        _HeroSection(layout: layout, onSearchTap: onSearchTap, onCartTap: onCartTap, onTabTap: onTabTap, onProductTap: onProductTap),

        _ProductRail(
          title: 'FESTIVE VIBES',
          products: ChristmasCatalog.festiveVibes,
          layout: layout,
          onProductTap: onProductTap,
        ),

        _ProductRail(
          title: 'ENTRANCE ESSENTIALS',
          products: ChristmasCatalog.entrance,
          layout: layout,
          onProductTap: onProductTap,
        ),

        _ProductRail(
          title: 'FESTIVE GIFTING',
          products: ChristmasCatalog.gifts,
          layout: layout,
          onProductTap: onProductTap,
        ),

        
        _ProductRail(
          title: 'SWEETS',
          products: ChristmasCatalog.sweets,
          layout: layout,
          onProductTap: onProductTap,
        ),
        _ProductRail(
          title: 'TREE',
          products: ChristmasCatalog.tree,
          layout: layout,
          onProductTap: onProductTap,
        ),

        _ArchSection(
          title: 'SHOP BY CATEGORY',
          items: ChristmasCatalog.festiveShopping,
          layout: layout,
          onTap: onCategoryTap,
        ),

        _ArchSection(
          title: 'DECOR & MORE',
          items: ChristmasCatalog.vibrantDecor,
          layout: layout,
          onTap: onCategoryTap,
        ),

        _ArchSection(
          title: 'GIFTING',
          items: ChristmasCatalog.christmasGifting,
          layout: layout,
          onTap: onCategoryTap,
        ),

        ChristmasGiftChipRow(
          items: ChristmasCatalog.giftChips,
          onTap: onCategoryTap,
        ),

        _DiamondsRow(
          items: ChristmasCatalog.colorsAndDiamonds,
          layout: layout,
          onTap: onCategoryTap,
        ),

        _CalendarSection(
          items: ChristmasCatalog.calendar,
          layout: layout,
        ),

        _BrandsRow(
          brands: ChristmasCatalog.brands,
          layout: layout,
        ),

        _SquareTileGrid(
          title: 'CHRISTMAS AT HOME',
          tiles: ChristmasCatalog.festiveHome,
          layout: layout,
          onTap: onCategoryTap,
        ),

        const SizedBox(height: 100), // Space for cart bar + bottom nav
      ],
    );
  }
}

class _HeroSection extends StatelessWidget {
  const _HeroSection({
    required this.layout,
    required this.onSearchTap,
    required this.onCartTap,
    required this.onTabTap,
    required this.onProductTap,
  });

  final ChristmasLayout layout;
  final VoidCallback onSearchTap;
  final VoidCallback onCartTap;
  final ValueChanged<int> onTabTap;
  final ValueChanged<ChristmasProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: layout.heroHeight,
      decoration: BoxDecoration(gradient: ChristmasColors.heroGradient),
      child: Stack(
        children: [
          Center(
            child: Column(
              children: [
                const SizedBox(height: 60),
                ChristmasReveal(
                  child: Text(
                    'CHRISTMAS',
                    style: ChristmasText.displayStyle(layout.heroWord),
                  ),
                ),
                const SizedBox(height: 12),
                ChristmasReveal(
                  offset: 0.2,
                  child: Text(
                    'CELEBRATE THE FESTIVAL',
                    style: ChristmasText.eyebrow.copyWith(color: ChristmasColors.primaryLight),
                  ),
                ),
                const SizedBox(height: 24),
                ChristmasReveal(
                  offset: 0.25,
                  child: _TabStrip(layout: layout, onTabTap: onTabTap),
                ),
                const SizedBox(height: 16),
                Expanded(
                  child: ChristmasReveal(
                    offset: 0.3,
                    child: _HeroTilesCarousel(layout: layout, onTap: onProductTap),
                  ),
                ),
              ],
            ),
          ),

          Positioned(
            top: MediaQuery.paddingOf(context).top + 12,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                ChristmasCircleButton(
                  onTap: () => Navigator.maybePop(context),
                  icon: Icons.arrow_back_ios_new_rounded,
                  background: Colors.white.withOpacity(0.2),
                  color: Colors.white,
                ),
                ChristmasCircleButton(
                  onTap: onSearchTap,
                  icon: Icons.search_rounded,
                  background: Colors.white.withOpacity(0.2),
                  color: Colors.white,
                ),
                ChristmasCircleButton(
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

class _TabStrip extends StatelessWidget {
  const _TabStrip({required this.layout, required this.onTabTap});

  final ChristmasLayout layout;
  final ValueChanged<int> onTabTap;

  @override
  Widget build(BuildContext context) {
    final store = ChristmasScope.of(context);
    return SizedBox(
      height: 40,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.symmetric(horizontal: layout.pad),
        itemCount: ChristmasCatalog.tabs.length,
        itemBuilder: (context, index) {
          final tab = ChristmasCatalog.tabs[index];
          final selected = store.tabIndex == index;
          return GestureDetector(
            onTap: () {
              store.tabIndex = index;
              onTabTap(index);
            },
            child: AnimatedContainer(
              duration: ChristmasMotion.quick,
              margin: const EdgeInsets.only(right: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: selected ? Colors.white : Colors.white.withOpacity(0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              alignment: Alignment.center,
              child: Text(
                tab.label,
                style: ChristmasText.body(
                  13,
                  color: selected ? ChristmasColors.primary : Colors.white,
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

class _HeroTilesCarousel extends StatelessWidget {
  const _HeroTilesCarousel({required this.layout, required this.onTap});

  final ChristmasLayout layout;
  final ValueChanged<ChristmasProduct> onTap;

  @override
  Widget build(BuildContext context) {
    final tiles = ChristmasCatalog.heroTiles;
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
                  child: ChristmasAssetImage(
                    asset: tile.asset,
                    cacheWidth: 400,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                tile.label,
                style: ChristmasText.body(13, color: Colors.white, weight: FontWeight.w600),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ProductRail extends StatelessWidget {
  const _ProductRail({
    required this.title,
    required this.products,
    required this.layout,
    required this.onProductTap,
  });

  final String title;
  final List<ChristmasProduct> products;
  final ChristmasLayout layout;
  final ValueChanged<ChristmasProduct> onProductTap;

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
              Text(title, style: ChristmasText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
              const Spacer(),
              TextButton(
                onPressed: () {},
                child: Text('SEE ALL', style: ChristmasText.body(12, color: ChristmasColors.primary, weight: FontWeight.w700), maxLines: 1, overflow: TextOverflow.ellipsis),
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
                child: ChristmasReveal(
                  child: ChristmasProductCard(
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

class _ArchSection extends StatelessWidget {
  const _ArchSection({
    required this.title,
    required this.items,
    required this.layout,
    required this.onTap,
  });

  final String title;
  final List<ChristmasArchItem> items;
  final ChristmasLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text(title, style: ChristmasText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                child: ChristmasReveal(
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
                                ChristmasAssetImage(asset: item.asset, cacheWidth: 320),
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
                                      Text(item.title, style: ChristmasText.body(14, color: Colors.white, weight: FontWeight.w700)),
                                      Text(item.subtitle, style: ChristmasText.body(11, color: Colors.white70)),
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

class ChristmasGiftChipRow extends StatelessWidget {
  const ChristmasGiftChipRow({required this.items, required this.onTap});

  final List<ChristmasGiftChip> items;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    final layout = ChristmasLayout(MediaQuery.sizeOf(context).width);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('GIFTING', style: ChristmasText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                        child: ChristmasAssetImage(asset: chip.asset, width: 80, height: 80, cacheWidth: 200),
                      ),
                      const SizedBox(height: 6),
                      Text(chip.label, style: ChristmasText.body(11, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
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

class _DiamondsRow extends StatelessWidget {
  const _DiamondsRow({required this.items, required this.layout, required this.onTap});

  final List<ChristmasDiamond> items;
  final ChristmasLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('FEATURED', style: ChristmasText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                        child: ChristmasAssetImage(asset: item.asset, width: 100, height: 100, cacheWidth: 240),
                      ),
                      const SizedBox(height: 6),
                      Text(item.label, style: ChristmasText.body(11, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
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

class _CalendarSection extends StatelessWidget {
  const _CalendarSection({required this.items, required this.layout});

  final List<ChristmasCalendarItem> items;
  final ChristmasLayout layout;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('CALENDAR', style: ChristmasText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                      child: ChristmasAssetImage(asset: item.asset, width: 70, height: 70, cacheWidth: 180),
                    ),
                    const SizedBox(height: 6),
                    Text(item.day, style: ChristmasText.body(18, weight: FontWeight.w800, color: ChristmasColors.primary)),
                    Text(item.month, style: ChristmasText.body(10, color: ChristmasColors.muted)),
                    const SizedBox(height: 2),
                    Text(item.label, style: ChristmasText.body(10, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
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

class _BrandsRow extends StatelessWidget {
  const _BrandsRow({required this.brands, required this.layout});

  final List<ChristmasBrand> brands;
  final ChristmasLayout layout;

  @override
  Widget build(BuildContext context) {
    if (brands.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text('BRANDS', style: ChristmasText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                  child: ChristmasAssetImage(asset: brand.asset, cacheWidth: 280),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SquareTileGrid extends StatelessWidget {
  const _SquareTileGrid({required this.title, required this.tiles, required this.layout, required this.onTap});

  final String title;
  final List<ChristmasTile> tiles;
  final ChristmasLayout layout;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    if (tiles.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: EdgeInsets.fromLTRB(layout.pad, layout.sectionPadTop, layout.pad, 12),
          child: Text(title, style: ChristmasText.body(layout.sectionTitle, weight: FontWeight.w800, letterSpacing: 0.5)),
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
                      child: ChristmasAssetImage(asset: tile.asset, cacheWidth: 200),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(tile.label, style: ChristmasText.body(12, weight: FontWeight.w600), textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis),
                ],
              ),
            );
          },
        ),
      ],
    );
  }
}