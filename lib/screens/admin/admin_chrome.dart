import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../utils/tokens.dart';

class AdminChrome {
  const AdminChrome._();

  static const Color ink = Color(0xFF161311);
  static const Color cream = Color(0xFFF6F1E8);
  static const Color paper = Color(0xFFF3EEE6);
  static const Color card = Color(0xFFFFFCF8);
  static const Color line = Color(0xFFE3DACD);
  static const Color saffron = Color(0xFFC6531A);
  static const Color muted = Color(0xFF6E655C);
  static const Color text = Color(0xFF1C1814);
  static const Color success = Color(0xFF2F7D4A);
  static const Color danger = Color(0xFFC0392B);

  static const AppTokens tokens = AppTokens(
    surface: paper,
    surfaceAlt: Color(0xFFE9E1D4),
    card: card,
    field: card,
    textPrimary: text,
    textSecondary: muted,
    border: line,
    primary: saffron,
    accent: Color(0xFF8A8178),
    danger: danger,
    success: success,
  );

  static ThemeData theme(ThemeData base) {
    return base.copyWith(
      scaffoldBackgroundColor: paper,
      textTheme: GoogleFonts.poppinsTextTheme(base.textTheme)
          .apply(bodyColor: text, displayColor: text),
      colorScheme: base.colorScheme.copyWith(
        primary: saffron,
        secondary: ink,
        surface: paper,
        onPrimary: cream,
        onSurface: text,
      ),
      cardTheme: const CardThemeData(
        color: card,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(16)),
          side: BorderSide(color: line),
        ),
      ),
      dividerColor: line,
      listTileTheme: const ListTileThemeData(iconColor: ink, textColor: text),
      floatingActionButtonTheme: const FloatingActionButtonThemeData(
        backgroundColor: saffron,
        foregroundColor: cream,
      ),
      extensions: const <ThemeExtension<dynamic>>[tokens],
    );
  }
}

class AdminScope extends StatelessWidget {
  final Widget child;

  const AdminScope({super.key, required this.child});

  @override
  Widget build(BuildContext context) {
    return Theme(data: AdminChrome.theme(Theme.of(context)), child: child);
  }
}

class AdminAppBar extends StatelessWidget implements PreferredSizeWidget {
  final Widget? title;
  final List<Widget>? actions;
  final PreferredSizeWidget? bottom;
  final Widget? leading;
  final bool automaticallyImplyLeading;
  final bool? centerTitle;
  final double? titleSpacing;
  final double? toolbarHeight;
  final double? leadingWidth;

  const AdminAppBar({
    super.key,
    this.title,
    this.actions,
    this.bottom,
    this.leading,
    this.automaticallyImplyLeading = true,
    this.centerTitle,
    this.titleSpacing,
    this.toolbarHeight,
    this.leadingWidth,
  });

  @override
  Size get preferredSize => Size.fromHeight(
    (toolbarHeight ?? kToolbarHeight) + (bottom?.preferredSize.height ?? 0),
  );

  @override
  Widget build(BuildContext context) {
    return AppBar(
      leading: leading,
      automaticallyImplyLeading: automaticallyImplyLeading,
      title: title == null
          ? null
          : IconTheme.merge(
              data: const IconThemeData(color: AdminChrome.cream),
              child: DefaultTextStyle.merge(
                style: GoogleFonts.poppins(
                  color: AdminChrome.cream,
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                ),
                child: title!,
              ),
            ),
      actions: actions,
      bottom: bottom,
      centerTitle: centerTitle ?? false,
      titleSpacing: titleSpacing,
      toolbarHeight: toolbarHeight,
      leadingWidth: leadingWidth,
      backgroundColor: AdminChrome.ink,
      foregroundColor: AdminChrome.cream,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      iconTheme: const IconThemeData(color: AdminChrome.cream),
      actionsIconTheme: const IconThemeData(color: AdminChrome.cream),
      systemOverlayStyle: const SystemUiOverlayStyle(
        statusBarColor: AdminChrome.ink,
        statusBarIconBrightness: Brightness.light,
        statusBarBrightness: Brightness.dark,
      ),
    );
  }
}
