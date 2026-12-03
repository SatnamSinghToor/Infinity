```dart
/// Author: Satnam Singh Toor
/// File: Add Product Screen - Add and edit seller product with photos, variants, brand and AI description.
/// Created: 03 Dec 2026, 10:22 AM IST

import 'dart:typed_data';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:iconsax_flutter/iconsax_flutter.dart';
import 'package:image_picker/image_picker.dart';
import 'package:infinity/l10n/app_localizations.dart';
import 'package:provider/provider.dart';
import 'package:supabase/supabase.dart' show FileOptions;

import '../../providers/auth_provider.dart';
import '../../providers/product_provider.dart';
import '../../services/background_removal_service.dart';
import '../../services/product_description_service.dart';
import '../../services/supabase_service.dart';
import '../../utils/constants.dart';
import '../../utils/safe_state.dart';
import '../../utils/tokens.dart';
import '../../widgets/category_picker_sheet.dart';
import '../../widgets/gradient_app_bar.dart';
import '../../widgets/pressable.dart';
import '../../widgets/role_common.dart';

class AddProductScreen extends StatefulWidget {
  final Map<String, dynamic>? existingProduct;

  const AddProductScreen({super.key, this.existingProduct});

  @override
  State<AddProductScreen> createState() => _AddProductScreenState();
}

class _AddProductScreenState extends State<AddProductScreen> {
  bool get _isEditing => widget.existingProduct != null;

  final _nameController = TextEditingController();
  final _priceController = TextEditingController();
  final _mrpController = TextEditingController();
  final _unitController = TextEditingController(text: '1 pc');
  final _stockController = TextEditingController(text: '0');
  final _descriptionController = TextEditingController();

  final List<_VariantDraft> _variants = [];
  final List<String> _removedVariantIds = [];
  bool _variantsFailed = false;

  List<Map<String, dynamic>> _categories = [];
  String? _selectedCategoryId;
  List<Map<String, dynamic>> _brands = [];
  String? _selectedBrandName;

  String? _myStoreName;
  bool _useCompanyBrand = false;
  List<String> _highlights = [];

  final List<_PhotoSlot> _photos = [];
  static const _maxPhotos = 5;

  bool _removeBackground = true;
  bool _isRemovingBackground = false;

  bool _isLoadingCategories = true;
  bool _optionsFailed = false;
  bool _isGeneratingDescription = false;
  bool _isSaving = false;
  bool _isUploadingImage = false;

  bool _descriptionShort = false;
  int _descriptionWords = 0;
  String? _descriptionError;
  bool _descriptionRetry = true;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingProduct;
    if (existing != null) {
      _nameController.text = existing['name'] as String? ?? '';
      _priceController.text = '${existing['price'] ?? ''}';
      _mrpController.text = existing['mrp'] != null ? '${existing['mrp']}' : '';
      _unitController.text = existing['unit'] as String? ?? '1 pc';
      _stockController.text = '${existing['stock'] ?? 0}';
      _descriptionController.text = existing['description'] as String? ?? '';
      _selectedCategoryId = existing['category_id'] as String?;
      _selectedBrandName = existing['brand'] as String?;
      _useCompanyBrand = (_selectedBrandName ?? '').trim().isNotEmpty;
      final urls = [
        for (final u in (existing['image_urls'] as List?) ?? const [])
          if (u is String && u.isNotEmpty) u,
      ];
      final main = existing['image_url'] as String?;
      if (urls.isEmpty && main != null && main.isNotEmpty) urls.add(main);
      _photos.addAll(urls.map((u) => _PhotoSlot(url: u)));
      _highlights = ProductDescriptionAi.highlightsFrom(existing['about_highlights']);
    }
    _descriptionController.addListener(_onDescriptionChanged);
    _descriptionWords = ProductDescriptionAi.countWords(_descriptionController.text);
    _loadCategories();
    _loadBrands();
    _loadMyStoreName();
    if (existing != null) _loadVariants(existing['id'] as String);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _mrpController.dispose();
    _unitController.dispose();
    _stockController.dispose();
    _descriptionController
      ..removeListener(_onDescriptionChanged)
      ..dispose();
    for (final v in _variants) {
      v.dispose();
    }
    super.dispose();
  }

  Future<void> _loadVariants(String productId) async {
    try {
      final rows = await SupabaseService.client
          .from('product_variants')
          .select('id, name, price, mrp, stock_qty')
          .eq('product_id', productId)
          .order('price');
      safeSetState(() {
        _variantsFailed = false;
        _variants.addAll(rows.map(_VariantDraft.fromRow));
      });
    } catch (e) {
      debugPrint('Product sizes load failed: $e');
      safeSetState(() => _variantsFailed = true);
    }
  }

  void _addVariant() => safeSetState(() => _variants.add(_VariantDraft()));

  void _removeVariant(_VariantDraft v) {
    safeSetState(() {
      _variants.remove(v);
      if (v.id != null) _removedVariantIds.add(v.id!);
    });
    v.dispose();
  }

  Future<void> _saveVariants(String productId) async {
    final client = SupabaseService.client;
    if (_removedVariantIds.isNotEmpty) {
      await client.from('product_variants').delete().inFilter('id', _removedVariantIds);
    }
    for (final v in _variants) {
      final name = v.name.text.trim();
      final price = double.tryParse(v.price.text.trim()) ?? 0;
      if (name.isEmpty || price <= 0) continue;
      final mrp = double.tryParse(v.mrp.text.trim());
      final row = {
        'product_id': productId,
        'name': name,
        'price': price,
        'mrp': (mrp != null && mrp > price) ? mrp : null,
        'stock_qty': int.tryParse(v.stock.text.trim()) ?? 0,
        'is_active': true,
      };
      if (v.id != null) {
        await client.from('product_variants').update(row).eq('id', v.id!);
      } else {
        await client.from('product_variants').insert(row);
      }
    }
  }

  void _onDescriptionChanged() {
    final words = ProductDescriptionAi.countWords(_descriptionController.text);
    if (words == _descriptionWords && !_descriptionShort) return;
    safeSetState(() {
      _descriptionWords = words;
      if (_descriptionShort && words >= ProductDescriptionAi.minWords) {
        _descriptionShort = false;
      }
    });
  }

  Future<void> _loadMyStoreName() async {
    final uid = SupabaseService.client.auth.currentUser?.id;
    if (uid == null) return;
    try {
      final rows = await SupabaseService.client
          .from('stores')
          .select('name')
          .eq('owner_id', uid)
          .limit(1);
      final name = rows.isEmpty ? null : (rows.first['name'] as String?);
      if (mounted && name != null && name.trim().isNotEmpty) {
        safeSetState(() => _myStoreName = name.trim());
      }
    } catch (_) {
      debugPrint('store name lookup failed');
    }
  }

  bool _isPickable(Map<String, dynamic> c) {
    if (c['parent_id'] != null) return true;
    return !_categories.any((x) => x['parent_id'] == c['id']);
  }

  CategoryTree get _categoryTree =>
      CategoryTree.from(_categories.map(PickerCategory.fromRow).toList());

  Future<void> _chooseCategory() async {
    final id = await showCategoryPicker(
      context,
      tree: _categoryTree,
      selectedId: _selectedCategoryId,
    );
    if (id != null) safeSetState(() => _selectedCategoryId = id);
  }

  Future<void> _loadCategories() async {
    try {
      final rows = await SupabaseService.client
          .from('categories')
          .select('id, name, parent_id')
          .eq('is_active', true)
          .order('sort_order');
      safeSetState(() {
        _categories = List<Map<String, dynamic>>.from(rows);
        if (_categories.isNotEmpty && _selectedCategoryId == null) {
          final pickable = _categories.where(_isPickable).toList();
          _selectedCategoryId = (pickable.isNotEmpty ? pickable.first : _categories.first)['id'] as String;
        }
      });
    } catch (_) {
      safeSetState(() => _optionsFailed = true);
    }
    safeSetState(() => _isLoadingCategories = false);
  }

  List<String> _brandSuggestions() {
    final byKey = <String, String>{};
    for (final name in AppConstants.popularBrands) {
      byKey[name.toLowerCase()] = name;
    }
    for (final b in _brands) {
      final name = (b['name'] as String?)?.trim();
      if (name != null && name.isNotEmpty) byKey[name.toLowerCase()] = name;
    }
    for (final p in context.read<ProductProvider>().allProducts) {
      final name = p.brand?.trim();
      if (name != null && name.isNotEmpty) {
        byKey.putIfAbsent(name.toLowerCase(), () => name);
      }
    }
    return byKey.values.toList()..sort((a, b) => a.toLowerCase().compareTo(b.toLowerCase()));
  }

  Future<void> _loadBrands() async {
    try {
      final rows = await SupabaseService.client.from('brands').select('id, name').order('name');
      safeSetState(() => _brands = List<Map<String, dynamic>>.from(rows));
    } catch (_) {
      debugPrint('brands lookup failed');
    }
  }

  Future<void> _pickImages() async {
    final room = _maxPhotos - _photos.length;
    if (room <= 0) return;
    final picked = await ImagePicker().pickMultiImage(
      maxWidth: 1600,
      maxHeight: 1600,
      imageQuality: 100,
    );
    if (picked.isEmpty) return;
    final slots = <_PhotoSlot>[];
    for (final file in picked.take(room)) {
      slots.add(_PhotoSlot(original: await file.readAsBytes(), path: file.path));
    }
    if (!mounted) return;
    safeSetState(() => _photos.addAll(slots));
    if (picked.length > room) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).addProductPhotosSkipped(_maxPhotos),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }
    if (_removeBackground) await _runBackgroundRemoval();
  }

  void _removePhoto(_PhotoSlot slot) => safeSetState(() => _photos.remove(slot));

  void _makeMain(_PhotoSlot slot) => safeSetState(() {
        _photos.remove(slot);
        _photos.insert(0, slot);
      });

  Future<void> _runBackgroundRemoval() async {
    if (_isRemovingBackground) return;
    if (!BackgroundRemovalService.isSupported) return;
    safeSetState(() => _isRemovingBackground = true);
    var failed = false;
    while (mounted) {
      final slot = _photos.where((p) => p.path != null && p.cutout == null && !p.cutoutTried).firstOrNull;
      if (slot == null) break;
      slot.cutoutTried = true;
      final cutout = await BackgroundRemovalService.removeBackground(slot.path!);
      if (!mounted) return;
      if (cutout == null) failed = true;
      safeSetState(() => slot.cutout = cutout);
    }
    if (!mounted) return;
    safeSetState(() => _isRemovingBackground = false);
    if (failed) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context).addProductBgSomeFailed,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      );
    }
  }

  Future<List<String>> _uploadPhotos(String sellerId) async {
    final urls = <String>[];
    safeSetState(() => _isUploadingImage = true);
    try {
      final stamp = DateTime.now().millisecondsSinceEpoch;
      for (var i = 0; i < _photos.length; i++) {
        final slot = _photos[i];
        if (slot.url != null) {
          urls.add(slot.url!);
          continue;
        }
        final useCutout = _removeBackground && slot.cutout != null;
        final bytes = useCutout ? slot.cutout! : slot.original!;
        final path = '$sellerId/$stamp-$i.${useCutout ? 'png' : 'jpg'}';
        await SupabaseService.client.storage.from('product-images').uploadBinary(
              path,
              bytes,
              fileOptions: FileOptions(contentType: useCutout ? 'image/png' : 'image/jpeg'),
            );
        urls.add(SupabaseService.client.storage.from('product-images').getPublicUrl(path));
      }
      return urls;
    } finally {
      if (mounted) safeSetState(() => _isUploadingImage = false);
    }
  }

  bool get _aiBlocked => _isGeneratingDescription || _isSaving;

  String _aiButtonLabel(AppLocalizations l10n) {
    if (_isGeneratingDescription) return l10n.addProductGenerating;
    if (_descriptionShort) return l10n.addProductExtend;
    return l10n.addProductGenerate;
  }

  String _descriptionStatus(AppLocalizations l10n) {
    if (_isGeneratingDescription) return l10n.addProductWritingHelp;
    return l10n.addProductWordCount(
      _descriptionWords,
      ProductDescriptionAi.minWords,
      ProductDescriptionAi.maxWords,
    );
  }

  TextStyle _descriptionStatusStyle() {
    if (!_descriptionShort) {
      return const TextStyle(fontSize: 12, color: AppConstants.textSecondaryColor);
    }
    return const TextStyle(fontSize: 12, color: AppConstants.primaryColor, fontWeight: FontWeight.w600);
  }

  Future<void> _generateDescription() async {
    final l10n = AppLocalizations.of(context);
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      roleSay(context, l10n.addProductErrName);
      return;
    }
    safeSetState(() {
      _isGeneratingDescription = true;
      _descriptionError = null;
      _descriptionRetry = true;
    });
    try {
      final categoryName = _categories.firstWhere(
        (c) => c['id'] == _selectedCategoryId,
        orElse: () => const {},
      )['name'] as String?;
      final draft = await ProductDescriptionAi.write(
        name: name,
        category: categoryName ?? '',
        unit: _unitController.text.trim(),
        notes: _descriptionController.text.trim(),
        store: _myStoreName ?? '',
      );
      if (!mounted) return;
      _descriptionController.text = draft.description;
      safeSetState(() {
        if (draft.highlights.isNotEmpty) _highlights = draft.highlights;
        _descriptionWords = ProductDescriptionAi.countWords(draft.description);
        _descriptionShort = !draft.inRange;
      });
      if (!draft.inRange) {
        roleSay(context, l10n.addProductGenerateShort(draft.words));
      } else if (!draft.fromModel) {
        roleSay(context, _fallbackLine(l10n, draft.fallbackReason));
      }
    } on ProductDescriptionFailure catch (failure) {
      debugPrint('generate description failed: $failure');
      if (mounted) {
        safeSetState(() {
          _descriptionError = _describeFailure(failure, l10n);
          _descriptionRetry = _canRetry(failure.problem);
        });
      }
    } catch (e) {
      debugPrint('generate description failed: $e');
      if (mounted) {
        safeSetState(() => _descriptionError = l10n.addProductGenerateFailed);
      }
    } finally {
      if (mounted) safeSetState(() => _isGeneratingDescription = false);
    }
  }

  String _describeFailure(ProductDescriptionFailure failure, AppLocalizations l10n) {
    return switch (failure.problem) {
      ProductDescriptionProblem.needName => l10n.addProductErrName,
      ProductDescriptionProblem.offline => l10n.addProductGenerateOffline,
      ProductDescriptionProblem.timedOut => l10n.addProductGenerateSlow,
      ProductDescriptionProblem.notSignedIn => l10n.addProductGenerateSignIn,
      ProductDescriptionProblem.notDeployed => l10n.addProductGenerateMissing,
      ProductDescriptionProblem.misconfigured => l10n.addProductGenerateMisconfigured,
      ProductDescriptionProblem.crashed => l10n.addProductGenerateCrashed,
      ProductDescriptionProblem.rateLimited => l10n.addProductGenerateRateLimited,
      ProductDescriptionProblem.unavailable => l10n.addProductGenerateBusy,
      ProductDescriptionProblem.unreachable => l10n.addProductGenerateGarbled,
      ProductDescriptionProblem.empty => l10n.addProductGenerateEmpty,
      ProductDescriptionProblem.refused => failure.message ?? l10n.addProductGenerateFailed,
    };
  }

  String _fallbackLine(AppLocalizations l10n, String reason) {
    return switch (reason) {
      'bad_key' => l10n.addProductGenerateAiRefused,
      'bad_address' || 'bad_request' => l10n.addProductGenerateAiAddress,
      'timeout' || 'upstream' || 'not_json' || 'provider_limit' => l10n.addProductGenerateAiDown,
      _ => l10n.addProductGenerateFromNotes,
    };
  }

  bool _canRetry(ProductDescriptionProblem problem) {
    const hopeless = [
      ProductDescriptionProblem.misconfigured,
      ProductDescriptionProblem.crashed,
    ];
    return !hopeless.contains(problem);
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    final name = _nameController.text.trim();
    final price = double.tryParse(_priceController.text) ?? 0;
    final description = _descriptionController.text.trim();

    if (name.isEmpty || price <= 0 || _selectedCategoryId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(l10n.addProductErrRequired, maxLines: 1, overflow: TextOverflow.ellipsis),
          backgroundColor: AppConstants.dangerColor,
        ),
      );
      return;
    }

    if (_isRemovingBackground) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(l10n.addProductWaitBg, maxLines: 1, overflow: TextOverflow.ellipsis)),
      );
      return;
    }

    safeSetState(() => _isSaving = true);
    try {
      final sellerId = context.read<AuthProvider>().userId;
      final mrp = double.tryParse(_mrpController.text);
      final imageUrls = await _uploadPhotos(sellerId);
      final data = {
        'category_id': _selectedCategoryId,
        'name': name,
        'description': description.isEmpty ? name : description,
        'price': price,
        if (mrp != null && mrp > price) 'mrp': mrp,
        'unit': _unitController.text.trim().isEmpty ? '1 pc' : _unitController.text.trim(),
        'stock': int.tryParse(_stockController.text) ?? 0,
        'about_highlights': _highlights,
        if (imageUrls.isNotEmpty) 'image_url': imageUrls.first,
        if (imageUrls.isNotEmpty) 'image_urls': imageUrls,
        'brand': (_myStoreName == null || _useCompanyBrand) ? _selectedBrandName : null,
      };

      String productId;
      if (_isEditing) {
        productId = widget.existingProduct!['id'] as String;
        await SupabaseService.client.from('products').update(data).eq('id', productId);
      } else {
        final created = await SupabaseService.client
            .from('products')
            .insert({...data, 'seller_id': sellerId, 'is_active': true})
            .select('id')
            .single();
        productId = created['id'] as String;
      }
      if (!_variantsFailed) await _saveVariants(productId);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(l10n.addProductSaveFailed, maxLines: 1, overflow: TextOverflow.ellipsis),
            backgroundColor: AppConstants.dangerColor,
          ),
        );
      }
    } finally {
      if (mounted) safeSetState(() => _isSaving = false);
    }
  }

  Widget _categoryField() {
    final l10n = AppLocalizations.of(context);
    if (_isLoadingCategories) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_optionsFailed && _categories.isEmpty) {
      return Container(
        padding: const EdgeInsets.fromLTRB(14, 8, 6, 8),
        decoration: BoxDecoration(
          color: AppConstants.primaryColor.withOpacity(0.06),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Row(
          children: [
            const Icon(Iconsax.warning_2, size: 18, color: AppConstants.primaryColor),
            const SizedBox(width: 10),
            Expanded(
 
