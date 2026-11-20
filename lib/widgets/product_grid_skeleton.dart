import 'package:flutter/material.dart';

/// Quiet product-card placeholders used while the catalogue is loading.
/// Keeping the card geometry in place avoids a blank screen and reduces layout
/// shifts when remote product images and details arrive.
class ProductGridSkeleton extends StatelessWidget {
  final int itemCount;
  final EdgeInsetsGeometry padding;

  const ProductGridSkeleton({
    super.key,
    this.itemCount = 6,
    this.padding = const EdgeInsets.symmetric(horizontal: 12),
  });

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final base = colors.onSurface.withOpacity(0.06);
    final line = colors.onSurface.withOpacity(0.10);

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final columns = width >= 900 ? 4 : width >= 600 ? 3 : 2;
        return GridView.builder(
          padding: padding,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: itemCount,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: columns,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: width >= 600 ? 0.72 : 0.62,
          ),
          itemBuilder: (context, index) => Semantics(
            label: 'Loading product',
            child: Container(
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: colors.outlineVariant),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    flex: 6,
                    child: ColoredBox(
                      color: base,
                      child: Center(
                        child: Icon(Icons.image_outlined,
                            color: line, size: 32),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(10),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(height: 11, width: double.infinity, color: base),
                        const SizedBox(height: 8),
                        Container(height: 9, width: 72, color: base),
                        const SizedBox(height: 12),
                        Container(height: 14, width: 48, color: base),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
