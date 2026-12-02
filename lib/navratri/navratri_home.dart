import 'package:flutter/material.dart';

import 'navratri_config.dart';
import 'navratri_data.dart';
import 'navratri_icons.dart';
import 'navratri_painters.dart';
import 'navratri_product_card.dart';
import 'navratri_reveal.dart';
import 'navratri_sections.dart';
import 'navratri_store.dart';
import 'navratri_theme.dart';
import 'navratri_utils.dart';

/// Standalone route wrapper. Register it as `kNavratriRoute` in the app, or
/// push it with [Navigator]; the same storefront is also embedded directly in
/// the Home tab through [NavratriHomePage].
class NavratriPage extends StatelessWidget {
  const NavratriPage({super.key, this.onNavigate});

  /// Optional host navigation for the bottom bar. `MainShell` supplies this
  /// when the storefront *is* the Home tab, so its four items still reach the
  /// real Categories / Cart / Profile tabs.
  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: NavratriColors.background,
        body: NavratriHomePage(
          showBottomNav: true,
          onNavigate: onNavigate,
        ),
      );
}

/// The festive storefront, complete with sticky header, live search, cart,
/// bottom navigation and back-to-top. Embeddable: when [showBottomNav] is
/// false the host app's own navigation bar remains the only one on screen.
class NavratriHomePage extends StatefulWidget {
  const NavratriHomePage({
    super.key,
    this.showBottomNav = false,
    this.onExit,
    this.onCategoryTap,
    this.onTabTap,
    this.onNavigate,
  });

  final bool showBottomNav;
  final VoidCallback? onExit;
  final ValueChanged<String>? onCategoryTap;
  final ValueChanged<int>? onTabTap;
  final ValueChanged<int>? onNavigate;

  @override
  State<NavratriHomePage> createState() => _NavratriHomePageState();
}

class _NavratriHomePageState extends State<NavratriHomePage> {
  final NavratriStore _store = NavratriStore();
  final ScrollController _scroll = ScrollController();
  final TextEditingController _search = TextEditingController();
  bool _searchOpen = false;
  bool _cartOpen = false;
  int _navIndex = 0;

  @override
  void dispose() {
    _store.dispose();
    _scroll.dispose();
    _search.dispose();
    super.dispose();
  }

  void _openSearch() {
    _search.text = _store.query;
    _search.selection = TextSelection.collapsed(offset: _search.text.length);
    setState(() => _searchOpen = true);
  }

  void _closeSearch() {
    FocusScope.of(context).unfocus();
    _store.setVoiceListening(false);
    setState(() => _searchOpen = false);
  }

  void _openCart() => setState(() => _cartOpen = true);
  void _closeCart() => setState(() => _cartOpen = false);

  void _scrollToTop() {
    _scroll.animateTo(
      0,
      duration: const Duration(milliseconds: 560),
      curve: Curves.easeOutCubic,
    );
  }

