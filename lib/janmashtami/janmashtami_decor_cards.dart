import 'package:flutter/material.dart';

import 'janmashtami_theme.dart';

/// Decorative cards for the Janmashtami storefront.

class JanmashtamiDecorCard extends StatelessWidget {
  const JanmashtamiDecorCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) => Container(
        padding: padding,
        decoration: BoxDecoration(
          color: JanmashtamiColors.surface,
          borderRadius: JanmashtamiRadius.card,
          border: Border.all(color: JanmashtamiColors.border),
        ),
        child: child,
      );
}

class JanmashtamiBannerCard extends StatelessWidget {
  const JanmashtamiBannerCard({
    super.key,
    required this.title,
    required this.subtitle,
    required this.imageAsset,
    this.onTap,
  });

  final String title;
  final String subtitle;
  final String imageAsset;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final layout = JanmashtamiLayout(MediaQuery.sizeOf(context).width);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: layout.isCompact ? 180 : 220,
        decoration: BoxDecoration(
          borderRadius: JanmashtamiRadius.card,
          image: DecorationImage(
            image: AssetImage(imageAsset),
            fit: BoxFit.cover,
            colorFilter: ColorFilter.mode(
              Colors.black.withOpacity(0.3),
              BlendMode.darken,
            ),
          ),
        ),
        child: Align(
          alignment: Alignment.bottomLeft,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: JanmashtamiText.serifStyle(22, color: Colors.white)),
                Text(subtitle, style: JanmashtamiText.body(13, color: Colors.white70)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
