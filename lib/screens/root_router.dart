import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/app_edition.dart';
import '../providers/auth_provider.dart';
import '../providers/cart_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/order_provider.dart';
import '../providers/wallet_provider.dart';
import '../providers/wishlist_provider.dart';
import '../services/push_service.dart';
import '../utils/constants.dart';
import 'auth/login_screen.dart';
import 'onboarding_screen.dart';
import 'wrong_edition_screen.dart';

class RootRouter extends StatefulWidget {
  const RootRouter({super.key});

  @override
  State<RootRouter> createState() => _RootRouterState();
}

class _RootRouterState extends State<RootRouter> {
  String? _syncedUserId;

  bool? _onboardingSeen;

  @override
  void initState() {
    super.initState();
    if (AppEdition.current.onboarding) {
      OnboardingScreen.hasSeen().then((seen) {
        if (mounted) setState(() => _onboardingSeen = seen);
      });
    } else {
      _onboardingSeen = true;
    }
    PushService.onPush = () {
      if (mounted) context.read<NotificationProvider>().loadNotifications();
    };
  }

  void _onOnboardingFinished(bool createAccount) {
    setState(() => _onboardingSeen = true);
  }

  void _onOnboardingSkipped() {
    setState(() => _onboardingSeen = true);
    context.read<AuthProvider>().continueAsGuest();
  }

  void _forgetSignedOutUserData() {
    _syncedUserId = null;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CartProvider?>()?.resetLocal();
      context.read<WishlistProvider?>()?.resetLocal();
      context.read<OrderProvider?>()?.resetLocal();
      context.read<NotificationProvider>().resetLocal();
      context.read<WalletProvider?>()?.resetLocal();
    });
  }

  void _syncUserData(AuthProvider auth) {
    if (!auth.isLoggedIn) {
      _syncedUserId = null;
      return;
    }
    if (_syncedUserId == auth.userId) return;
    _syncedUserId = auth.userId;
    context.read<CartProvider?>()?.loadCart();
    context.read<WishlistProvider?>()?.loadWishlist();
    final orders = context.read<OrderProvider?>();
    if (orders != null) {
      unawaited(OrderProvider.loadPricing());
      orders
        ..loadOrders()
        ..watchAllStatuses();
    }
    unawaited(PushService.askPermission());
    context.read<NotificationProvider>()
      ..loadNotifications()
      ..watchLive();
    context.read<WalletProvider?>()?.loadTransactions();
  }

  @override
  Widget build(BuildContext context) {
    final screen = _screen(context);
    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 380),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.98, end: 1).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(
        key: ValueKey(screen.runtimeType),
        child: screen,
      ),
    );
  }

  Widget _screen(BuildContext context) {
    final auth = context.watch<AuthProvider>();

    if (!auth.initialized) {
      return const Scaffold(
        backgroundColor: AppConstants.backgroundColor,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final edition = AppEdition.current;
    if (!auth.isLoggedIn) {
      if (_syncedUserId != null) _forgetSignedOutUserData();

      final store = edition.homeFor(UserRole.customer);
      if (auth.isGuest && edition.guestBrowsing && store != null) {
        return store();
      }

      if (_onboardingSeen == null) {
        return const Scaffold(
          backgroundColor: AppConstants.backgroundColor,
          body: Center(child: CircularProgressIndicator()),
        );
      }
      if (_onboardingSeen == false) {
        return OnboardingScreen(
          onFinished: _onOnboardingFinished,
          onSkip: _onOnboardingSkipped,
        );
      }
      return const LoginScreen();
    }

    _syncUserData(auth);

    final home = edition.homeFor(auth.role);
    if (home == null) return WrongEditionScreen(role: auth.role);
    return home();
  }
}
