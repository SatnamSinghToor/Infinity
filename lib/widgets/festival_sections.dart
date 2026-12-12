import 'package:flutter/material.dart';
import 'package:infinity/l10n/app_localizations.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'app_network_image.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';

import '../models/festival.dart';
import '../models/product.dart';
import '../providers/product_provider.dart';
import '../screens/category_listing_screen.dart';
import '../screens/product_detail_screen.dart';
import '../utils/constants.dart';
import '../utils/format.dart';
import 'category_tile.dart';
import 'festival_artwork.dart';
import 'edit_tools.dart';
import 'ganesh_art.dart';
import 'home_all_sections.dart';

class FestivalSections extends StatelessWidget {
  final Festival? festival;

  static const category = 'Festival';

  final Future<void> Function()? onEdited;

  const FestivalSections({super.key, required this.festival, this.onEdited});

  Widget _withFestivalPencil({required Widget child}) {
    final f = festival;
    if (f == null || onEdited == null) return child;
    return FestivalEditPencil(festival: f, onChanged: onEdited!, child: child);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final provider = context.watch<ProductProvider>();
    final products = provider.allProducts
        .where((p) => provider.inCategoryGroup(p, category))
        .toList();
    final subs = <String, List<Product>>{
      for (final sub in provider.subCategoriesOf(category))
        sub: products.where((p) => p.category == sub).toList(),
    }..removeWhere((_, list) => list.isEmpty);

    final accent = festival?.accent ?? const Color(0xFFC4531A);
    final from = festival?.colorTo ?? const Color(0xFFFFF1DE);
    final banner = provider.categoryImage(category);
    final bannerHeight = MediaQuery.sizeOf(context).width * 300 / 1080;

    void seeAll([String? sub]) => Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                CategoryListingScreen(title: category, initialCategory: sub),
          ),
        );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _withFestivalPencil(
            child: Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(16, 22, 16, 0),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [from, from],
            ),
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              if (banner != null)
                Positioned(
                  top: -22,
                  left: -16,
                  right: -16,
                  child: BannerPicture(url: banner),
                )
              else if (isGaneshFestival(festival?.title))
                const Positioned(
                  top: -22,
                  left: -16,
                  right: -16,
                  child: GaneshFaceArt(),
                ),
              Column(
                children: [
                  if (banner != null)
                    SizedBox(height: bannerHeight - 22 + 6)
                  else ...[
                    Text(
                      festival?.kicker ?? l10n.festivalKickerFallback,
                      style: GoogleFonts.poppins(
                        fontSize: 14,
                        letterSpacing: 5,
                        fontWeight: FontWeight.w600,
                        color: accent.withOpacity(0.75),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Builder(builder: (context) {
                      final title = Text(
                        festival?.title ?? l10n.festivalTitleFallback,
                        textAlign: TextAlign.center,
                        style: GoogleFonts.playfairDisplay(
                          fontSize: 34,
                          height: 1.15,
                          fontWeight: FontWeight.w700,
                          color: accent,
                        ),
                      );
                      if (!isGaneshFestival(festival?.title)) return title;
                      return SizedBox(
                        width: MediaQuery.sizeOf(context).width * 0.56,
                        child: FittedBox(fit: BoxFit.scaleDown, child: title),
                      );
                    }),
                  ],
                  const SizedBox(height: 18),
                  if (products.isNotEmpty)
                    PictureCards(
                      accent: accent,
                      backdrop: from,
                      cards: [
                        if (isGaneshFestival(festival?.title)) ...[
                          PictureCardData(
                            title: l10n.festivalCardMittiKeGanpati,
                            subtitle: l10n.festivalCardGanpatiDarshan,
                            imageUrl: null,
                            fullAssetImage: 'assets/festival/mitti_ganpati.jpg',
                            showPicture: false,
                            onTap: seeAll,
                          ),
                          PictureCardData(
                            title: l10n.festivalCardSthapana,
                            subtitle: l10n.festivalCardGanpatiDarshan,
                            imageUrl: null,
                            fullAssetImage: 'assets/festival/sthapana.jpg',
                            showPicture: false,
                            onTap: seeAll,
                          ),
                        ],
                        if (subs.isNotEmpty)
                          for (final e in subs.entries)
                            PictureCardData(
                              title: e.key,
                              subtitle: l10n.homeProductCount(e.value.length),
                              imageUrl: provider.categoryImage(e.key) ??
                                  e.value.map((p) => p.imageUrl).firstWhere(
                                        (u) => (u ?? '').isNotEmpty,
                                        orElse: () => null,
                                      ),
                              onTap: () => seeAll(e.key),
                              editName: e.key,
                              showPicture: !provider.pictureRemoved(e.key),
                              fullImageUrl: provider.categoryCardImage(e.key),
                            )
                        else
                          for (final p in products.take(8))
                            PictureCardData(
                              title: p.name,
                              subtitle: '${formatRupees(p.price)} · ${p.unit}',
                              imageUrl: p.imageUrl,
                              onTap: () => Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      ProductDetailScreen(productId: p.id),
                                ),
                              ),
                            ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        )),
        if (products.isEmpty)
          _EmptyFestival(accent: accent, name: festival?.chipLabel)
        else if (subs.isNotEmpty)
          for (final e in subs.entries)
            ProductShelf(
              title: e.key,
              products: e.value
                  .where((p) => (p.imageUrl ?? '').isNotEmpty)
                  .take(6)
                  .toList(),
              minCount: 1,
              onSeeAll: () => seeAll(e.key),
            )
        else
          ProductShelf(
            title: festival == null
                ? l10n.festivalPicks
                : l10n.festivalChipPicks(festival!.chipLabel),
            subtitle: l10n.festivalEverything,
            products: products
                .where((p) => (p.imageUrl ?? '').isNotEmpty)
                .take(8)
                .toList(),
            minCount: 1,
            onSeeAll: seeAll,
          ),
        if (festival?.showPooja ?? false) ...[
          const PoojaThaliCard(),
          const BhogFeastsSection(),
        ],
      ],
    );
  }
}

