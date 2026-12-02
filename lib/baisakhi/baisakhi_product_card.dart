import 'package:flutter/material.dart';

import 'baisakhi_data.dart';
import 'baisakhi_store.dart';
import 'baisakhi_theme.dart';

/// Wraps every bundled photograph with a consistent decode size and a
/// graceful fallback if an asset is ever renamed.
class BaisakhiAssetImage extends StatelessWidget {
  const BaisakhiAssetImage({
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
          color: BaisakhiColors.background,
          alignment: Alignment.center,
          child: const Icon(
            Icons.image_outlined,
            color: BaisakhiColors.primary,
            size: 26,
          ),
        ),
      );
}

enum BaisakhiCardImageStyle { arch, rounded, square }

/// A single storefront product tile.
class BaisakhiProductCard extends StatelessWidget {
  const BaisakhiProductCard({
    super.key,
    required this.product,
    required this.width,
    this.style = BaisakhiCardImageStyle.rounded,
    this.showDeliveryTime = true,
    this.onTap,
  });

  final BaisakhiProduct product;
  final double width;
  final BaisakhiCardImageStyle style;
  final bool showDeliveryTime;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final store = BaisakhiScope.of(context);
    final qty = store.quantityOf(product);
    final inCart = qty > 0;
    final isWishlisted = store.isWishlisted(product);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: width,
        decoration: BoxDecoration(
          color: BaisakhiColors.surface,
          borderRadius: BaisakhiRadius.card,
          border: Border.all(color: BaisakhiColors.border),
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
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(BaisakhiRadius.small)),
                    child: BaisakhiAssetImage(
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
                          color: BaisakhiColors.primary,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          'BESTSELLER',
                          style: BaisakhiText.body(9, color: Colors.white, weight: FontWeight.w800),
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
                          color: BaisakhiColors.zomato,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          product.offer,
                          style: BaisakhiText.body(9, color: Colors.white, weight: FontWeight.w800),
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
                      style: BaisakhiText.body(12, height: 1.3),
                    ),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Text(
                          product.price,
                          style: BaisakhiText.body(14, weight: FontWeight.w800),
                        ),
                        if (product.mrp.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          Text(
                            product.mrp,
                            style: BaisakhiText.body(11, color: BaisakhiColors.muted, decoration: TextDecoration.lineThrough),
                          ),
                        ],
                      ],
                    ),
                    if (product.chip.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(
                          color: BaisakhiColors.primaryLight.withOpacity(0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          product.chip,
                          style: BaisakhiText.body(10, color: BaisakhiColors.primary, weight: FontWeight.w700),
                        ),
                      ),
                    ],
                    const Spacer(),
                    Row(
                      children: [
                        if (showDeliveryTime) ...[
                          Icon(Icons.local_shipping_outlined, size: 12, color: BaisakhiColors.muted),
                          const SizedBox(width: 2),
                          Text(
                            product.time,
                            style: BaisakhiText.body(10, color: BaisakhiColors.muted),
                          ),
                        ],
                        const Spacer(),
                        GestureDetector(
                          onTap: () => store.toggleWishlist(product),
                          child: Icon(
                            isWishlisted ? Icons.favorite : Icons.favorite_border,
                            size: 18,
                            color: isWishlisted ? BaisakhiColors.zomato : BaisakhiColors.muted,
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

  final BaisakhiProduct product;
  final BaisakhiStore store;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        height: 40,
        decoration: BoxDecoration(
          color: BaisakhiColors.primary,
          borderRadius: const BorderRadius.vertical(bottom: Radius.circular(BaisakhiRadius.small)),
        ),
        child: TextButton(
          onPressed: () => store.add(product),
          style: TextButton.styleFrom(
            foregroundColor: Colors.white,
            padding: EdgeInsets.zero,
            shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(bottom: Radius.circular(BaisakhiRadius.small))),
          ),
          child: Text(
            'ADD',
            style: BaisakhiText.body(13, color: Colors.white, weight: FontWeight.w800, letterSpacing: 0.5),
          , maxLines: 1, overflow: TextOverflow.ellipsis),
        ),
      );
}

class _StepperBar extends StatelessWidget {
  const _StepperBar({required this.product, required this.store});

  final BaisakhiProduct product;
  final BaisakhiStore store;

  @override
  Widget build(BuildContext context) {
    final qty = store.quantityOf(product);
    return Container(
      height: 40,
      decoration: BoxDecoration(
        color: BaisakhiColors.background,
        border: Border(top: BorderSide(color: BaisakhiColors.border)),
        borderRadius: const BorderRadius.vertical(bottom: Radius.circular(BaisakhiRadius.small)),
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
                style: BaisakhiText.body(16, weight: FontWeight.w800),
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
          child: Icon(icon, size: 18, color: onTap != null ? BaisakhiColors.primary : BaisakhiColors.muted),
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
          color: BaisakhiColors.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Text(
          '$qty',
          style: BaisakhiText.body(10, color: Colors.white, weight: FontWeight.w800),
        ),
      );
}
