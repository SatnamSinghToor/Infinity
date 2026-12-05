import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/system_bars_service.dart';
import '../widgets/app_lifecycle_recovery.dart';

/// The system-bar style every Infinity screen sits in: a white navigation
/// bar with dark icons, no divider, no contrast scrim.
const SystemUiOverlayStyle kAppOverlayStyle = SystemUiOverlayStyle(
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
);

/// What every entrypoint wraps its `MaterialApp.builder` child in: the
/// lifecycle recovery, the overlay style, and a white strip under the gesture
/// bar so the last pixels of a screen never show through it. One function
/// so the full app and the Rider app cannot drift apart in the frame they
/// put their screens in.
Widget appChrome(BuildContext context, Widget? child) {
  if (child == null) return const SizedBox.shrink();
  SystemBars.apply();
  final strip = MediaQuery.of(context).viewInsets.bottom > 0
      ? 0.0
      : MediaQuery.of(context).viewPadding.bottom;
  return AppLifecycleRecovery(
    child: AnnotatedRegion<SystemUiOverlayStyle>(
      value: kAppOverlayStyle,
      child: Stack(
        children: [
          Positioned.fill(child: child),
          if (strip > 0)
            Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              height: strip,
              child: const ColoredBox(color: Colors.white),
            ),
        ],
      ),
    ),
  );
}
