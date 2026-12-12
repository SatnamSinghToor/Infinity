import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../services/system_bars_service.dart';
import '../widgets/app_lifecycle_recovery.dart';

const SystemUiOverlayStyle kAppOverlayStyle = SystemUiOverlayStyle(
  systemNavigationBarColor: Colors.white,
  systemNavigationBarIconBrightness: Brightness.dark,
  systemNavigationBarDividerColor: Colors.transparent,
  systemNavigationBarContrastEnforced: false,
);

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
