import 'package:flutter/material.dart';
import 'dart:async';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:lucide_icons_flutter/lucide_icons_300.dart';
import 'package:supabase/supabase.dart'
    show PostgresChangeEvent, RealtimeChannel;

import '../models/product.dart';
import '../services/supabase_service.dart';

class HomeChip {
  final String name;
  final IconData icon;

  final Color accent;

  const HomeChip(this.name, this.icon, {this.accent = const Color(0xFF6B7280)});
}

const homeChips = [
  HomeChip('All', LucideIcons300.layoutGrid, accent: Color(0xFFF97316)),
  HomeChip('Diwali', LucideIcons300.sparkles, accent: Color(0xFFA80B4B)),
  HomeChip('Holi', LucideIcons300.sparkles, accent: Color(0xFFE91E63)),
  HomeChip('Navratri', LucideIcons300.sparkles, accent: Color(0xFFC62828)),
  HomeChip('Ganesh Chaturthi', LucideIcons300.sparkles,
      accent: Color(0xFFFFE65100)),
  HomeChip('Janmashtami', LucideIcons300.sparkles, accent: Color(0xFF0D47A1)),
  HomeChip('Raksha Bandhan', LucideIcons300.sparkles,
      accent: Color(0xFFC2185B)),
  HomeChip('Eid', LucideIcons300.sparkles, accent: Color(0xFF1B5E20)),
  HomeChip('Christmas', LucideIcons300.sparkles, accent: Color(0xFFC62828)),
  HomeChip('Makar Sankranti', LucideIcons300.sparkles,
      accent: Color(0xFFF57C00)),
  HomeChip('Onam', LucideIcons300.sparkles, accent: Color(0xFF2E7D32)),
  HomeChip('Baisakhi', LucideIcons300.sparkles, accent: Color(0xFFD84315)),
  HomeChip('Maha Shivratri', LucideIcons300.sparkles,
      accent: Color(0xFF3949AB)),
  HomeChip('Festival', LucideIcons300.sparkles, accent: Color(0xFF8B5CF6)),
  HomeChip('Electronics', LucideIcons300.smartphone, accent: Color(0xFF3B82F6)),
  HomeChip('Beauty', LucideIcons300.brush, accent: Color(0xFFEC4899)),
  HomeChip('Pharmacy', LucideIcons300.cross, accent: Color(0xFF10B981)),
  HomeChip('Gifting', LucideIcons300.gift, accent: Color(0xFFEF4444)),
  HomeChip('Decor', LucideIcons300.home, accent: Color(0xFF14B8A6)),
  HomeChip('Kids', LucideIcons300.smile, accent: Color(0xFFA855F7)),
  HomeChip('Imported', LucideIcons300.plane, accent: Color(0xFF0EA5E9)),
];

class ProductProvider extends ChangeNotifier {
  String _selectedCategory = 'All';
  String? _selectedBrand;
  String _searchQuery = '';
  bool _isLoading = false;
  bool _usingLiveData = false;

  bool _loadFailed = false;
  RealtimeChannel? _productsChannel;
  Timer? _inventoryDebounce;

  List<Product> _products = [];
  List<String> _categories = ['All'];
  List<IconData> _categoryIcons = [Iconsax.category];

  Map<String, String> _categoryImages = {};

  Map<String, String> _cardImages = {};

  Map<String, int> _variantCounts = {};

  int variantCount(String productId) => _variantCounts[productId] ?? 0;

  static const int pageSize = 200;

  static const int maxProducts = 2000;

  bool _moreOnServer = false;

  bool get moreOnServer => _moreOnServer;

  Map<String, List<String>> _subCategories = {};

  ProductProvider({bool autoload = true}) {
    if (autoload) {
      _loadFromSupabase();
      _watchInventory();
    }
  }

