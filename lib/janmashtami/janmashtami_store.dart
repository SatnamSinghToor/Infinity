import 'package:flutter/material.dart';

import 'janmashtami_data.dart';

/// All interactive state for the Janmashtami page.
///
/// The store is a [ChangeNotifier]; widgets subscribe through
/// [JanmashtamiScope.of] and rebuild only when values they read change.
class JanmashtamiStore extends ChangeNotifier {
  JanmashtamiStore();

  final Map<String, int> _quantities = {};
  final Set<String> _wishlist = {};
  String _query = '';
  String _address = 'Home';
  int _tabIndex = 0;
  bool _voiceListening = false;

  int quantityOf(JanmashtamiProduct product) => _quantities[product.id] ?? 0;

  void add(JanmashtamiProduct product) {
    _quantities[product.id] = (_quantities[product.id] ?? 0) + 1;
    notifyListeners();
  }

  void remove(JanmashtamiProduct product) {
    final current = _quantities[product.id] ?? 0;
    if (current <= 1) {
      _quantities.remove(product.id);
    } else {
      _quantities[product.id] = current - 1;
    }
    notifyListeners();
  }

  void setQuantity(JanmashtamiProduct product, int qty) {
    if (qty <= 0) {
      _quantities.remove(product.id);
    } else {
      _quantities[product.id] = qty;
    }
    notifyListeners();
  }

  void clearCart() {
    _quantities.clear();
    notifyListeners();
  }

  List<({JanmashtamiProduct product, int quantity})> get cartLines {
    final result = <({JanmashtamiProduct product, int quantity})>[];
    for (final rail in JanmashtamiCatalog.allRails) {
      for (final product in rail) {
        final qty = _quantities[product.id];
        if (qty != null && qty > 0) {
          result.add((product: product, quantity: qty));
        }
      }
    }
    return result;
  }

  int get cartCount => _quantities.values.fold(0, (a, b) => a + b);

  int get cartTotal => cartLines.fold(0, (sum, line) => sum + line.product.priceValue * line.quantity);

  int get cartSavings => cartLines.fold(0, (sum, line) {
    final mrp = int.tryParse(line.product.mrp.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    return sum + (mrp - line.product.priceValue) * line.quantity;
  });

  bool get hasCart => cartCount > 0;

  String get query => _query;
  set query(String v) {
    _query = v;
    notifyListeners();
  }

  void clearQuery() {
    _query = '';
    notifyListeners();
  }

  String get address => _address;
  set address(String v) {
    _address = v;
    notifyListeners();
  }

  int get tabIndex => _tabIndex;
  set tabIndex(int v) {
    _tabIndex = v;
    notifyListeners();
  }

  bool get voiceListening => _voiceListening;
  set voiceListening(bool v) {
    _voiceListening = v;
    notifyListeners();
  }

  void setVoiceListening(bool v) {
    _voiceListening = v;
    notifyListeners();
  }

  bool isWishlisted(JanmashtamiProduct product) => _wishlist.contains(product.id);

  void toggleWishlist(JanmashtamiProduct product) {
    if (_wishlist.contains(product.id)) {
      _wishlist.remove(product.id);
    } else {
      _wishlist.add(product.id);
    }
    notifyListeners();
  }

  int get resultCount => JanmashtamiCatalog.matchCount(_query);

  List<JanmashtamiProduct> searchResults() {
    if (_query.isEmpty) return const <JanmashtamiProduct>[];
    final matches = <JanmashtamiProduct>[];
    for (final rail in JanmashtamiCatalog.allRails) {
      for (final product in rail) {
        if (product.matches(_query)) matches.add(product);
      }
    }
    return matches;
  }

  @override
  void dispose() {
    super.dispose();
  }
}

/// [InheritedNotifier] so the store is available everywhere without [Provider].
class JanmashtamiScope extends InheritedNotifier<JanmashtamiStore> {
  const JanmashtamiScope({
    super.key,
    required JanmashtamiStore store,
    required super.child,
  }) : super(notifier: store);

  static JanmashtamiStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<JanmashtamiScope>();
    assert(scope != null, 'JanmashtamiScope is missing above this widget.');
    return scope!.notifier!;
  }

  static JanmashtamiStore? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<JanmashtamiScope>()?.notifier;
}