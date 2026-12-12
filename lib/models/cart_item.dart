import 'product.dart';

class CartItem {
  final String? id;
  final Product product;
  int quantity;
  final String? variantId;
  final String? variantName;
  final double? variantPrice;

  final double? purchasePrice;

  final String? snapshotName;

  final String? snapshotImageUrl;

  final bool hasLiveProduct;

  final String? hsnCode;
  final double? taxRate;
  final double? taxableValue;
  final double? taxAmount;
  final double? cgst;
  final double? sgst;
  final double? igst;

  CartItem({
    this.id,
    required this.product,
    this.quantity = 1,
    this.variantId,
    this.variantName,
    this.variantPrice,
    this.purchasePrice,
    this.snapshotName,
    this.snapshotImageUrl,
    this.hasLiveProduct = true,
    this.hsnCode,
    this.taxRate,
    this.taxableValue,
    this.taxAmount,
    this.cgst,
    this.sgst,
    this.igst,
  });

  String get cartKey => variantId != null ? '${product.id}:$variantId' : product.id;

  double get unitPrice => purchasePrice ?? variantPrice ?? product.price;

  double get totalPrice => unitPrice * quantity;

  String get displayName {
    final frozen = snapshotName?.trim();
    if (frozen != null && frozen.isNotEmpty) return frozen;
    return product.name;
  }

  String get displayVariant => (variantName ?? '').trim();

  List<String> get displayGallery {
    final frozen = snapshotImageUrl?.trim();
    if (frozen != null && frozen.isNotEmpty) {
      return [frozen, ...product.gallery.where((u) => u != frozen)];
    }
    return product.gallery;
  }

  bool get hasTaxSnapshot =>
      taxAmount != null || cgst != null || sgst != null || igst != null;
}
