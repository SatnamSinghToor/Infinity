import 'package:flutter_test/flutter_test.dart';

import 'package:infinity/models/product.dart';
import 'package:infinity/models/product_variant.dart';

void main() {
  test('reads real product_variants columns, including null mrp', () {
    final v = ProductVariant.fromMap(const {
      'id': 'v1',
      'product_id': 'p1',
      'name': '5 kg',
      'price': 450,
      'mrp': null,
      'stock_qty': 7,
      'is_active': true,
    });

    expect(v.label, '5 kg');
    expect(v.price, 450);
    expect(v.mrp, 450);
    expect(v.stock, 7);
    expect(v.isAvailable, isTrue);
    expect(v.discountPercent, 0);
  });

  test('still accepts legacy map keys', () {
    final v = ProductVariant.fromMap(const {
      'id': 'v2',
      'label': '1 kg',
      'price': 90,
      'mrp': 100,
      'stock': 3,
      'is_available': false,
    });

    expect(v.label, '1 kg');
    expect(v.mrp, 100);
    expect(v.stock, 3);
    expect(v.isAvailable, isFalse);
    expect(v.discountPercent, 10);
  });

  test(
    'Product.fromSupabaseRow keeps active variants and drops inactive ones',
    () {
      final p = Product.fromSupabaseRow(const {
        'id': 'p1',
        'name': 'Rice',
        'price': 100,
        'discount_price': null,
        'stock': 0, // base stock may be 0 while sizes have their own stock
        'seller_id': 's1',
        'product_variants': [
          {
            'id': 'v1',
            'name': '5 kg',
            'price': 450,
            'mrp': 499,
            'stock_qty': 4,
            'is_active': true,
          },
          {
            'id': 'v2',
            'name': 'Retired 10 kg',
            'price': 850,
            'mrp': null,
            'stock_qty': 9,
            'is_active': false,
          },
        ],
      });

      expect(p.variants, hasLength(1));
      expect(p.getVariant('v1')?.stock, 4);
      expect(p.getVariant('v2'), isNull);
      expect(p.canAddMore(variantId: 'v1'), isTrue);
      expect(p.canAddMore(variantId: 'v2'), isFalse);
      expect(p.canAddMore(variantId: 'unknown'), isFalse);
    },
  );
}
