import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:infinity/l10n/app_localizations.dart';
import 'package:provider/provider.dart';

import 'app/app_chrome.dart';
import 'app/app_edition.dart';
import 'providers/auth_provider.dart';
import 'providers/notification_provider.dart';
import 'screens/delivery/delivery_dashboard_screen.dart';
import 'screens/splash_screen.dart';
import 'services/analytics.dart';
import 'services/error_reporter.dart';
import 'services/push_service.dart';
import 'theme/app_theme.dart';
import 'utils/app_fonts.dart';

/// Infinity Rider — the delivery partner's app, and nothing else.
///
/// Build it with the `rider` flavour and this file as the target:
///
///     flutter build apk --release --flavor rider -t lib/main_rider.dart \
///         --split-per-abi
///
/// It is the same codebase as `main.dart` with three things left out, and
/// the leaving-out is what makes it small enough for a rider's phone:
///
/// 1. No store. [AppEdition] maps the delivery role only, so `RootRouter`
///    never reaches the shop, the seller tools or the admin console, and the
///    compiler drops them. A customer who signs in here is told which app to
///    install instead.
/// 2. No customer state. Only the sign-in and the notification inbox are
///    provided; the cart, wishlist, orders and wallet are not created, so
///    they cannot be left half-loaded with the last person's data either.
/// 3. No festival art, no walkthrough, no night-sky header. The Android
///    `rider` flavour strips those asset folders from the package (see
///    `android/app/build.gradle`), and this entrypoint never asks for them.
///
/// The heavy native plugins (maps, ML Kit, PDF, payments) still ride along,
/// because they are declared once in `pubspec.yaml` for every target; moving
/// the customer-only ones into their own package is the next step on this
/// road, not this one.
AppEdition riderEdition() => AppEdition(
      name: 'rider',
      homes: {
        UserRole.delivery: () => const DeliveryDashboardScreen(),
      },
      onboarding: false,
      guestBrowsing: false,
    );

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  AppEdition.current = riderEdition();
  ErrorReporter.start();
  Analytics.start();
  await AppFonts.prepare();
  PushService.navigatorKey = GlobalKey<NavigatorState>();
  PushService.start();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
      overlays: SystemUiOverlay.values);
  SystemChrome.setSystemUIOverlayStyle(kAppOverlayStyle);
  runApp(const RiderApp());
}

class RiderApp extends StatelessWidget {
  const RiderApp({super.key});

  @override
  Widget build(BuildContext context) {
    if (!AppEdition.current.isRider) AppEdition.current = riderEdition();
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
      ],
      child: MaterialApp(
        navigatorKey: PushService.navigatorKey,
        title: 'Infinity Rider',
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.light,
        theme: buildAppTheme(),
        builder: appChrome,
        home: const SplashScreen(),
      ),
    );
  }
}
