import 'package:flutter/material.dart';
import 'dart:math' as math;

import 'onam_icons.dart';
import 'onam_theme.dart';

/// Custom painters for Onam decorative elements.

class OnamSparkle extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = OnamColors.gold
      ..style = PaintingStyle.fill;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    // Draw a 4-pointed sparkle
    final path = Path();
    for (int i = 0; i < 4; i++) {
      final angle = i * math.pi / 2 - math.pi / 4;
      final outer = center + Offset(math.cos(angle) * radius, math.sin(angle) * radius);
      final inner = center + Offset(math.cos(angle + math.pi / 4) * radius * 0.4, math.sin(angle + math.pi / 4) * radius * 0.4);
      if (i == 0) path.moveTo(outer.dx, outer.dy);
      else path.lineTo(outer.dx, outer.dy);
      path.lineTo(inner.dx, inner.dy);
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class OnamFairyLights extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = OnamColors.gold.withOpacity(0.8)
      ..style = PaintingStyle.fill;
    const spacing = 30.0;
    const radius = 3.0;
    for (double x = 0; x < size.width; x += spacing) {
      for (double y = 0; y < size.height; y += spacing * 1.5) {
        canvas.drawCircle(Offset(x + (y / spacing).floor() * (spacing / 2), y), radius, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class OnamDiamondRule extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = OnamColors.primary.withOpacity(0.3)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    const diamondSize = 20.0;
    const spacing = 40.0;
    for (double x = -diamondSize; x < size.width + diamondSize; x += spacing) {
      for (double y = -diamondSize; y < size.height + diamondSize; y += spacing) {
        final path = Path();
        path.moveTo(x + diamondSize / 2, y);
        path.lineTo(x + diamondSize, y + diamondSize / 2);
        path.lineTo(x + diamondSize / 2, y + diamondSize);
        path.lineTo(x, y + diamondSize / 2);
        path.close();
        canvas.drawPath(path, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class OnamLotus extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = OnamColors.primary.withOpacity(0.3)
      ..style = PaintingStyle.fill;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    for (int i = 0; i < 8; i++) {
      final angle = i * math.pi / 4;
      final petalCenter = center + Offset(math.cos(angle) * radius * 0.5, math.sin(angle) * radius * 0.5);
      canvas.drawOval(Rect.fromCenter(center: petalCenter, width: radius * 0.6, height: radius * 0.3), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class OnamBow extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = OnamColors.gold
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final path = Path();
    path.moveTo(size.width * 0.2, size.height * 0.5);
    path.cubicTo(size.width * 0.4, size.height * 0.2, size.width * 0.6, size.height * 0.2, size.width * 0.8, size.height * 0.5);
    path.moveTo(size.width * 0.2, size.height * 0.5);
    path.cubicTo(size.width * 0.4, size.height * 0.8, size.width * 0.6, size.height * 0.8, size.width * 0.8, size.height * 0.5);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class OnamSymbolMark extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = OnamColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    // Draw a simple festival symbol
    canvas.drawCircle(Offset(size.width / 2, size.height / 2), size.width / 2 - 2, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class OnamCircleButton extends StatelessWidget {
  const OnamCircleButton({
    super.key,
    required this.onTap,
    required this.icon,
    this.size = 40,
    this.background,
    this.color,
  });

  final VoidCallback onTap;
  final IconData icon;
  final double size;
  final Color? background;
  final Color? color;

  @override
  Widget build(BuildContext context) => Material(
        color: background ?? OnamColors.primary,
        shape: const CircleBorder(),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(size / 2),
          child: Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            child: Icon(icon, size: size * 0.5, color: color ?? Colors.white),
          ),
        ),
      );
}

class OnamNavGlyph extends StatelessWidget {
  const OnamNavGlyph({
    super.key,
    required this.icon,
    required this.color,
    this.size = 24,
    this.badge = 0,
  });

  final OnamNavIcon icon;
  final Color color;
  final double size;
  final int badge;

  @override
  Widget build(BuildContext context) {
    IconData iconData;
    switch (icon) {
      case OnamNavIcon.home:
        iconData = Icons.home_rounded; break;
      case OnamNavIcon.categories:
        iconData = Icons.grid_view_rounded; break;
      case OnamNavIcon.cart:
        iconData = Icons.local_mall_outlined; break;
      case OnamNavIcon.profile:
        iconData = Icons.person_outline_rounded; break;
    }
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(iconData, size: size, color: color),
        if (badge > 0)
          Positioned(
            right: -6,
            top: -6,
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(color: OnamColors.zomato, shape: BoxShape.circle),
              child: Text('$badge', style: OnamText.body(9, color: Colors.white, weight: FontWeight.w800)),
            ),
          ),
      ],
    );
  }
}