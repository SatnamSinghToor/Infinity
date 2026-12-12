import 'package:flutter/material.dart';

import '../models/cart_item.dart';
import '../models/product.dart';
import '../services/analytics.dart';
import '../services/supabase_service.dart';

class CartProvider extends ChangeNotifier {
  final List<CartItem> _items = [];
  bool _isLoading = false;

  bool _loadFailed = false;

  @protected
  bool syncFailedInternal = false;

  List<CartItem> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get loadFailed => _loadFailed;
  bool get syncFailed => syncFailedInternal;

  int get itemCount => _items.fold(0, (sum, item) => sum + item.quantity);

  double get totalAmount =>
      _items.fold(0.0, (sum, item) => sum + item.totalPrice);

  String? get _userId => SupabaseService.client.auth.currentUser?.id;

  String? _loadedFor;

  void resetLocal() {
    _items.clear();
    _loadedFor = null;
    syncFailedInternal = false;
    notifyListeners();
  }

  bool isInCart(String productId, {String? variantId}) {
    final key = variantId != null ? '$productId:$variantId' : productId;
    return _items.any((item) => item.cartKey == key);
  }

  int getQuantity(String productId, {String? variantId}) {
    final key = variantId != null ? '$productId:$variantId' : productId;
    final index = _items.indexWhere((item) => item.cartKey == key);
    return index >= 0 ? _items[index].quantity : 0;
  }

  bool canAddMore(Product product, {String? variantId}) {
    final currentQty = getQuantity(product.id, variantId: variantId);
    if (variantId != null) {
      final variant = product.getVariant(variantId);
      if (variant != null) {
        return variant.isAvailable && currentQty < variant.stock;
      }
      if (product.variants.isNotEmpty) return false;
    }
    if (!product.isAvailable) return false;
    return currentQty < product.stock;
  }

  static int _stockLimit(Product product, String? variantId) {
    if (variantId != null) {
      final variant = product.getVariant(variantId);
      if (variant != null) return variant.isAvailable ? variant.stock : 0;
    }
    return product.stock;
  }

  Future<void> loadCart() async {
    final uid = _userId;
    if (uid == null) return;

    final guestItems =
        _loadedFor == null ? List<CartItem>.of(_items) : <CartItem>[];

    _isLoading = true;
    _loadFailed = false;
    syncFailedInternal = false;
    notifyListeners();

    try {
      final rows = await SupabaseService.client
          .from('cart_items')
          .select(
            'id, qty, quantity, variant_id, '
            'products(id, name, description, price, discount_price, image_url, image_urls, unit, rating, is_veg, stock, seller_id, categories(name), '
            'product_variants(id, name, price, mrp, stock_qty, is_active, image_url)), '
            'product_variants(id, name, price, mrp, stock_qty, is_active, image_url)',
          )
          .eq('customer_id', uid);

      _items.clear();
      final clamped = <CartItem>[];
      for (final row in rows) {
        try {
          final productRow = row['products'] is Map
              ? Map<String, dynamic>.from(row['products'] as Map)
              : null;
          if (productRow == null) continue;
          final id = row['id'] as String?;
          if (id == null) continue;
          var qty = (row['qty'] as num?)?.toInt() ??
              (row['quantity'] as num?)?.toInt() ??
              1;
          final variantId = row['variant_id'] as String?;
          final variantRow = row['product_variants'] is Map
              ? Map<String, dynamic>.from(row['product_variants'] as Map)
              : null;
          final product = Product.fromSupabaseRow(productRow);
          if (variantId != null) {
            final active = variantRow != null && variantRow['is_active'] != false;
            final vStock = (variantRow?['stock_qty'] as num?)?.toInt();
            if (!active || (vStock != null && vStock <= 0)) {
              await _deleteRow(product.id, variantId: variantId);
              continue;
            }
            if (vStock != null && qty > vStock) qty = vStock;
          } else if (qty > product.stock && product.stock > 0) {
            qty = product.stock;
          }
          final item = CartItem(
            id: id,
            product: product,
            quantity: qty,
            variantId: variantId,
            variantName: variantRow?['name'] as String?,
            variantPrice: (variantRow?['price'] as num?)?.toDouble(),
          );
          _items.add(item);
          final original = (row['qty'] as num?)?.toInt() ??
              (row['quantity'] as num?)?.toInt() ??
              1;
          if (qty != original) clamped.add(item);
        } catch (e) {
          debugPrint('Skipping malformed cart row: $e');
        }
      }
      _loadedFor = uid;

      for (final guest in guestItems) {
        final index = _items.indexWhere((i) => i.cartKey == guest.cartKey);
        final CartItem merged;
        if (index >= 0) {
          final existing = _items[index];
          final limit = _stockLimit(existing.product, existing.variantId);
          final combined = existing.quantity + guest.quantity;
          existing.quantity = combined > limit ? limit : combined;
          merged = existing;
        } else {
          final limit = _stockLimit(guest.product, guest.variantId);
          if (limit <= 0) continue;
          merged = CartItem(
            product: guest.product,
            quantity: guest.quantity > limit ? limit : guest.quantity,
            variantId: guest.variantId,
            variantName: guest.variantName,
            variantPrice: guest.variantPrice,
          );
          _items.add(merged);
        }
        await upsertQuantity(merged, merged.quantity);
      }
      for (final item in clamped) {
        await upsertQuantity(item, item.quantity);
      }
    } catch (e) {
      debugPrint('Cart load failed: $e');
      _loadFailed = true;
    }

    _isLoading = false;
    notifyListeners();
  }

