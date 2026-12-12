class ProductVariant {
  final String id;
  final String label;
  final double price;
  final double mrp;
  final int stock;
  final bool isAvailable;
  final String? discountLabel;

  const ProductVariant({
    required this.id,
    required this.label,
    required this.price,
    required this.mrp,
    required this.stock,
    this.isAvailable = true,
    this.discountLabel,
  });

  factory ProductVariant.fromMap(Map<String, dynamic> map) {
    final price = (map['price'] as num?)?.toDouble() ?? 0;
    return ProductVariant(
      id: map['id'] as String,
      label: (map['name'] ?? map['label'] ?? '') as String,
      price: price,
      mrp: (map['mrp'] as num?)?.toDouble() ?? price,
      stock: ((map['stock_qty'] ?? map['stock']) as num?)?.toInt() ?? 0,
      isAvailable:
          (map['is_active'] ?? map['is_available']) as bool? ?? true,
      discountLabel: map['discount_label'] as String?,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'name': label,
      'label': label,
      'price': price,
      'mrp': mrp,
      'stock_qty': stock,
      'stock': stock,
      'is_active': isAvailable,
      'is_available': isAvailable,
      'discount_label': discountLabel,
    };
  }

  int get discountPercent {
    if (mrp > 0) {
      return ((mrp - price) / mrp * 100).round();
    }
    return 0;
  }

  String get discountDisplay {
    if (discountLabel != null && discountLabel!.isNotEmpty) {
      return discountLabel!;
    }
    if (discountPercent > 0) {
      return '$discountPercent% OFF';
    }
    return '';
  }

  ProductVariant copyWith({
    String? id,
    String? label,
    double? price,
    double? mrp,
    int? stock,
    bool? isAvailable,
    String? discountLabel,
  }) {
    return ProductVariant(
      id: id ?? this.id,
      label: label ?? this.label,
      price: price ?? this.price,
      mrp: mrp ?? this.mrp,
      stock: stock ?? this.stock,
      isAvailable: isAvailable ?? this.isAvailable,
      discountLabel: discountLabel ?? this.discountLabel,
    );
  }
}

extension ProductVariantFormat on ProductVariant {
  String get formattedPrice => '₹${price.toStringAsFixed(price.truncateToDouble() == price ? 0 : 2)}';
  
  String get formattedMrp => '₹${mrp.toStringAsFixed(mrp.truncateToDouble() == mrp ? 0 : 2)}';
}