import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:infinity/l10n/app_localizations.dart';
import 'package:infinity/diwali/diwali_config.dart';
import 'package:infinity/diwali/diwali_home.dart';
import 'package:infinity/holi/holi_config.dart';
import 'package:infinity/holi/holi_home.dart';
import 'package:infinity/navratri/navratri_config.dart';
import 'package:infinity/navratri/navratri_home.dart';
import 'package:infinity/eid/eid_config.dart';
import 'package:infinity/eid/eid_home.dart';
import 'package:infinity/christmas/christmas_config.dart';
import 'package:infinity/christmas/christmas_home.dart';
import 'package:infinity/ganesh/ganesh_config.dart';
import 'package:infinity/ganesh/ganesh_home.dart';
import 'package:infinity/raksha/raksha_config.dart';
import 'package:infinity/raksha/raksha_home.dart';
import 'package:infinity/janmashtami/janmashtami_config.dart';
import 'package:infinity/janmashtami/janmashtami_home.dart';
import 'package:infinity/makarsankranti/makarsankranti_config.dart';
import 'package:infinity/makarsankranti/makarsankranti_home.dart';
import 'package:infinity/onam/onam_config.dart';
import 'package:infinity/onam/onam_home.dart';
import 'package:infinity/baisakhi/baisakhi_config.dart';
import 'package:infinity/baisakhi/baisakhi_home.dart';
import 'package:infinity/mahashivratri/mahashivratri_config.dart';
import 'package:infinity/mahashivratri/mahashivratri_home.dart';
import 'package:provider/provider.dart';
import '../providers/cart_provider.dart';
import '../providers/delivery_eta_provider.dart';
import '../providers/product_provider.dart';
import '../providers/auth_provider.dart';
import '../providers/edit_mode_provider.dart';
import '../providers/order_provider.dart';
import '../providers/wishlist_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/wallet_provider.dart';
import '../services/analytics.dart';
import '../services/deep_link_service.dart';
import '../services/error_reporter.dart';
import '../services/push_service.dart';
import '../services/system_bars_service.dart';
import '../screens/splash_screen.dart';
import '../widgets/night_sky.dart';
import '../widgets/app_lifecycle_recovery.dart';
import '../utils/app_fonts.dart';
import '../theme/app_theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ErrorReporter.start();
  Analytics.start();
  await AppFonts.prepare();
  NightSky.load();
  PushService.navigatorKey = GlobalKey<NavigatorState>();
  PushService.start();
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual,
      overlays: SystemUiOverlay.values);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    systemNavigationBarColor: Colors.white,
    systemNavigationBarIconBrightness: Brightness.dark,
    systemNavigationBarDividerColor: Colors.transparent,
    systemNavigationBarContrastEnforced: false,
  ));
  runApp(const MyApp());
  WidgetsBinding.instance.addPostFrameCallback((_) async {
    try {
      await DeepLinkService.start();
    } catch (error, stack) {
      ErrorReporter.report(error, stack, source: 'deep_link_start');
    }
    DeepLinkService.markAppReady();
  });
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => CartProvider()),
        ChangeNotifierProvider(create: (_) => ProductProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => OrderProvider()),
        ChangeNotifierProvider(create: (_) => WishlistProvider()),
        ChangeNotifierProvider(create: (_) => NotificationProvider()),
        ChangeNotifierProvider(create: (_) => WalletProvider()),
        ChangeNotifierProvider(create: (_) => EditModeProvider()),
        ChangeNotifierProxyProvider2<AuthProvider, ProductProvider,
            DeliveryEtaProvider>(
          create: (_) => DeliveryEtaProvider(),
          update: (_, auth, products, eta) {
            if (eta == null) return DeliveryEtaProvider();
            return eta
              ..setInputs(
                lat: auth.deliveryLat,
                lng: auth.deliveryLng,
                sellersWithProducts: {
                  for (final p in products.allProducts) p.sellerId,
                },
              );
          },
        ),
      ],
      child: MaterialApp(
        navigatorKey: PushService.navigatorKey,
        title: 'Infinity - Quick Store',
        localizationsDelegates: AppLocalizations.localizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        debugShowCheckedModeBanner: false,
        themeMode: ThemeMode.light,
        theme: buildAppTheme(),
        builder: (context, child) {
          if (child == null) return const SizedBox.shrink();
          SystemBars.apply();
          final strip = MediaQuery.of(context).viewInsets.bottom > 0
              ? 0.0
              : MediaQuery.of(context).viewPadding.bottom;
          return AppLifecycleRecovery(
            child: AnnotatedRegion<SystemUiOverlayStyle>(
              value: const SystemUiOverlayStyle(
                systemNavigationBarColor: Colors.white,
                systemNavigationBarIconBrightness: Brightness.dark,
                systemNavigationBarDividerColor: Colors.transparent,
                systemNavigationBarContrastEnforced: false,
              ),
              child: Stack(
                children: [
                  Positioned.fill(child: child),
                  if (strip > 0)
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      height: strip,
                      child: ColoredBox(color: Colors.white),
                    ),
                ],
              ),
            ),
          );
        },
        routes: {
          kDiwaliRoute: (_) => const DiwaliPage(),
          kHoliRoute: (_) => const HoliPage(),
          kNavratriRoute: (_) => const NavratriPage(),
          kEidRoute: (_) => const EidPage(),
          kChristmasRoute: (_) => const ChristmasPage(),
          kGaneshRoute: (_) => const GaneshPage(),
          kRakshaRoute: (_) => const RakshaPage(),
          kJanmashtamiRoute: (_) => const JanmashtamiPage(),
          kMakarSankrantiRoute: (_) => const MakarSankrantiPage(),
          kOnamRoute: (_) => const OnamPage(),
          kBaisakhiRoute: (_) => const BaisakhiPage(),
          kMahaShivratriRoute: (_) => const MahaShivratriPage(),
        },
        home: const SplashScreen(),
      ),
    );
  }
}