class PictureCardData {
  final String title;
  final String subtitle;
  final String? imageUrl;
  final VoidCallback onTap;

  final String? editName;

  final String? fullImageUrl;

  final String? fullAssetImage;

  final bool showPicture;

  final String? ctaLabel;

  final List<Color>? tint;

  const PictureCardData({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.onTap,
    this.editName,
    this.fullImageUrl,
    this.fullAssetImage,
    this.showPicture = true,
    this.ctaLabel,
    this.tint,
  });
}

class PictureCard extends StatelessWidget {
  final Color accent;
  final PictureCardData card;

  final int index;

  const PictureCard({
    super.key,
    required this.accent,
    required this.card,
    this.index = 0,
  });

  @override
  Widget build(BuildContext context) {
    final full = card.fullImageUrl;
    final asset = card.fullAssetImage;
    String? photo;
    if (card.showPicture && (card.imageUrl ?? '').isNotEmpty) {
      photo = card.imageUrl;
    }
    List<Color> tints() {
      final custom = card.tint;
      if (custom != null) return custom;
      final base = categoryTints[index % categoryTints.length];
      final end = Color.lerp(base, accent, 0.35)!;
      return [
        base,
        end,
      ];
    }

    final deep =
        Color.lerp(Colors.black, accent, 0.35)!.withOpacity(0.92);
    return Container(
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        image: full != null
            ? DecorationImage(
                image: CachedNetworkImageProvider(full), fit: BoxFit.cover)
            : asset != null
                ? DecorationImage(image: AssetImage(asset), fit: BoxFit.cover)
                : null,
        gradient: full != null || asset != null || photo != null
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: tints(),
              ),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: card.onTap,
          splashColor: Colors.white.withOpacity(0.24),
          highlightColor: Colors.white.withOpacity(0.10),
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (photo != null)
                Positioned.fill(
                  child: AppNetworkImage(
                    photo,
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink(),
                  ),
                ),
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                height: 150,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0),
                        Colors.black.withOpacity(0.55),
                        deep,
                      ],
                      stops: const [0.0, 0.55, 1.0],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 18,
                right: 14,
                bottom: 16,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      card.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.poppins(
                        fontSize: 19,
                        height: 1.2,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                    if (card.subtitle.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        card.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          color: Colors.white.withOpacity(0.92),
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    if (card.ctaLabel != null)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 8,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.22),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              card.ctaLabel!,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: GoogleFonts.poppins(
                                color: Colors.white,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(
                              Iconsax.arrow_right_3_copy,
                              size: 14,
                              color: Colors.white,
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withOpacity(0.3),
                        ),
                        child: const Icon(
                          Iconsax.arrow_right_3_copy,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class PictureCards extends StatefulWidget {
  final Color accent;
  final List<PictureCardData> cards;

  final double? height;
  final double? cardWidth;

  final Color? backdrop;

  const PictureCards({
    super.key,
    required this.accent,
    required this.cards,
    this.height,
    this.cardWidth,
    this.backdrop,
  });

  @override
  State<PictureCards> createState() => _PictureCardsState();
}

class _PictureCardsState extends State<PictureCards> {
  static const _gap = 10.0;

  static const _sideScale = 0.9;

  PageController? _controller;
  double _fraction = 0;

  bool get _loops => widget.cards.length > 1;

  late int _page = _loops ? widget.cards.length * 1000 : 0;

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  double _cardWidth(double screenWidth) =>
      widget.cardWidth ?? screenWidth * 0.57;

  PageController _controllerFor(double screenWidth) {
    final fraction =
        ((_cardWidth(screenWidth) + _gap) / screenWidth).clamp(0.3, 1.0);
    if (_controller == null || (fraction - _fraction).abs() > 0.001) {
      _controller?.dispose();
      _fraction = fraction;
      _controller = PageController(
        viewportFraction: fraction,
        initialPage: _page,
      );
    }
    return _controller!;
  }

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final controller = _controllerFor(width);
    return SizedBox(
      height: (widget.height ?? _cardWidth(width) * 1.5) +
          (widget.backdrop == null ? 0 : _bandExtra),
      child: OverflowBox(
        maxWidth: width,
        child: _band(
            width,
            PageView.builder(
              controller: controller,
              clipBehavior: Clip.none,
              itemCount: _loops ? null : widget.cards.length,
              onPageChanged: (i) => _page = i,
              itemBuilder: (context, i) => AnimatedBuilder(
                animation: controller,
                builder: (context, child) {
                  var page = _page.toDouble();
                  if (controller.position.haveDimensions) {
                    page = controller.page ?? page;
                  }
                  final t = (1 - (page - i).abs()).clamp(0.0, 1.0);
                  return Transform.scale(
                    scale: _sideScale + (1 - _sideScale) * t,
                    child: child,
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: _gap / 2),
                  child: _withPencil(
                    widget.cards[i % widget.cards.length],
                    PictureCard(
                      accent: widget.accent,
                      card: widget.cards[i % widget.cards.length],
                      index: i % widget.cards.length,
                    ),
                  ),
                ),
              ),
            )),
      ),
    );
  }

  static const _bandExtra = 30.0;

  Widget _band(double width, Widget pages) {
    final tint = widget.backdrop;
    if (tint == null) return pages;
    return Container(
      width: width,
      padding: const EdgeInsets.only(bottom: _bandExtra),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [tint, Color.lerp(tint, widget.accent, 0.3)!],
        ),
      ),
      child: pages,
    );
  }

  Widget _withPencil(PictureCardData card, Widget child) =>
      card.editName == null
          ? child
          : CategoryEditPencil(name: card.editName!, child: child);
}

class _EmptyFestival extends StatelessWidget {
  final Color accent;
  final String? name;

  const _EmptyFestival({required this.accent, required this.name});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 24),
      child: Column(
        children: [
          Icon(Iconsax.magic_star,
              size: 44, color: accent.withOpacity(0.7)),
          const SizedBox(height: 14),
          Text(
            name == null
                ? l10n.festivalGettingReady
                : l10n.festivalSpecialsOnWay(name!),
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 17,
              fontWeight: FontWeight.w600,
              color: AppConstants.textPrimaryColor,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            l10n.festivalEmptyBody,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(
              fontSize: 13,
              color: AppConstants.textSecondaryColor,
            ),
          ),
        ],
      ),
    );
  }
}

class BannerPicture extends StatelessWidget {
  final String url;

  const BannerPicture({super.key, required this.url});

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1080 / 300,
      child: AppNetworkImage(
        url,
        width: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      ),
    );
  }
}