  void _notify(String message) {
    ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
    ScaffoldMessenger.maybeOf(context)?.showSnackBar(
      SnackBar(
        content: Text(
          message,
          style: NavratriText.body(12.5, color: Colors.white),
        , maxLines: 1, overflow: TextOverflow.ellipsis),
        behavior: SnackBarBehavior.floating,
        backgroundColor: NavratriColors.primary,
        duration: const Duration(milliseconds: 1700),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
    );
  }

  void _handleCategory(String category) {
    if (widget.onCategoryTap != null) {
      widget.onCategoryTap!(category);
    } else {
      _notify('Browsing $category');
    }
  }

  void _handleTab(int index) {
    if (widget.onTabTap != null) {
      widget.onTabTap!(index);
    } else {
      _notify('${NavratriCatalog.tabs[index].label} edit is coming up');
    }
  }

  void _handleNav(int index) {
    if (widget.onNavigate != null && index != 0) {
      widget.onNavigate!(index);
      return;
    }
    setState(() => _navIndex = index);
    switch (index) {
      case 0:
        _scrollToTop();
        break;
      case 1:
        _notify('Categories are on the Navratri home page');
        break;
      case 2:
        _openCart();
        break;
      case 3:
        _notify('Your profile is a tap away');
        break;
    }
  }

  void _showProduct(NavratriProduct product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => NavratriScope(
        store: _store,
        child: _NavratriProductSheet(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: NavratriScope(
        store: _store,
        child: NavratriRevealScope(
          controller: _scroll,
          child: AnimatedBuilder(
            animation: _store,
            builder: (context, _) => AnimatedBuilder(
              animation: _scroll,
              builder: (context, _) => _buildStack(context),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStack(BuildContext context) {
    final screen = MediaQuery.sizeOf(context);
    final bottomInset = MediaQuery.paddingOf(context).bottom;
    final layout = NavratriLayout(screen.width);
    final offset = _scroll.hasClients ? _scroll.offset : 0.0;
    final sticky = (offset / (layout.heroHeight * 0.72)).clamp(0.0, 1.0);
    final showBackToTop = offset > 900;

    final navHeight = widget.showBottomNav ? 62.0 + bottomInset : 0.0;
    final cartBarHeight = _store.hasCart ? 62.0 : 0.0;

    return Stack(
      children: [
        // Main scrolling body
        Positioned.fill(
          child: NavratriStorefrontBody(
            scrollController: _scroll,
            onSearchTap: _openSearch,
            onCartTap: _openCart,
            onCategoryTap: _handleCategory,
            onTabTap: _handleTab,
            onProductTap: _showProduct,
          ),
        ),

        // Sticky light header
        if (sticky > 0.01)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: IgnorePointer(
              ignoring: sticky < 0.85,
              child: Opacity(
                opacity: sticky,
                child: Transform.translate(
                  offset: Offset(0, -(1 - sticky) * 18),
                  child: _NavratriStickyHeader(
                    onSearchTap: _openSearch,
                    onCartTap: _openCart,
                    onBack: widget.onExit ??
                        (Navigator.canPop(context)
                            ? () => Navigator.of(context).maybePop()
                            : null),
                    cartCount: _store.cartCount,
                  ),
                ),
              ),
            ),
          ),

        // Back to top
        if (showBackToTop)
          Positioned(
            right: 16,
            bottom: navHeight + cartBarHeight + 14,
            child: NavratriCircleButton(
              onTap: _scrollToTop,
              size: 40,
              icon: Icons.keyboard_arrow_up_rounded,
              background: NavratriColors.primary,
              color: Colors.white,
            ),
          ),

        // Sticky cart bar
        if (_store.hasCart)
          Positioned(
            left: 0,
            right: 0,
            bottom: navHeight,
            child: GestureDetector(
              onTap: _openCart,
              child: _NavratriCartBar(store: _store),
            ),
          ),

        // Bottom nav
        if (widget.showBottomNav)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _NavratriBottomNav(
              index: _navIndex,
              cartCount: _store.cartCount,
              bottomInset: bottomInset,
              onTap: _handleNav,
            ),
          ),

        // Cart panel
        _buildCartPanel(screen.height, bottomInset),

        // Search overlay
        if (_searchOpen)
          Positioned.fill(
            child: _NavratriSearchOverlay(
              controller: _search,
              onClose: _closeSearch,
              onProductTap: _showProduct,
            ),
          ),
      ],
    );
  }

  Widget _buildCartPanel(double screenHeight, double bottomInset) {
    const height = 500.0;
    return Stack(
      children: [
        if (_cartOpen)
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeCart,
              child: ColoredBox(color: Colors.black.withAlpha(107)),
            ),
          ),
        AnimatedPositioned(
          duration: const Duration(milliseconds: 340),
          curve: Curves.easeOutCubic,
          left: 0,
          right: 0,
          bottom: _cartOpen ? 0 : -height - 40,
          height: height,
          child: IgnorePointer(
            ignoring: !_cartOpen,
            child: _NavratriCartPanel(
              store: _store,
              bottomInset: bottomInset,
              onClose: _closeCart,
            ),
          ),
        ),
      ],
    );
  }
}

// STICKY HEADER
class _NavratriStickyHeader extends StatelessWidget {
  const _NavratriStickyHeader({
    required this.onSearchTap,
    required this.onCartTap,
    required this.cartCount,
    this.onBack,
  });

  final VoidCallback onSearchTap;
  final VoidCallback onCartTap;
  final int cartCount;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    final store = NavratriScope.of(context);
    return Material(
      color: Colors.white,
      elevation: 3,
      shadowColor: const Color(0x33000000),
      child: Padding(
        padding: EdgeInsets.fromLTRB(14, top + 8, 14, 9),
        child: Row(
          children: [
            if (onBack != null)
              GestureDetector(
                onTap: onBack,
                child: const Padding(
                  padding: EdgeInsets.only(right: 10),
                  child: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: NavratriColors.primary),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.only(right: 10),
                child: Icon(Icons.location_on_outlined, size: 19, color: NavratriColors.primary),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'DELIVERING TO',
                    style: NavratriText.body(8.5, color: NavratriColors.muted, weight: FontWeight.w700, letterSpacing: 1),
                  ),
                  Text(
                    store.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: NavratriText.body(12, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            GestureDetector(
              onTap: onSearchTap,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(color: NavratriColors.background, borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.search_rounded, size: 20, color: NavratriColors.primary),
              ),
            ),
            const SizedBox(width: 8),
            GestureDetector(
              onTap: onCartTap,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: NavratriColors.background, borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.local_mall_outlined, size: 20, color: NavratriColors.primary),
                  ),
                  if (cartCount > 0)
                    Positioned(
                      right: -3,
                      top: -3,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(color: NavratriColors.zomato, shape: BoxShape.circle),
                        child: Text('$cartCount', style: NavratriText.body(9, color: Colors.white, weight: FontWeight.w800)),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// BOTTOM NAV
class _NavratriBottomNav extends StatelessWidget {
  const _NavratriBottomNav({
    required this.index,
    required this.cartCount,
    required this.bottomInset,
    required this.onTap,
  });

  final int index;
  final int cartCount;
  final double bottomInset;
  final ValueChanged<int> onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        elevation: 12,
        shadowColor: const Color(0x22000000),
        child: Padding(
          padding: EdgeInsets.only(bottom: bottomInset),
          child: SizedBox(
            height: 62,
            child: Row(
              children: [
                for (var i = 0; i < 4; i++)
                  Expanded(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onTap(i),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          NavratriNavGlyph(
                            icon: NavratriNavIcon.values[i],
                            color: index == i ? NavratriColors.primary : NavratriColors.muted,
                            size: 23,
                            badge: i == 2 ? cartCount : 0,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            const ['Home', 'Categories', 'Cart', 'Profile'][i],
                            style: NavratriText.body(
                              10,
                              color: index == i ? NavratriColors.primary : NavratriColors.muted,
                              weight: index == i ? FontWeight.w700 : FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      );
}

// CART BAR
class _NavratriCartBar extends StatelessWidget {
  const _NavratriCartBar({required this.store});

  final NavratriStore store;

  @override
  Widget build(BuildContext context) => Container(
        height: 62,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: NavratriColors.green,
          borderRadius: BorderRadius.circular(12),
          boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 14, offset: Offset(0, 5))],
        ),
        child: Row(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${store.cartCount} item${store.cartCount == 1 ? "" : "s"}  ·  $navratriRupees(store.cartTotal)',
                  style: NavratriText.body(13, color: Colors.white, weight: FontWeight.w800),
                ),
                Text(
                  'You save $navratriRupees(store.cartSavings)',
                  style: NavratriText.body(10.5, color: const Color(0xFFC9F5CE)),
                ),
              ],
            ),
            const Spacer(),
            Text('VIEW CART', style: NavratriText.body(12, color: Colors.white, weight: FontWeight.w800, letterSpacing: 0.6)),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.white),
          ],
        ),
      );
}

// CART PANEL
class _NavratriCartPanel extends StatelessWidget {
  const _NavratriCartPanel({required this.store, required this.bottomInset, required this.onClose});

  final NavratriStore store;
  final double bottomInset;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final lines = store.cartLines;
    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(22)),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(18, 14, 12, 12),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: NavratriColors.border))),
            child: Row(
              children: [
                const Icon(Icons.local_mall_outlined, size: 20, color: NavratriColors.primary),
                const SizedBox(width: 8),
                Expanded(child: Text('Your festive cart', maxLines: 1, overflow: TextOverflow.ellipsis, style: NavratriText.serifStyle(19).copyWith(fontWeight: FontWeight.w700))),
                IconButton(onPressed: onClose, constraints: const BoxConstraints(minWidth: 34, minHeight: 34), padding: EdgeInsets.zero, icon: const Icon(Icons.close_rounded, size: 20)),
              ],
            ),
          ),
          Expanded(
            child: lines.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.shopping_bag_outlined, size: 46, color: NavratriColors.border),
                        const SizedBox(height: 10),
                        Text('Your cart is waiting for colors', style: NavratriText.body(13, color: NavratriColors.muted)),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: lines.length,
                    separatorBuilder: (_, __) => const Divider(height: 18, color: NavratriColors.border),
                    itemBuilder: (context, index) {
                      final line = lines[index];
                      return Row(
                        children: [
                          ClipRRect(borderRadius: BorderRadius.circular(8), child: NavratriAssetImage(asset: line.product.asset, width: 58, height: 58, cacheWidth: 160)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(line.product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: NavratriText.body(12)),
                                const SizedBox(height: 3),
                                Text(line.product.price, style: NavratriText.body(13, weight: FontWeight.w800)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(width: 106, child: NavratriAddControl(product: line.product, height: 32)),
                        ],
                      );
                    },
                  ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + bottomInset),
            decoration: const BoxDecoration(color: NavratriColors.background, border: Border(top: BorderSide(color: NavratriColors.border))),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [Text('Item total', style: NavratriText.body(12, color: NavratriColors.textSecondary)), const Spacer(), Text(navratriRupees(store.cartTotal), style: NavratriText.body(13, weight: FontWeight.w700))]),
                const SizedBox(height: 5),
                Row(children: [Text('Delivery', style: NavratriText.body(12, color: NavratriColors.textSecondary)), const Spacer(), Text('FREE', style: NavratriText.body(12, color: NavratriColors.green, weight: FontWeight.w700))]),
                const Divider(height: 18, color: NavratriColors.border),
                Row(children: [Text('To pay', style: NavratriText.body(15, weight: FontWeight.w800)), const Spacer(), Text(navratriRupees(store.cartTotal), style: NavratriText.body(18, weight: FontWeight.w800))]),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: lines.isEmpty ? null : () {
                      onClose();
                      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text('Order placed — happy navratri!', style: NavratriText.body(12.5, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis), backgroundColor: NavratriColors.green, behavior: SnackBarBehavior.floating));
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: NavratriColors.primary, foregroundColor: Colors.white, disabledBackgroundColor: NavratriColors.border, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: Text(lines.isEmpty ? 'ADD SOMETHING FOR NAVRATRI' : 'PROCEED TO PAY', style: NavratriText.body(12.5, color: Colors.white, weight: FontWeight.w800, letterSpacing: 0.6), maxLines: 1, overflow: TextOverflow.ellipsis),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ADD CONTROL (stepper for product sheet)
class NavratriAddControl extends StatelessWidget {
  const NavratriAddControl({required this.product, required this.height});

  final NavratriProduct product;
  final double height;

  @override
  Widget build(BuildContext context) {
    final store = NavratriScope.of(context);
    final qty = store.quantityOf(product);
    final inCart = qty > 0;

    return Container(
      height: height,
      decoration: BoxDecoration(color: NavratriColors.background, borderRadius: BorderRadius.circular(8), border: Border.all(color: NavratriColors.border)),
      child: inCart
          ? Row(
              children: [
                _StepperBtn(icon: Icons.remove_rounded, onTap: qty > 1 ? () => store.remove(product) : null),
                Expanded(child: Center(child: Text('$qty', style: NavratriText.body(16, weight: FontWeight.w800)))),
                _StepperBtn(icon: Icons.add_rounded, onTap: () => store.add(product)),
              ],
            )
          : TextButton(
              onPressed: () => store.add(product),
              style: TextButton.styleFrom(foregroundColor: NavratriColors.primary, padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              child: Text('ADD', style: NavratriText.body(13, color: NavratriColors.primary, weight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
    );
  }
}

// SEARCH OVERLAY
class _NavratriSearchOverlay extends StatelessWidget {
  const _NavratriSearchOverlay({required this.controller, required this.onClose, required this.onProductTap});

  final TextEditingController controller;
  final VoidCallback onClose;
  final ValueChanged<NavratriProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    final store = NavratriScope.of(context);
    final results = store.searchResults();
    final top = MediaQuery.paddingOf(context).top;

    return Material(
      color: Colors.white,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(12, top + 8, 12, 10),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: NavratriColors.border))),
            child: Row(
              children: [
                GestureDetector(onTap: onClose, child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: NavratriColors.primary))),
                const SizedBox(width: 6),
                Expanded(child: TextField(controller: controller, autofocus: true, onChanged: (v) => store.query = v, style: NavratriText.body(14), decoration: InputDecoration(isDense: true, hintText: 'Search navratri...', hintStyle: NavratriText.body(13, color: NavratriColors.muted), border: InputBorder.none))),
                if (store.query.isNotEmpty) GestureDetector(onTap: () { controller.clear(); store.clearQuery(); }, child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.close_rounded, size: 18, color: NavratriColors.muted))),
                GestureDetector(onTap: () => store.setVoiceListening(!store.voiceListening), child: AnimatedContainer(duration: NavratriMotion.quick, padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: store.voiceListening ? NavratriColors.zomato.withAlpha(31) : Colors.transparent, shape: BoxShape.circle), child: Icon(Icons.mic_none_rounded, size: 20, color: store.voiceListening ? NavratriColors.zomato : NavratriColors.primary))),
              ],
            ),
          ),
          if (store.voiceListening) Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 10), color: NavratriColors.background, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.graphic_eq_rounded, size: 17, color: NavratriColors.primary), const SizedBox(width: 8), Text('Listening… try saying "garba", "dandiya", "decor"', style: NavratriText.body(12, color: NavratriColors.primary))])),
          Expanded(child: store.query.isEmpty ? _NavratriSearchSuggestions(onPick: (term) { controller.text = term; store.query = term; }) : results.isEmpty ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.search_off_rounded, size: 46, color: NavratriColors.border), const SizedBox(height: 12), Text('No matches for "${store.query}"', style: NavratriText.body(13, weight: FontWeight.w700)), const SizedBox(height: 5), Text('Try "garba", "dandiya", "decor"', style: NavratriText.body(11.5, color: NavratriColors.muted))])) : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 8), child: Text('${results.length} RESULT${results.length == 1 ? "" : "S"}', style: NavratriText.body(10, color: NavratriColors.muted, weight: FontWeight.w800, letterSpacing: 1.2))), Expanded(child: GridView.builder(padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 190, mainAxisExtent: 430, crossAxisSpacing: 12, mainAxisSpacing: 14), itemCount: results.length, itemBuilder: (context, index) => LayoutBuilder(builder: (context, constraints) => NavratriProductCard(product: results[index], width: constraints.maxWidth, showDeliveryTime: false, onTap: () => onProductTap(results[index])))))])),
        ],
      ),
    );
  }
}

