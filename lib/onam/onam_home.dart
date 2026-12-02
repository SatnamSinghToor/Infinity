import 'package:flutter/material.dart';

import 'onam_config.dart';
import 'onam_data.dart';
import 'onam_icons.dart';
import 'onam_painters.dart';
import 'onam_product_card.dart';
import 'onam_reveal.dart';
import 'onam_sections.dart';
import 'onam_store.dart';
import 'onam_theme.dart';
import 'onam_utils.dart';

/// Standalone route wrapper. Register it as `kOnamRoute` in the app, or
/// push it with [Navigator]; the same storefront is also embedded directly in
/// the Home tab through [OnamHomePage].
class OnamPage extends StatelessWidget {
  const OnamPage({super.key, this.onNavigate});

  /// Optional host navigation for the bottom bar. `MainShell` supplies this
  /// when the storefront *is* the Home tab, so its four items still reach the
  /// real Categories / Cart / Profile tabs.
  final ValueChanged<int>? onNavigate;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: OnamColors.background,
        body: OnamHomePage(
          showBottomNav: true,
          onNavigate: onNavigate,
        ),
      );
}

/// The festive storefront, complete with sticky header, live search, cart,
/// bottom navigation and back-to-top. Embeddable: when [showBottomNav] is
/// false the host app's own navigation bar remains the only one on screen.
class OnamHomePage extends StatefulWidget {
  const OnamHomePage({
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
  State<OnamHomePage> createState() => _OnamHomePageState();
}

class _OnamHomePageState extends State<OnamHomePage> {
  final OnamStore _store = OnamStore();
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
          style: OnamText.body(12.5, color: Colors.white),
        , maxLines: 1, overflow: TextOverflow.ellipsis),
        behavior: SnackBarBehavior.floating,
        backgroundColor: OnamColors.primary,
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
      _notify('${OnamCatalog.tabs[index].label} edit is coming up');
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
        _notify('Categories are on the Onam home page');
        break;
      case 2:
        _openCart();
        break;
      case 3:
        _notify('Your profile is a tap away');
        break;
    }
  }

  void _showProduct(OnamProduct product) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OnamScope(
        store: _store,
        child: _OnamProductSheet(product: product),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MediaQuery(
      data: MediaQuery.of(context).copyWith(textScaler: TextScaler.noScaling),
      child: OnamScope(
        store: _store,
        child: OnamRevealScope(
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
    final layout = OnamLayout(screen.width);
    final offset = _scroll.hasClients ? _scroll.offset : 0.0;
    final sticky = (offset / (layout.heroHeight * 0.72)).clamp(0.0, 1.0);
    final showBackToTop = offset > 900;

    final navHeight = widget.showBottomNav ? 62.0 + bottomInset : 0.0;
    final cartBarHeight = _store.hasCart ? 62.0 : 0.0;

    return Stack(
      children: [
        // Main scrolling body
        Positioned.fill(
          child: OnamStorefrontBody(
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
                  child: _OnamStickyHeader(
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
            child: OnamCircleButton(
              onTap: _scrollToTop,
              size: 40,
              icon: Icons.keyboard_arrow_up_rounded,
              background: OnamColors.primary,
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
              child: _OnamCartBar(store: _store),
            ),
          ),

        // Bottom nav
        if (widget.showBottomNav)
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: _OnamBottomNav(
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
            child: _OnamSearchOverlay(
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
            child: _OnamCartPanel(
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
class _OnamStickyHeader extends StatelessWidget {
  const _OnamStickyHeader({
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
    final store = OnamScope.of(context);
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
                  child: Icon(Icons.arrow_back_ios_new_rounded, size: 19, color: OnamColors.primary),
                ),
              )
            else
              const Padding(
                padding: EdgeInsets.only(right: 10),
                child: Icon(Icons.location_on_outlined, size: 19, color: OnamColors.primary),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'DELIVERING TO',
                    style: OnamText.body(8.5, color: OnamColors.muted, weight: FontWeight.w700, letterSpacing: 1),
                  ),
                  Text(
                    store.address,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: OnamText.body(12, weight: FontWeight.w700),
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
                decoration: BoxDecoration(color: OnamColors.background, borderRadius: BorderRadius.circular(10)),
                child: Icon(Icons.search_rounded, size: 20, color: OnamColors.primary),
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
                    decoration: BoxDecoration(color: OnamColors.background, borderRadius: BorderRadius.circular(10)),
                    child: Icon(Icons.local_mall_outlined, size: 20, color: OnamColors.primary),
                  ),
                  if (cartCount > 0)
                    Positioned(
                      right: -3,
                      top: -3,
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: const BoxDecoration(color: OnamColors.zomato, shape: BoxShape.circle),
                        child: Text('$cartCount', style: OnamText.body(9, color: Colors.white, weight: FontWeight.w800)),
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
class _OnamBottomNav extends StatelessWidget {
  const _OnamBottomNav({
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
                          OnamNavGlyph(
                            icon: OnamNavIcon.values[i],
                            color: index == i ? OnamColors.primary : OnamColors.muted,
                            size: 23,
                            badge: i == 2 ? cartCount : 0,
                          ),
                          const SizedBox(height: 3),
                          Text(
                            const ['Home', 'Categories', 'Cart', 'Profile'][i],
                            style: OnamText.body(
                              10,
                              color: index == i ? OnamColors.primary : OnamColors.muted,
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
class _OnamCartBar extends StatelessWidget {
  const _OnamCartBar({required this.store});

  final OnamStore store;

  @override
  Widget build(BuildContext context) => Container(
        height: 62,
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: OnamColors.green,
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
                  '${store.cartCount} item${store.cartCount == 1 ? "" : "s"}  ·  $onamRupees(store.cartTotal)',
                  style: OnamText.body(13, color: Colors.white, weight: FontWeight.w800),
                ),
                Text(
                  'You save $onamRupees(store.cartSavings)',
                  style: OnamText.body(10.5, color: const Color(0xFFC9F5CE)),
                ),
              ],
            ),
            const Spacer(),
            Text('VIEW CART', style: OnamText.body(12, color: Colors.white, weight: FontWeight.w800, letterSpacing: 0.6)),
            const SizedBox(width: 6),
            const Icon(Icons.arrow_forward_ios_rounded, size: 14, color: Colors.white),
          ],
        ),
      );
}

// CART PANEL
class _OnamCartPanel extends StatelessWidget {
  const _OnamCartPanel({required this.store, required this.bottomInset, required this.onClose});

  final OnamStore store;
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
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: OnamColors.border))),
            child: Row(
              children: [
                const Icon(Icons.local_mall_outlined, size: 20, color: OnamColors.primary),
                const SizedBox(width: 8),
                Expanded(child: Text('Your festive cart', maxLines: 1, overflow: TextOverflow.ellipsis, style: OnamText.serifStyle(19).copyWith(fontWeight: FontWeight.w700))),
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
                        const Icon(Icons.shopping_bag_outlined, size: 46, color: OnamColors.border),
                        const SizedBox(height: 10),
                        Text('Your cart is waiting for flowers', style: OnamText.body(13, color: OnamColors.muted)),
                      ],
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                    itemCount: lines.length,
                    separatorBuilder: (_, __) => const Divider(height: 18, color: OnamColors.border),
                    itemBuilder: (context, index) {
                      final line = lines[index];
                      return Row(
                        children: [
                          ClipRRect(borderRadius: BorderRadius.circular(8), child: OnamAssetImage(asset: line.product.asset, width: 58, height: 58, cacheWidth: 160)),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(line.product.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: OnamText.body(12)),
                                const SizedBox(height: 3),
                                Text(line.product.price, style: OnamText.body(13, weight: FontWeight.w800)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          SizedBox(width: 106, child: OnamAddControl(product: line.product, height: 32)),
                        ],
                      );
                    },
                  ),
          ),
          Container(
            padding: EdgeInsets.fromLTRB(18, 14, 18, 18 + bottomInset),
            decoration: const BoxDecoration(color: OnamColors.background, border: Border(top: BorderSide(color: OnamColors.border))),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(children: [Text('Item total', style: OnamText.body(12, color: OnamColors.textSecondary)), const Spacer(), Text(onamRupees(store.cartTotal), style: OnamText.body(13, weight: FontWeight.w700))]),
                const SizedBox(height: 5),
                Row(children: [Text('Delivery', style: OnamText.body(12, color: OnamColors.textSecondary)), const Spacer(), Text('FREE', style: OnamText.body(12, color: OnamColors.green, weight: FontWeight.w700))]),
                const Divider(height: 18, color: OnamColors.border),
                Row(children: [Text('To pay', style: OnamText.body(15, weight: FontWeight.w800)), const Spacer(), Text(onamRupees(store.cartTotal), style: OnamText.body(18, weight: FontWeight.w800))]),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton(
                    onPressed: lines.isEmpty ? null : () {
                      onClose();
                      ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(content: Text('Order placed — happy Onam!', style: OnamText.body(12.5, color: Colors.white), maxLines: 1, overflow: TextOverflow.ellipsis), backgroundColor: OnamColors.green, behavior: SnackBarBehavior.floating));
                    },
                    style: ElevatedButton.styleFrom(backgroundColor: OnamColors.primary, foregroundColor: Colors.white, disabledBackgroundColor: OnamColors.border, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                    child: Text(lines.isEmpty ? 'ADD SOMETHING FOR ONAM' : 'PROCEED TO PAY', style: OnamText.body(12.5, color: Colors.white, weight: FontWeight.w800, letterSpacing: 0.6), maxLines: 1, overflow: TextOverflow.ellipsis),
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
class OnamAddControl extends StatelessWidget {
  const OnamAddControl({required this.product, required this.height});

  final OnamProduct product;
  final double height;

  @override
  Widget build(BuildContext context) {
    final store = OnamScope.of(context);
    final qty = store.quantityOf(product);
    final inCart = qty > 0;

    return Container(
      height: height,
      decoration: BoxDecoration(color: OnamColors.background, borderRadius: BorderRadius.circular(8), border: Border.all(color: OnamColors.border)),
      child: inCart
          ? Row(
              children: [
                _StepperBtn(icon: Icons.remove_rounded, onTap: qty > 1 ? () => store.remove(product) : null),
                Expanded(child: Center(child: Text('$qty', style: OnamText.body(16, weight: FontWeight.w800)))),
                _StepperBtn(icon: Icons.add_rounded, onTap: () => store.add(product)),
              ],
            )
          : TextButton(
              onPressed: () => store.add(product),
              style: TextButton.styleFrom(foregroundColor: OnamColors.primary, padding: EdgeInsets.zero, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8))),
              child: Text('ADD', style: OnamText.body(13, color: OnamColors.primary, weight: FontWeight.w800), maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
    );
  }
}

// SEARCH OVERLAY
class _OnamSearchOverlay extends StatelessWidget {
  const _OnamSearchOverlay({required this.controller, required this.onClose, required this.onProductTap});

  final TextEditingController controller;
  final VoidCallback onClose;
  final ValueChanged<OnamProduct> onProductTap;

  @override
  Widget build(BuildContext context) {
    final store = OnamScope.of(context);
    final results = store.searchResults();
    final top = MediaQuery.paddingOf(context).top;

    return Material(
      color: Colors.white,
      child: Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(12, top + 8, 12, 10),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: OnamColors.border))),
            child: Row(
              children: [
                GestureDetector(onTap: onClose, child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.arrow_back_ios_new_rounded, size: 18, color: OnamColors.primary))),
                const SizedBox(width: 6),
                Expanded(child: TextField(controller: controller, autofocus: true, onChanged: (v) => store.query = v, style: OnamText.body(14), decoration: InputDecoration(isDense: true, hintText: 'Search onam...', hintStyle: OnamText.body(13, color: OnamColors.muted), border: InputBorder.none))),
                if (store.query.isNotEmpty) GestureDetector(onTap: () { controller.clear(); store.clearQuery(); }, child: const Padding(padding: EdgeInsets.all(6), child: Icon(Icons.close_rounded, size: 18, color: OnamColors.muted))),
                GestureDetector(onTap: () => store.setVoiceListening(!store.voiceListening), child: AnimatedContainer(duration: OnamMotion.quick, padding: const EdgeInsets.all(6), decoration: BoxDecoration(color: store.voiceListening ? OnamColors.zomato.withAlpha(31) : Colors.transparent, shape: BoxShape.circle), child: Icon(Icons.mic_none_rounded, size: 20, color: store.voiceListening ? OnamColors.zomato : OnamColors.primary))),
              ],
            ),
          ),
          if (store.voiceListening) Container(width: double.infinity, padding: const EdgeInsets.symmetric(vertical: 10), color: OnamColors.background, child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [const Icon(Icons.graphic_eq_rounded, size: 17, color: OnamColors.primary), const SizedBox(width: 8), Text('Listening… try saying "sadya", "flowers", "kasavu"', style: OnamText.body(12, color: OnamColors.primary))])),
          Expanded(child: store.query.isEmpty ? _OnamSearchSuggestions(onPick: (term) { controller.text = term; store.query = term; }) : results.isEmpty ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.search_off_rounded, size: 46, color: OnamColors.border), const SizedBox(height: 12), Text('No matches for "${store.query}"', style: OnamText.body(13, weight: FontWeight.w700)), const SizedBox(height: 5), Text('Try "sadya", "flowers", "kasavu"', style: OnamText.body(11.5, color: OnamColors.muted))])) : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 8), child: Text('${results.length} RESULT${results.length == 1 ? "" : "S"}', style: OnamText.body(10, color: OnamColors.muted, weight: FontWeight.w800, letterSpacing: 1.2))), Expanded(child: GridView.builder(padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 190, mainAxisExtent: 430, crossAxisSpacing: 12, mainAxisSpacing: 14), itemCount: results.length, itemBuilder: (context, index) => LayoutBuilder(builder: (context, constraints) => OnamProductCard(product: results[index], width: constraints.maxWidth, showDeliveryTime: false, onTap: () => onProductTap(results[index])))))])),
        ],
      ),
    );
  }
}

