import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import '../widgets/app_network_image.dart';
import 'dart:ui';

import 'package:flutter/material.dart';
import 'package:infinity/l10n/app_localizations.dart';
import 'package:infinity/diwali/diwali_home.dart';
import 'package:infinity/holi/holi_home.dart';
import 'package:infinity/navratri/navratri_home.dart';
import 'package:infinity/eid/eid_home.dart';
import 'package:infinity/christmas/christmas_home.dart';
import 'package:infinity/ganesh/ganesh_home.dart';
import 'package:infinity/raksha/raksha_home.dart';
import 'package:infinity/janmashtami/janmashtami_home.dart';
import 'package:infinity/makarsankranti/makarsankranti_home.dart';
import 'package:infinity/onam/onam_home.dart';
import 'package:infinity/baisakhi/baisakhi_home.dart';
import 'package:infinity/mahashivratri/mahashivratri_home.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:provider/provider.dart';

import '../models/festival.dart';
import '../models/product.dart';
import '../providers/cart_provider.dart';
import '../providers/delivery_eta_provider.dart';
import '../providers/notification_provider.dart';
import '../providers/order_provider.dart';
import '../providers/product_provider.dart';
import '../providers/auth_provider.dart';
import '../services/supabase_service.dart';
import '../utils/constants.dart';
import '../utils/format.dart';
import '../widgets/category_icon_tab.dart';
import '../widgets/chip_store_sections.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import '../widgets/delivery_address_sheet.dart';
import '../widgets/edit_badge.dart';
import '../widgets/edit_tools.dart';
import '../widgets/home_brand_store_sections.dart';
import '../widgets/festival_sections.dart';
import '../widgets/home_all_sections.dart';
import '../widgets/night_sky.dart';
import '../widgets/product_card.dart';
import '../widgets/product_grid_skeleton.dart';
import '../widgets/voice_search_button.dart';
import '../widgets/voice_search_sheet.dart';
import 'auth/login_screen.dart';
import 'notifications_screen.dart';
import 'product_detail_screen.dart';
import 'search_screen.dart';
import 'main_shell.dart';
import 'category_listing_screen.dart';
import '../widgets/pressable.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _promoPage = 0;

  bool _promoDriftOn = true;
  bool _homeOnTop = true;

  static const _promoSlide = Duration(milliseconds: 650);
  static const _promoRest = Duration(seconds: 3);

  DateTime _promoHoldUntil = DateTime(0);

  static const _promoStart = 10000;

  static const _promoFraction = 0.6;
  static const _promoGap = 5.0;
  static const _promoSideScale = 0.9;
  late final PageController _promoController;

  static List<({String title, String subtitle})> _promoSlides(
    AppLocalizations l10n,
  ) =>
      [
        (
          title: l10n.homeFreeDelivery,
          subtitle: l10n.homeFreeDeliveryAbove(
              formatRupees(OrderProvider.freeDeliveryThreshold)),
        ),
      ];

  List<Map<String, dynamic>> _banners = [];

  bool _night = NightSky.active;
  Timer? _clock;

  List<Festival> _festivals = [];
  Festival? _festival;

  bool _festivalNear = false;

  bool get _onFestivalTab =>
      context.read<ProductProvider>().selectedCategory ==
      FestivalSections.category;

  bool get _onDiwaliTab =>
      _festivalHome != null;

  Widget? get _festivalHome {
    switch (context.read<ProductProvider>().selectedCategory) {
      case 'Diwali':
        return const DiwaliHomePage(showBottomNav: false);
      case 'Holi':
        return const HoliHomePage(showBottomNav: false);
      case 'Navratri':
        return const NavratriHomePage(showBottomNav: false);
      case 'Ganesh Chaturthi':
        return const GaneshHomePage(showBottomNav: false);
      case 'Janmashtami':
        return const JanmashtamiHomePage(showBottomNav: false);
      case 'Raksha Bandhan':
        return const RakshaHomePage(showBottomNav: false);
      case 'Eid':
        return const EidHomePage(showBottomNav: false);
      case 'Christmas':
        return const ChristmasHomePage(showBottomNav: false);
      case 'Makar Sankranti':
        return const MakarSankrantiHomePage(showBottomNav: false);
      case 'Onam':
        return const OnamHomePage(showBottomNav: false);
      case 'Baisakhi':
        return const BaisakhiHomePage(showBottomNav: false);
      case 'Maha Shivratri':
        return const MahaShivratriHomePage(showBottomNav: false);
      default:
        return null;
    }
  }

  bool get _dark => _night && !_onFestivalTab;

  static const _festivalChipNames = {
    'Diwali',
    'Holi',
    'Navratri',
    'Ganesh Chaturthi',
    'Janmashtami',
    'Raksha Bandhan',
    'Eid',
    'Christmas',
    'Makar Sankranti',
    'Onam',
    'Baisakhi',
    'Maha Shivratri',
  };

  List<HomeChip> get _visibleChips {
    final now = DateTime.now();
    final activeFestivals = _festivals
        .where((f) => f.isNear(now))
        .map((f) => f.chipLabel.toLowerCase())
        .toSet();
    final chips = homeChips;
    return chips.where((c) {
      if (c.name == FestivalSections.category) return _festivalNear;
      if (_festivalChipNames.contains(c.name)) {
        return activeFestivals.contains(c.name.toLowerCase());
      }
      return true;
    }).toList();
  }

  Widget _fixedText(BuildContext context, Widget child) => MediaQuery(
        data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
        child: child,
      );

  StoreTheme get _storeTheme =>
      StoreTheme.of(context.read<ProductProvider>().selectedCategory);

  bool get _storePage {
    final provider = context.read<ProductProvider>();
    final chip = provider.selectedCategory;
    if (chip == 'All' ||
        chip == FestivalSections.category ||
        provider.selectedBrand != null ||
        provider.searchQuery.isNotEmpty) {
      return false;
    }
    return ChipStoreSections.hasStore(provider, chip);
  }

  @override
  void initState() {
    super.initState();
    _clock = Timer.periodic(const Duration(minutes: 1), (_) {
      final night = NightSky.active;
      final festival = Festival.current(_festivals);
      final near = _festivals.any((f) => f.isNear(DateTime.now()));
      if (mounted &&
          (night != _night || festival != _festival || near != _festivalNear)) {
        setState(() {
          _night = night;
          _festival = festival;
          _festivalNear = near;
        });
      }
    });
    NightSky.forced.addListener(_themeChanged);
    _promoController = PageController(
      viewportFraction: _promoFraction,
      initialPage: _promoStart,
    );
    _promoPage = _promoStart;
    unawaited(_driftOffers());
    _watchBanners();
    _loadFestivals();
  }

  void _themeChanged() {
    if (mounted) setState(() => _night = NightSky.active);
  }

  Future<void> _loadFestivals() async {
    try {
      final rows = await SupabaseService.client
          .from('festivals')
          .select()
          .eq('is_active', true);
      final all = [
        for (final row in rows)
          Festival.fromMap(Map<String, dynamic>.from(row)),
      ];
      if (mounted) {
        setState(() {
          _festivals = all;
          _festival = Festival.current(all);
          _festivalNear = all.any((f) => f.isNear(DateTime.now()));
        });
      }
    } catch (_) {
    }
  }

  StreamSubscription<List<Map<String, dynamic>>>? _bannerWatch;

  void _watchBanners() {
    _bannerWatch = SupabaseService.client
        .from('banners')
        .stream(primaryKey: ['id'])
        .eq('is_active', true)
        .order('sort_order')
        .listen(
          _applyBannerRows,
          onError: (Object e) => debugPrint('Banner watch failed: $e'),
        );
  }

  Future<void> _loadBanners() async {
    try {
      final rows = await SupabaseService.client
          .from('banners')
          .select(
            'id, sort_order, image_url, link_type, link_id, title, subtitle, cta_label, '
            'color_from, color_to, accent_color, product_image_urls',
          )
          .eq('is_active', true)
          .order('sort_order');
      await _applyBannerRows(List<Map<String, dynamic>>.from(rows));
    } catch (_) {
    }
  }

  Future<void> _applyBannerRows(List<Map<String, dynamic>> rows) async {
    final checks = await Future.wait(
      rows.map(
        (row) => row['title'] != null
            ? Future.value(true)
            : _bannerLoads(row['image_url'] as String?),
      ),
    );
    final working = <Map<String, dynamic>>[
      for (var i = 0; i < rows.length; i++)
        if (checks[i]) Map<String, dynamic>.from(rows[i]),
    ];
    if (mounted) setState(() => _banners = working);
  }

  Future<bool> _bannerLoads(String? url) async {
    if (url == null || url.isEmpty || !mounted) return false;
    if (url.startsWith('asset:')) return true;
    var failed = false;
    try {
      await precacheImage(
        CachedNetworkImageProvider(url),
        context,
        onError: (_, __) => failed = true,
      ).timeout(const Duration(seconds: 8));
    } catch (_) {
      return false;
    }
    return !failed;
  }

  Widget _bannerPicture(String url) {
    if (url.startsWith('asset:')) {
      return Image.asset(
        url.substring(6),
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Container(color: AppConstants.accentColor),
      );
    }
    return ColoredBox(
      color: Colors.white,
      child: AppNetworkImage(
        url,
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) =>
            Container(color: AppConstants.accentColor),
      ),
    );
  }

  List<Color>? _bannerTint(Map<String, dynamic> banner) {
    final colors = <Color>[];
    for (final value in [banner['color_from'], banner['color_to']]) {
      final hex = (value as String?)?.replaceFirst('#', '').trim() ?? '';
      if (hex.length != 6) return null;
      final parsed = int.tryParse('FF$hex', radix: 16);
      if (parsed == null) return null;
      colors.add(Color(parsed));
    }
    return [
      colors[0],
      Color.lerp(colors[1], AppConstants.primaryColor, 0.2)!,
    ];
  }

  void _onBannerTap(Map<String, dynamic> banner) {
    if (banner['link_type'] == 'category' && banner['link_id'] != null) {
      final parts = (banner['link_id'] as String).split('|');
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => CategoryListingScreen(
            title: parts.first,
            initialCategory: parts.length > 1 ? parts[1] : null,
          ),
        ),
      );
      return;
    }
    if (banner['link_type'] == 'product' && banner['link_id'] != null) {
      Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) =>
              ProductDetailScreen(productId: banner['link_id'] as String),
        ),
      );
    }
  }

  @override
  void dispose() {
    NightSky.forced.removeListener(_themeChanged);
    _promoDriftOn = false;
    _clock?.cancel();
    _bannerWatch?.cancel();
    _promoController.dispose();
    super.dispose();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _homeOnTop = ModalRoute.of(context)?.isCurrent ?? true;
  }

  Future<void> _driftOffers() async {
    while (mounted && _promoDriftOn) {
      await Future<void>.delayed(_promoRest);
      if (!mounted || !_promoDriftOn) return;
      if (!_homeOnTop || MainShell.tab.value != MainShell.home) continue;
      if (DateTime.now().isBefore(_promoHoldUntil)) continue;
      if (!_promoController.hasClients) continue;
      final position = _promoController.position;
      if (!position.haveDimensions || position.isScrollingNotifier.value) {
        continue;
      }
      final page = _promoController.page;
      if (page == null) continue;
      await _promoController.animateToPage(
        page.round() + 1,
        duration: _promoSlide,
        curve: Curves.easeInOutCubic,
      );
    }
  }

  void _onPromoTap(int index, VoidCallback open) {
    final page = _promoController.hasClients ? _promoController.page : null;
    if (page != null && (page - index).abs() > 0.5) {
      _promoController.animateToPage(
        index,
        duration: _promoSlide,
        curve: Curves.easeInOutCubic,
      );
      return;
    }
    open();
  }

  @override
  Widget build(BuildContext context) {
    final productProvider = Provider.of<ProductProvider>(context);
    final cartProvider = Provider.of<CartProvider>(context);
    final authProvider = Provider.of<AuthProvider>(context);
    final statusBarHeight = MediaQuery.of(context).padding.top;
    final pillRoom = cartProvider.itemCount > 0 ? 70.0 : 0.0;

    if (_onDiwaliTab) return _buildDiwaliTab(context, _festivalHome!);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: _dark ? Brightness.light : Brightness.dark,
        statusBarBrightness: _dark ? Brightness.dark : Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: AppConstants.backgroundColor,
        floatingActionButton: Padding(
          padding: EdgeInsets.only(
            bottom: 96 + MediaQuery.of(context).padding.bottom,
          ),
          child: const EditModeSwitch(),
        ),
        body: RefreshIndicator(
          onRefresh: productProvider.reload,
          child: CustomScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                floating: false,
                toolbarHeight: 0,
                automaticallyImplyLeading: false,
                backgroundColor: _dark
                    ? const Color(0xFF2B3347)
                    : _onFestivalTab
                        ? (_festival?.colorFrom ?? const Color(0xFFFFD9A8))
                        : _storePage
                            ? _storeTheme.header
                            : const Color(0xFFFFE7A1),
                elevation: 0,
                expandedHeight: 65 + 126 + statusBarHeight,
                flexibleSpace: FlexibleSpaceBar(
                  background: _fixedText(
                    context,
                    _buildCollapsibleTop(context, authProvider, cartProvider),
                  ),
                ),
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(50 + 92),
                  child: _fixedText(
                    context,
                    Column(
                      children: [
                        _buildSearchBar(context),
                        _buildCategoryStrip(productProvider),
                      ],
                    ),
                  ),
                ),
              ),
              if (!_onFestivalTab && !_storePage)
                SliverToBoxAdapter(
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.only(top: 4, bottom: 12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: _dark
                            ? const [Color(0xFFF6F7FB), Color(0xFFFAF5EE)]
                            : const [Color(0xFFFFE7A1), Color(0xFFFFF7D8)],
                      ),
                    ),
                    child: _buildPromoCarousel(),
                  ),
                ),
              if (!_onFestivalTab && !_storePage) ...const [
                SliverToBoxAdapter(child: SizedBox(height: 6)),
                SliverToBoxAdapter(child: HomeBrandsSection()),
              ],
              if (productProvider.selectedCategory == 'All' &&
                  productProvider.selectedBrand == null &&
                  productProvider.searchQuery.isEmpty &&
                  productProvider.allProducts.isNotEmpty)
                ...HomeAllSections.slivers(context)
              else if (_onFestivalTab &&
                  productProvider.selectedBrand == null &&
                  productProvider.searchQuery.isEmpty)
                SliverToBoxAdapter(
                  child: FestivalSections(
                    festival: _festival,
                    onEdited: _loadFestivals,
                  ),
                )
              else if (_storePage)
                SliverToBoxAdapter(
                  child: ChipStoreSections(
                      category: productProvider.selectedCategory),
                )
              else ...[
                SliverToBoxAdapter(child: _buildProductCount(productProvider)),
                const SliverToBoxAdapter(child: SizedBox(height: 8)),
                _buildProductGrid(productProvider),
              ],
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 96 + pillRoom + MediaQuery.of(context).padding.bottom,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildDiwaliTab(BuildContext context, Widget storefront) {
    final provider = context.read<ProductProvider>();
    final chips = _visibleChips;
    final l10n = AppLocalizations.of(context);
    final padding = MediaQuery.paddingOf(context);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.white,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarDividerColor: Colors.transparent,
        systemNavigationBarContrastEnforced: false,
      ),
      child: Scaffold(
        backgroundColor: Colors.white,
        body: Column(
          children: [
            SafeArea(
              bottom: false,
              child: _fixedText(
                context,
                Container(
                  height: 84,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(color: Color(0xFFEEE9DC)),
                    ),
                  ),
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    itemCount: chips.length + 1,
                    itemBuilder: (context, index) {
                      if (index == chips.length) {
                        return CategoryIconTab(
                          label: l10n.homeSeeAll,
                          icon: LucideIcons300.layoutGrid,
                          accent: const Color(0xFF6B7280),
                          isSelected: false,
                          onTap: () => MainShell.tab.value =
                              MainShell.categories,
                        );
                      }
                      final chip = chips[index];
                      return CategoryIconTab(
                        label: chip.name,
                        icon: chip.icon,
                        accent: chip.accent,
                        isSelected: provider.selectedCategory == chip.name,
                        onTap: () {
                          provider.setBrand(null);
                          provider.setCategory(chip.name);
                        },
                      );
                    },
                  ),
                ),
              ),
            ),
            Expanded(
              child: MediaQuery(
                data: MediaQuery.of(context).copyWith(
                  padding: padding.copyWith(top: 0),
                ),
                child: storefront,
              ),
            ),
          ],
        ),
      ),
    );
  }

  List<Widget> _etaLines(DeliveryEtaProvider eta) {
    final l10n = AppLocalizations.of(context);
    final ink = _dark ? Colors.white : AppConstants.textPrimaryColor;
    final String small;
    final String big;
    switch (eta.status) {
      case DeliveryStatus.ok:
        small = l10n.homeEtaDeliveryIn;
        big = eta.label ?? '';
      case DeliveryStatus.noLocation:
        small = l10n.homeEtaDeliveryTime;
        big = l10n.homeEtaSetAddress;
      case DeliveryStatus.noStore:
        small = l10n.homeEtaDelivery;
        big = l10n.homeEtaFromLocal;
      case DeliveryStatus.outOfRange:
        small = eta.storeName == null
            ? l10n.homeEtaDelivery
            : l10n.homeEtaNearestStore(eta.storeName!);
        big = l10n.homeEtaOutOfRange;
    }
    final ok = eta.status == DeliveryStatus.ok;
    return [
      Text(
        small,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.poppins(
          fontSize: 12,
          height: 1.2,
          fontWeight: FontWeight.w500,
          color: ink.withOpacity(_dark ? 0.85 : 0.7),
        ),
      ),
      const SizedBox(height: 2),
      Row(
        children: [
          Flexible(
            child: Text(
              big,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: GoogleFonts.poppins(
                fontSize: ok ? 22 : 19,
                height: 1.2,
                fontWeight: FontWeight.w600,
                color: ink,
              ),
            ),
          ),
          if (ok && eta.distanceLabel != null) ...[
            const SizedBox(width: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: _dark
                    ? Colors.white.withOpacity(0.18)
                    : const Color(0xFF1E88E5).withOpacity(0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                eta.distanceLabel!,
                style: GoogleFonts.poppins(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: _dark ? Colors.white : const Color(0xFF1565C0),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ],
      ),
    ];
  }

  Widget _buildCollapsibleTop(
    BuildContext context,
    AuthProvider authProvider,
    CartProvider cartProvider,
  ) {
    final statusBarHeight = MediaQuery.of(context).padding.top;
    const belowHeight = 50.0 + 92;
    return LayoutBuilder(builder: (context, box) {
      final total = box.maxHeight.isFinite ? box.maxHeight : 220.0;
      return Container(
        decoration: BoxDecoration(
          gradient: _dark
              ? const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Color(0xFF151B2B),
                    Color(0xFF2B3347),
                    Color(0xFF465067),
                  ],
                )
              : _onFestivalTab
                  ? LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        _festival?.colorFrom ?? const Color(0xFFFFD9A8),
                        _festival?.colorTo ?? const Color(0xFFFFF1DE),
                      ],
                    )
                  : _storePage
                      ? LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [_storeTheme.header, _storeTheme.header],
                        )
                      : AppConstants.homeHeaderGradient,
          borderRadius: (_onFestivalTab || _storePage)
              ? BorderRadius.zero
              : const BorderRadius.only(
                  bottomLeft: Radius.circular(26),
                  bottomRight: Radius.circular(26),
                ),
        ),
        child: Stack(
          children: [
            if (_dark)
              Positioned(
                left: 0,
                right: 0,
                top: 0,
                height: total - belowHeight + 30,
                child: const NightSkyAnimation(),
              ),
            Padding(
              padding: EdgeInsets.fromLTRB(30, 6 + statusBarHeight, 21, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children:
                              _etaLines(context.watch<DeliveryEtaProvider>()),
                        ),
                      ),
                      _headerIconButton(
                        icon: Iconsax.notification,
                        badgeCount:
                            context.watch<NotificationProvider>().unreadCount,
                        onTap: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => authProvider.isLoggedIn
                                ? const NotificationsScreen()
                                : const LoginScreen(),
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Pressable(
                          child: GestureDetector(
                        onTap: () => MainShell.tab.value = MainShell.cart,
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            _headerIconButton(
                              icon: Iconsax.shopping_cart_copy,
                              onTap: null,
                            ),
                            if (cartProvider.itemCount > 0)
                              Positioned(
                                right: -3,
                                top: -3,
                                child: Container(
                                  padding: const EdgeInsets.all(3),
                                  decoration: BoxDecoration(
                                    color: AppConstants.dangerColor,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                        color: Colors.white, width: 1.5),
                                  ),
                                  constraints: const BoxConstraints(
                                    minWidth: 16,
                                    minHeight: 16,
                                  ),
                                  child: Text(
                                    '${cartProvider.itemCount}',
                                    textAlign: TextAlign.center,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w600,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      )),
                    ],
                  ),
                ],
              ),
            ),
            Positioned(
              left: 30,
              right: 21,
              bottom: belowHeight + 8,
              child:
                  Pressable(
                      child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () => showDeliveryAddressSheet(context),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        authProvider.address.isNotEmpty
                            ? authProvider.address
                            : AppLocalizations.of(context).homeAddressHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: _dark
                              ? Colors.white
                              : AppConstants.textPrimaryColor
                                  .withOpacity(0.85),
                        ),
                      ),
                    ),
                    SizedBox(
                      width: 36,
                      child: Icon(
                        Iconsax.location_copy,
                        size: 20,
                        color: _dark
                            ? Colors.white
                            : AppConstants.textPrimaryColor,
                      ),
                    ),
                  ],
                ),
              )),
            ),
          ],
        ),
      );
    });
  }

  String _searchHint(ProductProvider provider) {
    final names = <String>[];
    for (final p in provider.allProducts) {
      final name = p.name.trim();
      if (name.isEmpty || name.length > 14) continue;
      if (names.any((n) => n.toLowerCase() == name.toLowerCase())) continue;
      names.add(name);
      if (names.length == 3) break;
    }
    final l10n = AppLocalizations.of(context);
    return names.isEmpty
        ? l10n.homeSearchProducts
        : l10n.homeSearchFor(names.join(', '));
  }

  Widget _buildSearchBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 4),
      child: Row(
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SearchScreen()),
                );
              },
              child: Container(
                height: VoiceSearchButton.size,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(VoiceSearchButton.radius),
                  border: Border.all(
                    color: VoiceSearchButton.borderColor,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Iconsax.search_normal_1_copy,
                      color: Colors.grey[600],
                      size: 20,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _searchHint(context.watch<ProductProvider>()),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.poppins(
                          color: Colors.grey[600],
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          VoiceSearchButton(onTap: () => _openVoiceSearch(context)),
        ],
      ),
    );
  }

  Future<void> _openVoiceSearch(BuildContext context) async {
    final result = await showVoiceSearchSheet(context);
    if (result == null || !context.mounted) return;
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => result.photo
            ? SearchScreen(photoSource: result.photoSource)
            : SearchScreen(initialTerms: result.terms),
      ),
    );
  }

  Widget _headerIconButton({
    required IconData icon,
    VoidCallback? onTap,
    int badgeCount = 0,
  }) {
    return Pressable(
        child: GestureDetector(
      onTap: onTap,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Container(
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: _dark
                  ? Colors.white.withOpacity(0.16)
                  : Colors.white.withOpacity(0.55),
            ),
            child: Icon(
              icon,
              color: _dark ? Colors.white : AppConstants.textPrimaryColor,
              size: 20,
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: const BoxDecoration(
                  color: AppConstants.dangerColor,
                  shape: BoxShape.circle,
                ),
                constraints: const BoxConstraints(
                  minWidth: 16,
                  minHeight: 16,
                ),
                child: Text(
                  badgeCount > 9 ? '9+' : '$badgeCount',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
        ],
      ),
    ));
  }

  Widget _buildCategoryStrip(ProductProvider productProvider) {
    final l10n = AppLocalizations.of(context);
    final chips = _visibleChips;
    return Container(
      decoration: _dark
          ? const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Color(0x00E9EBF3),
                  Color(0xFFE9EBF3),
                  Color(0xFFF6F7FB)
                ],
                stops: [0, 0.35, 1],
              ),
            )
          : null,
      padding: const EdgeInsets.only(top: 6, bottom: 2),
      child: SizedBox(
        height: 84,
        child: ListView.builder(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          itemCount: chips.length + 1,
          itemBuilder: (context, index) {
            if (index == chips.length) {
              return CategoryIconTab(
                label: l10n.homeSeeAll,
                icon: LucideIcons300.layoutGrid,
                accent: const Color(0xFF6B7280),
                isSelected: false,
                onTap: () => MainShell.tab.value = MainShell.categories,
              );
            }
            final chip = chips[index];
            final tab = CategoryIconTab(
              label: chip.name == FestivalSections.category
                  ? (_festival?.chipLabel ?? chip.name)
                  : chip.name,
              icon: chip.icon,
              accent: chip.accent,
              isSelected: productProvider.selectedCategory == chip.name,
              onTap: () {
                productProvider.setBrand(null);
                productProvider.setCategory(chip.name);
              },
            );
            if (chip.name == 'All') return tab;
            final festival = _festival;
            if (chip.name == FestivalSections.category && festival != null) {
              return FestivalEditPencil(
                festival: festival,
                onChanged: _loadFestivals,
                child: tab,
              );
            }
            return CategoryEditPencil(name: chip.name, child: tab);
          },
        ),
      ),
    );
  }

  Widget _buildPromoCarousel() {
    final cardHeight =
        (MediaQuery.of(context).size.width * _promoFraction - 2 * _promoGap) *
            1.1;
    final l10n = AppLocalizations.of(context);
    final slideCount = _promoSlideCount(l10n);
    return Column(
      children: [
        SizedBox(
          height: cardHeight,
          child: Listener(
            onPointerDown: (_) => _promoHoldUntil =
                DateTime.now().add(const Duration(seconds: 6)),
            child: PageView.builder(
              controller: _promoController,
              itemCount: null,
              onPageChanged: (page) => _promoPage = page,
              itemBuilder: (context, index) => _focusScaled(
                index,
                Builder(builder: (context) {
                  final i = index % slideCount;
                  if (_banners.isNotEmpty) {
                    final banner = _banners[i];
                    if (banner['title'] != null) {
                      final raw = banner['product_image_urls'] as List? ?? [];
                      var photo = '';
                      for (final u in raw.whereType<String>()) {
                        if (u.isNotEmpty) {
                          photo = u;
                          break;
                        }
                      }
                      var cta = banner['cta_label'] as String?;
                      if (cta == null || cta.isEmpty) cta = l10n.homeShopNow;
                      const pad = EdgeInsets.symmetric(horizontal: _promoGap);
                      return Padding(
                        padding: pad,
                        child: PictureCard(
                          accent: AppConstants.primaryColor,
                          card: PictureCardData(
                            title: banner['title'] as String,
                            subtitle: banner['subtitle'] as String? ?? '',
                            imageUrl: photo,
                            ctaLabel: cta,
                            tint: _bannerTint(banner),
                            onTap: () =>
                                _onPromoTap(index, () => _onBannerTap(banner)),
                          ),
                        ),
                      );
                    }
                    return GestureDetector(
                      onTap: () =>
                          _onPromoTap(index, () => _onBannerTap(banner)),
                      child: Container(
                        margin:
                            const EdgeInsets.symmetric(horizontal: _promoGap),
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(10),
                          boxShadow: [
                            BoxShadow(
                              color: AppConstants.primaryColor
                                  .withOpacity(0.2),
                              blurRadius: 16,
                              offset: const Offset(0, 8),
                            ),
                          ],
                        ),
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: _bannerPicture(banner['image_url'] as String),
                        ),
                      ),
                    );
                  }
                  final slide = _promoSlides(l10n)[i];
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: _promoGap),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      gradient: const LinearGradient(
                        begin: Alignment.bottomRight,
                        end: Alignment.topLeft,
                        colors: [
                          AppConstants.blackColor,
                          Color(0xFFB84A00),
                          AppConstants.accentColor,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color:
                              AppConstants.primaryColor.withOpacity(0.35),
                          blurRadius: 20,
                          offset: const Offset(0, 10),
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(10),
                      child: Stack(
                        children: [
                          Positioned(
                            right: -20,
                            top: -20,
                            child: ImageFiltered(
                              imageFilter:
                                  ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                              child: Container(
                                width: 100,
                                height: 100,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withOpacity(0.35),
                                ),
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(18),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        slide.title,
                                        style: GoogleFonts.poppins(
                                          color: Colors.white,
                                          fontSize: 18,
                                          fontWeight: FontWeight.w600,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        slide.subtitle,
                                        style: GoogleFonts.poppins(
                                          color: Colors.white
                                              .withOpacity(0.9),
                                          fontSize: 13,
                                          fontWeight: FontWeight.w500,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                  ),
                                ),
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.22),
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: const Icon(
                                    Iconsax.discount_shape_copy,
                                    color: Colors.white,
                                    size: 26,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        AnimatedBuilder(
          animation: _promoController,
          builder: (context, _) => Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(slideCount, (index) {
              final isActive = index == _promoDot(l10n);
              return AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                margin: const EdgeInsets.symmetric(horizontal: 3),
                width: isActive ? 18 : 6,
                height: 6,
                decoration: BoxDecoration(
                  color: isActive
                      ? AppConstants.primaryColor
                      : AppConstants.primaryColor.withOpacity(0.25),
                  borderRadius: BorderRadius.circular(3),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  int _promoSlideCount(AppLocalizations l10n) =>
      _banners.isNotEmpty ? _banners.length : _promoSlides(l10n).length;

  int _promoDot(AppLocalizations l10n) {
    final count = _promoSlideCount(l10n);
    if (_promoController.hasClients &&
        _promoController.position.haveDimensions) {
      final page = _promoController.page;
      if (page != null) return page.round() % count;
    }
    return _promoPage % count;
  }

  Widget _focusScaled(int index, Widget child) {
    return AnimatedBuilder(
      animation: _promoController,
      builder: (context, child) {
        var page = _promoPage.toDouble();
        if (_promoController.hasClients &&
            _promoController.position.haveDimensions) {
          page = _promoController.page ?? page;
        }
        final t = (1 - (page - index).abs()).clamp(0.0, 1.0);
        return Transform.scale(
          scale: _promoSideScale + (1 - _promoSideScale) * t,
          child: child,
        );
      },
      child: BannerEditPencil(
        banner: _banners.isEmpty ? null : _banners[index % _banners.length],
        onChanged: _loadBanners,
        child: child,
      ),
    );
  }

  Widget _buildProductCount(ProductProvider productProvider) {
    final l10n = AppLocalizations.of(context);
    final brand = productProvider.selectedBrand;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              l10n.homeProductsFound(productProvider.filteredProducts.length),
              style: GoogleFonts.poppins(
                color: const Color(0xFF757575),
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          if (brand != null)
            InputChip(
              label: Text(brand,
                  style: const TextStyle(fontSize: 12),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis),
              onDeleted: () => productProvider.setBrand(null),
              backgroundColor: AppConstants.primaryColor.withOpacity(0.1),
            ),
        ],
      ),
    );
  }

  Widget _buildGridEmpty(ProductProvider productProvider) {
    final l10n = AppLocalizations.of(context);
    if (productProvider.isLoading) {
      return const Padding(
        padding: EdgeInsets.only(top: 8),
        child: ProductGridSkeleton(itemCount: 4),
      );
    }
    final failed = productProvider.loadFailed;
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 32, 24, 32),
      child: Column(
        children: [
          Icon(
            failed ? Iconsax.wifi_square : Iconsax.box,
            size: 56,
            color: Colors.grey[300],
          ),
          const SizedBox(height: 12),
          Text(
            failed ? l10n.homeLoadFailed : l10n.homeNoProducts,
            style: GoogleFonts.poppins(
              fontSize: 15,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF757575),
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            failed ? l10n.homeLoadFailedBody : l10n.homeNoProductsBody,
            textAlign: TextAlign.center,
            style: GoogleFonts.poppins(fontSize: 12, color: Colors.grey[500]),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          if (failed) ...[
            const SizedBox(height: 14),
            Pressable(
                child: OutlinedButton(
              onPressed: productProvider.reload,
              child: Text(l10n.homeRetry,
                  maxLines: 1, overflow: TextOverflow.ellipsis),
            )),
          ],
        ],
      ),
    );
  }

  Widget _buildProductGrid(ProductProvider productProvider) {
    final products = productProvider.filteredProducts;
    if (products.isEmpty) {
      return SliverToBoxAdapter(child: _buildGridEmpty(productProvider));
    }
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      sliver: SliverLayoutBuilder(
        builder: (context, constraints) {
          return SliverGrid(
            gridDelegate: ProductCardMetrics.delegate(
              width: constraints.crossAxisExtent,
            ),
            delegate: SliverChildBuilderDelegate(
              (_, index) => _productCell(products[index]),
              childCount: products.length,
            ),
          );
        },
      ),
    );
  }

  Widget _productCell(Product product) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => ProductDetailScreen(productId: product.id),
        ),
      ),
      child: ProductCard(product: product),
    );
  }
}