  Map<String, dynamic> _serverRow(String uid, CartItem item, int quantity) => {
        'customer_id': uid,
        'user_id': uid,
        'product_id': item.product.id,
        'quantity': quantity,
        'qty': quantity,
        'variant': item.variantName ?? '',
        'variant_id': item.variantId,
      };

  @protected
  Future<void> upsertQuantity(CartItem item, int quantity) async {
    final uid = _userId;
    if (uid == null) return;
    try {
      await SupabaseService.client.from('cart_items').upsert(
          _serverRow(uid, item, quantity),
          onConflict: 'customer_id,product_id,variant_id');
    } catch (e) {
      debugPrint('Cart sync failed: $e');
      if (!syncFailedInternal) {
        syncFailedInternal = true;
        notifyListeners();
      }
    }
  }

  Future<bool> syncToServer() async {
    final uid = _userId;
    if (uid == null) return false;
    try {
      final client = SupabaseService.client;
      for (final item in _items) {
        await client.from('cart_items').upsert(
            _serverRow(uid, item, item.quantity),
            onConflict: 'customer_id,product_id,variant_id');
      }
      final keep = [for (final item in _items) item.cartKey];
      final serverRows = await client
          .from('cart_items')
          .select('id, product_id, variant_id')
          .eq('customer_id', uid);
      final serverId = <String>[];
      for (final row in serverRows) {
        final rowKey = row['variant_id'] == null
            ? (row['product_id'] as String?)
            : '${row['product_id']}:${row['variant_id']}';
        if (!keep.contains(rowKey) && row['id'] is String) {
          serverId.add(row['id'] as String);
        }
      }
      if (serverId.isNotEmpty) {
        await client
            .from('cart_items')
            .delete()
            .filter('id', 'in', serverId);
      }
      if (syncFailedInternal) {
        syncFailedInternal = false;
        notifyListeners();
      }
      return true;
    } catch (e) {
      debugPrint('Cart sync to server failed: $e');
      if (!syncFailedInternal) {
        syncFailedInternal = true;
        notifyListeners();
      }
      return false;
    }
  }

  Future<bool> retrySync() async => syncToServer();

  Future<void> _deleteRow(String productId, {String? variantId}) async {
    final uid = _userId;
    if (uid == null) return;
    try {
      var query = SupabaseService.client
          .from('cart_items')
          .delete()
          .eq('customer_id', uid)
          .eq('product_id', productId);
      if (variantId != null) {
        query = query.eq('variant_id', variantId);
      } else {
        query = query.isFilter('variant_id', null);
      }
      await query;
    } catch (e) {
      debugPrint('Cart delete failed: $e');
      if (!syncFailedInternal) {
        syncFailedInternal = true;
        notifyListeners();
      }
    }
  }