class _OnamSearchSuggestions extends StatelessWidget {
  const _OnamSearchSuggestions({required this.onPick});

  final ValueChanged<String> onPick;

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.fromLTRB(18, 18, 18, 24), children: [Text('POPULAR THIS ONAM', style: OnamText.body(10, color: OnamColors.muted, weight: FontWeight.w800, letterSpacing: 1.4)), const SizedBox(height: 12), Wrap(spacing: 9, runSpacing: 9, children: [for (final term in ['sadya', 'flowers', 'kasavu', 'decor', 'folk']) GestureDetector(onTap: () => onPick(term), child: Container(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8), decoration: BoxDecoration(color: OnamColors.background, borderRadius: BorderRadius.circular(8), border: Border.all(color: OnamColors.border)), child: Text(term, style: OnamText.body(12, color: OnamColors.primary, weight: FontWeight.w700))))])]);
}

// PRODUCT SHEET
class _OnamProductSheet extends StatelessWidget {
  const _OnamProductSheet({required this.product});

  final OnamProduct product;

  @override
  Widget build(BuildContext context) => Container(
        decoration: const BoxDecoration(color: Colors.white, borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
        padding: EdgeInsets.only(bottom: MediaQuery.paddingOf(context).bottom + 18),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          const SizedBox(height: 9),
          Container(width: 42, height: 4, decoration: BoxDecoration(color: OnamColors.border, borderRadius: BorderRadius.circular(2))),
          const SizedBox(height: 14),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            ClipRRect(borderRadius: BorderRadius.circular(12), child: OnamAssetImage(asset: product.asset, width: 96, height: 96, cacheWidth: 260)),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(product.name, style: OnamText.body(14, weight: FontWeight.w700, height: 1.3)),
              const SizedBox(height: 6),
              Row(children: [Text(product.price, style: OnamText.body(18, weight: FontWeight.w900)), const SizedBox(width: 8), Text(product.mrp, style: OnamText.body(12, color: OnamColors.muted, decoration: TextDecoration.lineThrough))]),
              if (product.offer.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 3), child: Text(product.offer, style: OnamText.body(11.5, color: OnamColors.green, weight: FontWeight.w700))),
            ])),
          ])),
          const SizedBox(height: 18),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: Row(children: [const Icon(Icons.bolt_rounded, size: 18, color: OnamColors.green), const SizedBox(width: 6), Text('Delivery in ${product.time}', style: OnamText.body(12, color: OnamColors.textSecondary)), const Spacer(), Text(product.qty, style: OnamText.body(12, color: OnamColors.muted))])),
          const SizedBox(height: 18),
          Padding(padding: const EdgeInsets.symmetric(horizontal: 18), child: OnamAddControl(product: product, height: 46)),
        ]),
      );
}

// Convenience export for hosts that want to link straight to the route.
const String onamRoute = kOnamRoute;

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
          child: Icon(icon, size: 18, color: onTap != null ? OnamColors.primary : OnamColors.muted),
        ),
      );
}