  void _watchInventory() {
    void scheduleReload() {
      _inventoryDebounce?.cancel();
      _inventoryDebounce = Timer(
        const Duration(milliseconds: 350),
        () => _loadFromSupabase(silent: true),
      );
    }

    _productsChannel = SupabaseService.client
        .channel('products-inventory')
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'products',
          callback: (_) => scheduleReload(),
        )
        .onPostgresChanges(
          event: PostgresChangeEvent.all,
          schema: 'public',
          table: 'product_variants',
          callback: (_) => scheduleReload(),
        )
        .subscribe((status, error) {
      if (error != null) debugPrint('Inventory realtime failed: $error');
    });
  }

  @override
  void dispose() {
    _inventoryDebounce?.cancel();
    final channel = _productsChannel;
    if (channel != null) {
      unawaited(SupabaseService.client.removeChannel(channel));
    }
    super.dispose();
  }

  bool get isLoading => _isLoading;
  bool get usingLiveData => _usingLiveData;
  bool get loadFailed => _loadFailed;
  String get selectedCategory => _selectedCategory;
  String? get selectedBrand => _selectedBrand;
  String get searchQuery => _searchQuery;
  List<Product> get allProducts => _products;
  List<String> get categories => _categories;
  List<IconData> get categoryIcons => _categoryIcons;

  static const noPicture = 'none';

  String? categoryImage(String name) {
    final url = _categoryImages[name];
    return url == noPicture ? null : url;
  }

  bool pictureRemoved(String name) => _categoryImages[name] == noPicture;

  String? categoryCardImage(String name) => _cardImages[name];

  List<String> subCategoriesOf(String parent) =>
      _subCategories[parent] ?? const [];

  bool inCategoryGroup(Product product, String parent) =>
      product.category == parent ||
      subCategoriesOf(parent).contains(product.category);

  List<Product> get filteredProducts {
    List<Product> result = _products;

    if (_selectedCategory != 'All') {
      result =
          result.where((p) => inCategoryGroup(p, _selectedCategory)).toList();
    }

    if (_selectedBrand != null) {
      result = result.where((p) => p.brand == _selectedBrand).toList();
    }

    if (_searchQuery.isNotEmpty) {
      result = result
          .where(
            (p) =>
                p.name.toLowerCase().contains(_searchQuery.toLowerCase()) ||
                p.category.toLowerCase().contains(_searchQuery.toLowerCase()),
          )
          .toList();
    }

    return result;
  }

  Product? getProductById(String id) {
    for (final p in _products) {
      if (p.id == id) return p;
    }
    return null;
  }

  Future<void> reload() => _loadFromSupabase();

  void setCategory(String category) {
    _selectedCategory = category;
    notifyListeners();
  }

  void setBrand(String? brand) {
    _selectedBrand = brand;
    notifyListeners();
  }

  void setSearchQuery(String query) {
    _searchQuery = query;
    notifyListeners();
  }

  Future<void> _loadFromSupabase({bool silent = false}) async {
    if (!silent) _isLoading = true;
    _loadFailed = false;
    if (!silent) notifyListeners();

    try {
      final client = SupabaseService.client;

      final categoryRows = await client
          .from('categories')
          .select('id, name, parent_id, sort_order, image_url, icon_url')
          .eq('is_active', true)
          .order('name');

      final productRows = <Map<String, dynamic>>[];
      var from = 0;
      _moreOnServer = false;
      while (from < maxProducts) {
        final page = await client
            .from('products')
            .select(
              'id, name, description, price, discount_price, image_url, image_urls, unit, rating, is_veg, stock, seller_id, category_id, brand, about_highlights, categories(name), '
              'product_variants(id, name, price, mrp, stock_qty, is_active, image_url)',
            )
            .eq('is_active', true)
            .order('created_at', ascending: false)
            .range(from, from + pageSize - 1);
        productRows.addAll(page);
        if (page.length < pageSize) break;
        from += pageSize;
        if (from >= maxProducts) _moreOnServer = true;
      }

      final storeNames = <String, String>{};
      try {
        final storeRows = await client.from('stores').select('owner_id, name');
        for (final row in storeRows) {
          final owner = row['owner_id'] as String?;
          final name = (row['name'] as String?)?.trim();
          if (owner != null && name != null && name.isNotEmpty) {
            storeNames[owner] = name;
          }
        }
      } catch (e) {
        debugPrint('Store names load failed: $e');
      }

      final topRows =
          categoryRows.where((row) => row['parent_id'] == null).toList();
      final categoryNames =
          topRows.map((row) => row['name'] as String).toList();

      final parentNames = {
        for (final row in topRows) row['id'] as String: row['name'] as String,
      };
      final subRows = categoryRows
          .where((row) => parentNames.containsKey(row['parent_id']))
          .toList()
        ..sort(
          (a, b) => ((a['sort_order'] as num?) ?? 0)
              .compareTo((b['sort_order'] as num?) ?? 0),
        );
      _subCategories = {};
      for (final row in subRows) {
        final parent = parentNames[row['parent_id']]!;
        (_subCategories[parent] ??= []).add(row['name'] as String);
      }

      _cardImages = {
        for (final row in categoryRows)
          if (((row['icon_url'] as String?) ?? '').isNotEmpty)
            row['name'] as String: row['icon_url'] as String,
      };
      _categoryImages = {
        for (final row in categoryRows)
          if (((row['image_url'] as String?) ?? '').isNotEmpty)
            row['name'] as String: row['image_url'] as String,
      };

      _categories = ['All', ...categoryNames];
      _categoryIcons = [
        Iconsax.category,
        ...categoryNames.map(_iconForCategory),
      ];

      _products = productRows
          .map(Product.fromSupabaseRow)
          .map((p) => p.withStoreName(storeNames[p.sellerId]))
          .toList();
      _variantCounts = {
        for (final p in _products)
          if (p.variants.isNotEmpty) p.id: p.variants.length,
      };

      _usingLiveData = true;
    } catch (e) {
      _loadFailed = true;
      debugPrint('Supabase product load failed: $e');
    }

    if (!silent) _isLoading = false;
    notifyListeners();
  }

  IconData _iconForCategory(String name) {
    final n = name.toLowerCase();
    if (n.contains('fruit') || n.contains('veg')) return Iconsax.apple;
    if (n.contains('bakery')) return Iconsax.cake;
    if (n.contains('snack') || n.contains('drink')) return Iconsax.glass;
    if (n.contains('electronic')) return Iconsax.mobile;
    if (n.contains('pharma')) return Iconsax.hospital;
    if (n.contains('fashion') || n.contains('beauty')) return Iconsax.bag;
    if (n.contains('toy')) return Iconsax.game;
    if (n.contains('baby')) return Iconsax.heart;
    if (n.contains('festival')) return Iconsax.gift;
    if (n.contains('grocery')) return Iconsax.shopping_bag;
    return Iconsax.category;
  }
}