  bool addToCart(
    Product product, {
    String? variantId,
    String? variantName,
    double? variantPrice,
  }) {
    if (!canAddMore(product, variantId: variantId)) return false;

    final catalogVariant =
        variantId == null ? null : product.getVariant(variantId);
    final effectiveName = catalogVariant?.label ?? variantName;
    final effectivePrice = catalogVariant?.price ?? variantPrice;

    final cartKey = variantId != null ? '${product.id}:$variantId' : product.id;
    final index = _items.indexWhere((item) => item.cartKey == cartKey);

    int newQuantity;
    CartItem item;
    if (index >= 0) {
      _items[index].quantity++;
      item = CartItem(
        id: _items[index].id,
        product: product,
        quantity: _items[index].quantity,
        variantId: variantId ?? _items[index].variantId,
        variantName: effectiveName ?? _items[index].variantName,
        variantPrice: effectivePrice ?? _items[index].variantPrice,
      );
      _items[index] = item;
      newQuantity = item.quantity;
    } else {
      item = CartItem(
        product: product,
        variantId: variantId,
        variantName: effectiveName,
        variantPrice: effectivePrice,
      );
      _items.add(item);
      newQuantity = 1;
    }
    notifyListeners();
    debugPrint(
        '[cart] add ${item.cartKey} -> $newQuantity (notify done, card should rebuild)');
    upsertQuantity(item, newQuantity);
    Analytics.log('add_to_cart', {
      'product_id': product.id,
      'variant_id': variantId,
      'quantity': newQuantity,
    });
    return true;
  }

  String? variantIdOf(String productId) {
    for (final item in _items) {
      if (item.product.id == productId) return item.variantId;
    }
    return null;
  }

  bool chooseVariant(
    Product product, {
    required String variantId,
    required String variantName,
    required double variantPrice,
  }) {
    final cartKey = '${product.id}:$variantId';
    final index = _items.indexWhere((item) => item.cartKey == cartKey);
    if (index >= 0) {
      return increaseQuantity(product.id, variantId: variantId);
    }
    final productIndex = _items.indexWhere((item) => item.product.id == product.id);
    if (productIndex < 0) {
      return addToCart(
        product,
        variantId: variantId,
        variantName: variantName,
        variantPrice: variantPrice,
      );
    }
    if (_stockLimit(product, variantId) <= 0) return false;
    final replaced = _items[productIndex];
    final catalogVariant = product.getVariant(variantId);
    final item = CartItem(
      product: product,
      variantId: variantId,
      variantName: catalogVariant?.label ?? variantName,
      variantPrice: catalogVariant?.price ?? variantPrice,
    );
    _items[productIndex] = item;
    notifyListeners();
    _deleteRow(replaced.product.id, variantId: replaced.variantId);
    upsertQuantity(item, item.quantity);
    return true;
  }

  void removeFromCart(String productId, {String? variantId}) {
    final key = variantId != null ? '$productId:$variantId' : productId;
    _items.removeWhere((item) => item.cartKey == key);
    notifyListeners();
    _deleteRow(productId, variantId: variantId);
  }

  bool increaseQuantity(String productId, {String? variantId}) {
    final key = variantId != null ? '$productId:$variantId' : productId;
    final index = _items.indexWhere((item) => item.cartKey == key);
    if (index < 0) return false;
    if (!canAddMore(_items[index].product, variantId: variantId)) return false;
    _items[index].quantity++;
    debugPrint('[cart] inc ${_items[index].cartKey} -> ${_items[index].quantity} (notify next)');
    notifyListeners();
    upsertQuantity(_items[index], _items[index].quantity);
    return true;
  }

  void decreaseQuantity(String productId, {String? variantId}) {
    final key = variantId != null ? '$productId:$variantId' : productId;
    final index = _items.indexWhere((item) => item.cartKey == key);
    if (index < 0) return;
    if (_items[index].quantity > 1) {
      _items[index].quantity--;
      notifyListeners();
      upsertQuantity(_items[index], _items[index].quantity);
    } else {
      final product = _items[index].product;
      _items.removeAt(index);
      notifyListeners();
      _deleteRow(product.id, variantId: variantId);
    }
  }

  void clearCart() {
    _items.clear();
    notifyListeners();
    final uid = _userId;
    if (uid == null) return;
    SupabaseService.client
        .from('cart_items')
        .delete()
        .eq('customer_id', uid)
        .then((_) {}, onError: (e) => debugPrint('Cart clear failed: $e'));
  }
}
