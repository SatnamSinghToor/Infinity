import 'package:flutter/foundation.dart';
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
  if (kReleaseMode) debugPrint = (String? message, {int? wrapWidth}) {};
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
