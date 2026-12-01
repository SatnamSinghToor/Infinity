import 'package:flutter/material.dart';

/// The palette sampled from the reference screens. Keeping it in one place
/// means a colour change is a single edit and every widget stays in sync.
class MakarSankrantiColors {
  const MakarSankrantiColors._();

  static const Color primary = Color(0xFFF57C00);
  static const Color primaryDark = Color(0xFFE65100);
  static const Color primaryLight = Color(0xFFFFE0B2);
  static const Color secondary = Color(0xFF2196F3);
  static const Color accent = Color(0xFF4CAF50);

  static const Color background = Color(0xFFFFF8E7);
  static const Color surface = Color(0xFFFFFFFF);
  static const Color white = Colors.white;

  static const Color textPrimary = Color(0xFF1B1B1B);
  static const Color textSecondary = Color(0xFF6E6E6E);
  static const Color muted = Color(0xFF6E6E6E);
  static const Color border = Color(0xFFE0E0E0);
  static const Color line = Color(0xFFE0E0E0);

  static const Color green = Color(0xFF0C831F);
  static const Color greenSoft = Color(0xFFE8F6E9);
  static const Color greenBorder = Color(0xFF8FD3A0);
  static const Color gold = Color(0xFFFFD700);
  static const Color zomato = Color(0xFFE23744);

  static LinearGradient get heroGradient => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [primaryDark, primary, primaryDark],
        stops: [0.0, 0.45, 1.0],
      );

  static LinearGradient get creamBanner => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [background, surface],
      );
}

/// Text styles.
class MakarSankrantiText {
  const MakarSankrantiText._();

  static const String ui = 'Poppins';
  static const String serif = 'PlayfairDisplay';

  static TextStyle body(
    double size, {
    Color color = MakarSankrantiColors.textPrimary,
    FontWeight weight = FontWeight.w400,
    double? height,
    double letterSpacing = 0,
    TextDecoration? decoration,
  }) =>
      TextStyle(
        fontFamily: ui,
        fontSize: size,
        color: color,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        decoration: decoration,
      );

  static TextStyle serifStyle(
    double size, {
    Color color = MakarSankrantiColors.primary,
    bool italic = false,
    double letterSpacing = 0,
  }) =>
      TextStyle(
        fontFamily: serif,
        fontFamilyFallback: const <String>[ui],
        fontSize: size,
        color: color,
        fontStyle: italic ? FontStyle.italic : FontStyle.normal,
        letterSpacing: letterSpacing,
      );


  static TextStyle displayStyle(
    double size, {
    Color color = const Color(0xFFFFF0C9),
  }) =>
      TextStyle(
        fontFamily: serif,
        fontFamilyFallback: const <String>[ui],
        fontSize: size,
        color: color,
        letterSpacing: 1,
        shadows: const [
          Shadow(color: Color(0x44000000), blurRadius: 18, offset: Offset(0, 4)),
        ],
      );

  static const TextStyle eyebrow = TextStyle(
    fontFamily: ui,
    fontSize: 11,
    fontWeight: FontWeight.w800,
    letterSpacing: 2.4,
    color: MakarSankrantiColors.primary,
  );
}

/// Breakpoint-aware measurements.
enum MakarSankrantiBreakpoint { compact, medium, expanded }

class MakarSankrantiLayout {
  const MakarSankrantiLayout(this.width);

  final double width;

  MakarSankrantiBreakpoint get breakpoint {
    if (width >= 1024) return MakarSankrantiBreakpoint.expanded;
    if (width >= 600) return MakarSankrantiBreakpoint.medium;
    return MakarSankrantiBreakpoint.compact;
  }

  bool get isCompact => breakpoint == MakarSankrantiBreakpoint.compact;
  bool get isExpanded => breakpoint == MakarSankrantiBreakpoint.expanded;

  static const double maxContent = 1180;

  double get contentWidth => width < maxContent ? width : maxContent;

  double get pad {
    if (isExpanded) return 34;
    if (isCompact) return 16;
    return 24;
  }

  double get sectionPadTop {
    if (isExpanded) return 38;
    if (isCompact) return 22;
    return 30;
  }

  int get tileColumns => isExpanded ? 6 : 3;
  int get diamondColumns => isExpanded ? 8 : 4;
  int get squareTileColumns => 4;

  double get railFraction {
    if (isExpanded) return 0.184;
    if (breakpoint == MakarSankrantiBreakpoint.medium) return 0.30;
    return 0.45;
  }

  double get archFraction {
    if (isExpanded) return 0.23;
    if (breakpoint == MakarSankrantiBreakpoint.medium) return 0.30;
    return 0.44;
  }

  double get brandFraction {
    if (isExpanded) return 0.22;
    if (breakpoint == MakarSankrantiBreakpoint.medium) return 0.28;
    return 0.43;
  }

  double railItemWidth(double available) =>
      (available * railFraction).clamp(140.0, 230.0);

  double archItemWidth(double available) =>
      (available * archFraction).clamp(150.0, 280.0);

  double brandItemWidth(double available) =>
      (available * brandFraction).clamp(160.0, 280.0);

  double get displayTitle {
    if (isExpanded) return 46;
    if (isCompact) return 30;
    return 38;
  }

  double get heroWord {
    if (isExpanded) return 86;
    if (isCompact) return 44;
    return 68;
  }

  double get sectionTitle {
    if (isExpanded) return 25;
    if (isCompact) return 19;
    return 22;
  }

  double get sectionSub => isExpanded ? 14 : 13;

  double get deliveryTime {
    if (isExpanded) return 34;
    if (isCompact) return 28;
    return 32;
  }

  double get chipSize => isCompact ? 11 : 12;
  double get tileLabel => isCompact ? 12.5 : 15;

  bool get showRailArrows => !isCompact;
  bool get showBrandLine => !isCompact;

  double get stickyHeaderHeight => isCompact ? 118 : 142;

  double get heroHeight {
    if (isExpanded) return 760;
    if (isCompact) return 900;
    return 960;
  }
}

/// Shared geometry.
class MakarSankrantiRadius {
  const MakarSankrantiRadius._();

  static const double small = 8;
  static const double medium = 14;
  static const double large = 22;

  static BorderRadius get card => BorderRadius.circular(small);
  static BorderRadius get panel => BorderRadius.circular(medium);
}

/// Durations used by hover, reveal and stepper animations.
class MakarSankrantiMotion {
  const MakarSankrantiMotion._();

  static const Duration hover = Duration(milliseconds: 220);
  static const Duration reveal = Duration(milliseconds: 560);
  static const Duration quick = Duration(milliseconds: 180);
  static const Curve curve = Curves.easeOutCubic;
}