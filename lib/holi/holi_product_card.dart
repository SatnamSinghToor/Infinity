import 'package:flutter/material.dart';

import 'holi_data.dart';
import 'holi_store.dart';
import 'holi_theme.dart';

/// Wraps every bundled photograph with a consistent decode size and a
/// graceful fallback if an asset is ever renamed.
class HoliAssetImage extends StatelessWidget {
  const HoliAssetImage({
    super.key,
    required this.asset,
    this.fit = BoxFit.cover,
    this.width,
    this.height,
    this.alignment = Alignment.center,
    this.cacheWidth = 480,
  });

  final String asset;
  final BoxFit fit;
  final double? width;
  final double? height;
  final Alignment alignment;
  final int cacheWidth;

  @override
  Widget build(BuildContext context) => Image.asset(
        asset,
        fit: fit,
        width: width,
        height: height,
        alignment: alignment,
        cacheWidth: cacheWidth,
        filterQuality: FilterQuality.medium,
        errorBuilder: (context, error, stackTrace) => Container(
          width: width,
          height: height,
          color: HoliColors.background,
          alignment: Alignment.center,
          child: const Icon(
            Icons.image_outlined,
            color: HoliColors.primary,
            size: 26,
          ),
        ),
      );
}

enum HoliCardImageStyle { arch, rounded, square }

/// A single storefront product tile.
class HoliProductCard extends StatelessWidget {
  const HoliProductCard({
    super.key,
    required this.product,
    required this.width,
    this.style = HoliCardImageStyle.rounded,
    this.showDeliveryTime = true,
    this.onTap,
  });

  final HoliProduct product;
  final double width;
  final HoliCardImageStyle style;
  final bool showDeliveryTime;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final store = HoliScope.of(context);
    final qty = store.quantityOf(product);
    final inCart = qty > 0;
    final isWishlisted = store.isWishlisted(product);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: HoliColors.surface,
          borderRadius: HoliRadius.card,
          border: Border.all(color: HoliColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image
            AspectRatio(
              aspectRatio: 1,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(HoliRadius.small)),
                    child: HoliAssetImage(
                      asset: product.asset,
                      cacheWidth: 320,
                    ),
                  ),
                  if (product.highlight)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: HoliColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'BESTSELLER',
                          style: HoliText.body(9, color: Colors.white, weight: FontWeight.w800),
                        ),
                      ),
                    ),
                  if (product.offer.isNotEmpty)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: HoliColors.zomato,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          product.offer,
                          style: HoliText.body(9, color: Colors.white, weight: FontWeight.w800),
                        ),
                      ),
                    ),
                  if (inCart)
                    Positioned(
                      bottom: 8,
                      right: 8,
                      child: _QtyBadge(qty: qty),
                    ),
                ],
              ),
            ),

            // Info
            Expanded(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      product.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: HoliText.body(12, height: 1.3),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          product.price,
                          style: HoliText.body(14, weight: FontWeight.w800),
                        ),
                        if (product.mrp.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Text(
                            product.mrp,
                            style: HoliText.body(11, color: HoliColors.muted, decoration: TextDecoration.lineThrough),
                          ),
                        ],
                      ],
                    ),
                    if (product.chip.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: HoliColors.primaryLight.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          product.chip,
                          style: HoliText.body(10, color: HoliColors.primary, weight: FontWeight.w700),
                        ),
                      ),
                    ],
                    const Spacer(),
                    Row(
                      children: [
                        if (showDeliveryTime) ...[
                          Icon(Icons.local_shipping_outlined, size: 12, color: HoliColors.muted),
                          const SizedBox(width: 2),
                          Text(
                            product.time,
                            style: HoliText.body(10, color: HoliColors.muted),
                          ),
                        ],
                        const Spacer(),
                        GestureDetector(
                          onTap: () => store.toggleWishlist(product),
                          child: Icon(
                            isWishlisted ? Icons.favorite : Icons.favorite_border,
                            size: 18,
                            color: isWishlisted ? HoliColors.zomato : HoliColors.muted,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            // Add/Stepper bar
            if (inCart)
              _StepperBar(product: product, store: store)
            else
              _AddButton(product: product, store: store),
          ],
        ),
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.product, required this.store});

  final HoliProduct product;
  final HoliStore store;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        height: 40,
        decoration: BoxDecoration(
          color: HoliColors.primary,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(HoliRadius.small)),
        ),
        child: TextButton(
          onPressed: () => store.add(product),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            padding: EdgeInsets.zero,
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(HoliRadius.small))),
          ),
          child: Text(
            'ADD',
            style: HoliText.body(13, color: Colors.white, weight: FontWeight.w800, letterSpacing: 0.5),
          , maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
}

class _StepperBar extends StatelessWidget {
  const _StepperBar({required this.product, required this.store});

  final HoliProduct product;
  final HoliStore store;

  @override
  Widget build(BuildContext context) {
    final qty = store.quantityOf(product);
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: HoliColors.background,
        border: Border(top: BorderSide(color: HoliColors.border)),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(HoliRadius.small)),
      ),
      child: Row(
        children: [
          _StepperBtn(
            icon: Icons.remove_rounded,
            onTap: qty > 1 ? () => store.remove(product) : null,
          ),
          Expanded(
            child: Center(
              child: Text(
                '$qty',
                style: HoliText.body(16, weight: FontWeight.w800),
              ),
            ),
          ),
          _StepperBtn(
            icon: Icons.add_rounded,
            onTap: () => store.add(product),
          ),
        ],
      ),
    );
  }
}

class _StepperBtn extends StatelessWidget {
  const _StepperBtn({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: onTap != null ? HoliColors.primary : HoliColors.muted),
        ),
      );
}

class _QtyBadge extends StatelessWidget {
  const _QtyBadge({required this.qty});

  final int qty;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
        decoration: BoxDecoration(
          color: HoliColors.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$qty',
          style: HoliText.body(10, color: Colors.white, weight: FontWeight.w800),
        ),
      );
}