class _NavratriSearchSuggestions extends StatelessWidget {
  const _NavratriSearchSuggestions({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 24), children: [Text('POPULAR THIS NAVRATRI', style: NavratriText.body(10, color: NavratriColors.muted, weight: FontWeight.w800, letterSpacing: 1.4)), const SizedBox(height: 12), Wrap(spacing: 9, runSpacing: 9, children: [for (final term in ['garba', 'dandiya', 'decor', 'sweets', 'gifting']) GestureDetector(onTap: () => onPick(term), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: NavratriColors.background, borderRadius: BorderRadius.circular(8), border: Border.all(color: NavratriColors.border)), child: Text(term, style: NavratriText.body(12, color: NavratriColors.primary, weight: FontWeight.w700))))])]);
}

// PRODUCT SHEET
class _NavratriProductSheet extends StatelessWidget {
  const _NavratriProductSheet({required this.product});

  final NavratriProduct product;

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 9),
          Container(width: 42, height: 4, decoration: BoxDecoration(color: NavratriColors.border, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 14),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(borderRadius: BorderRadius.circular(12), child: NavratriAssetImage(asset: product.asset, width: 96, height: 96, cacheWidth: 260)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(product.name, style: NavratriText.body(14, weight: FontWeight.w700, height: 1.3)),
              const SizedBox(height: 6),
              Row(children: [Text(product.price, style: NavratriText.body(18, weight: FontWeight.w900)), const SizedBox(width: 8), Text(product.mrp, style: NavratriText.body(12, color: NavratriColors.muted, decoration: TextDecoration.lineThrough))]),
              if (product.offer.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(product.offer, style: NavratriText.body(11.5, color: NavratriColors.green, weight: FontWeight.w700))),
            ])),
          ])),
          const SizedBox(height: 18),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Row(children: [const Icon(Icons.bolt_rounded, size: 18, color: NavratriColors.green), const SizedBox(width: 6), Text('Delivery in ${product.time}', style: NavratriText.body(12, color: NavratriColors.textSecondary)), const Spacer(), Text(product.qty, style: NavratriText.body(12, color: NavratriColors.muted))])),
          const SizedBox(height: 18),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: NavratriAddControl(product: product, height: 46)),
        ]),
      );
}

// Convenience export for hosts that want to link straight to the route.
const String navratriRoute = kNavratriRoute;

class _StepperBtn extends StatelessWidget {
  const _StepperBtn({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          width: 36,
          height: 36,
          alignment: Alignment.center,
          child: Icon(icon, size: 18, color: onTap != null ? NavratriColors.primary : NavratriColors.muted),
        ),
      );
}
