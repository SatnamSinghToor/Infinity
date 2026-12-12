import 'cart_item.dart';
import 'product.dart';

class Order {
  final String id;
  final List<CartItem> items;
  final double totalAmount;
  final String address;
  final String phone;
  final String name;
  final DateTime dateTime;
  final String status;
  final String? deliveryId;

  final double deliveryFee;

  final double walletUsed;

  final double tip;

  final double? subtotal;
  final double? discount;

  final String paymentMethod;
  final String paymentStatus;

  final String? sellerGstin;
  final String? placeOfSupplyState;
  final String? taxInvoiceNumber;
  final DateTime? taxInvoiceIssuedAt;
  final bool legacyInvoice;
  final DateTime? deliveredAt;

  Order({
    required this.id,
    required this.items,
    required this.totalAmount,
    required this.address,
    required this.phone,
    required this.name,
    required this.dateTime,
    this.status = 'pending',
    this.deliveryId,
    this.deliveryFee = 0,
    this.walletUsed = 0,
    this.tip = 0,
    this.subtotal,
    this.discount,
    this.paymentMethod = 'cod',
    this.paymentStatus = 'pending',
    this.sellerGstin,
    this.placeOfSupplyState,
    this.taxInvoiceNumber,
    this.taxInvoiceIssuedAt,
    this.legacyInvoice = true,
    this.deliveredAt,
  });

  Order copyWith({String? status}) => Order(
        id: id,
        items: items,
        totalAmount: totalAmount,
        address: address,
        phone: phone,
        name: name,
        dateTime: dateTime,
        status: status ?? this.status,
        deliveryId: deliveryId,
        deliveryFee: deliveryFee,
        walletUsed: walletUsed,
        tip: tip,
        subtotal: subtotal,
        discount: discount,
        paymentMethod: paymentMethod,
        paymentStatus: paymentStatus,
        sellerGstin: sellerGstin,
        placeOfSupplyState: placeOfSupplyState,
        taxInvoiceNumber: taxInvoiceNumber,
        taxInvoiceIssuedAt: taxInvoiceIssuedAt,
        legacyInvoice: legacyInvoice,
        deliveredAt: deliveredAt,
      );

  static const selectColumns =
      'id, status, total_amount, delivery_address, created_at, delivery_id, '
      'delivery_fee, wallet_used, tip, subtotal, discount, payment_method, '
      'payment_status, seller_gstin, place_of_supply_state, tax_invoice_number, '
      'tax_invoice_issued_at, legacy_invoice, delivered_at, '
      'order_items(id, product_id, quantity, price_at_purchase, product_name, '
      'variant_id, variant_name, variant, hsn_code, tax_rate, taxable_value, '
      'tax_amount, cgst, sgst, igst, '
      'products(id, name, description, price, discount_price, image_url, '
      'image_urls, unit, rating, is_veg, stock, seller_id, categories(name)))';

  static double? _num(dynamic v) =>
      v is num ? v.toDouble() : double.tryParse(v?.toString() ?? '');

  static DateTime? _ts(dynamic v) =>
      v is String && v.isNotEmpty ? DateTime.tryParse(v) : null;

  static String? _nonEmpty(dynamic v) {
    final s = (v ?? '').toString().trim();
    return s.isEmpty ? null : s;
  }

  factory Order.fromSupabaseRow(Map<String, dynamic> row) {
    final itemRows = (row['order_items'] as List?) ?? const [];
    final items = <CartItem>[];
    for (final raw in itemRows) {
      if (raw is! Map) continue;
      final line = Map<String, dynamic>.from(raw);
      final productRow = line['products'] is Map
          ? Map<String, dynamic>.from(line['products'] as Map)
          : null;
      final paid = _num(line['price_at_purchase']) ?? _num(line['price']);
      final productId =
          _nonEmpty(line['product_id']) ?? _nonEmpty(productRow?['id']) ?? '';
      final frozenName = _nonEmpty(line['product_name']);
      final product = productRow != null
          ? Product.fromSupabaseRow(productRow)
          : Product(
              id: productId,
              name: frozenName ?? 'Item',
              description: '',
              price: paid ?? 0,
              originalPrice: paid ?? 0,
              category: '',
              isAvailable: false,
              stock: 0,
            );
      final rawVariant = _nonEmpty(line['variant']);
      final variantId = _nonEmpty(line['variant_id']);
      items.add(
        CartItem(
          id: _nonEmpty(line['id']),
          product: product,
          quantity: (line['quantity'] as num?)?.toInt() ?? 1,
          variantId: variantId,
          variantName: _nonEmpty(line['variant_name']) ??
              (variantId != null ? rawVariant : null),
          purchasePrice: paid ?? (productRow == null ? product.price : null),
          snapshotName: frozenName,
          hasLiveProduct: productRow != null,
          hsnCode: _nonEmpty(line['hsn_code']),
          taxRate: _num(line['tax_rate']),
          taxableValue: _num(line['taxable_value']),
          taxAmount: _num(line['tax_amount']),
          cgst: _num(line['cgst']),
          sgst: _num(line['sgst']),
          igst: _num(line['igst']),
        ),
      );
    }

    return Order(
      id: row['id'] as String,
      items: items,
      totalAmount: _num(row['total_amount']) ?? 0,
      address: row['delivery_address'] as String? ?? '',
      phone: '',
      name: '',
      dateTime:
          DateTime.tryParse(row['created_at'] as String? ?? '') ?? DateTime.now(),
      status: row['status'] as String? ?? 'pending',
      deliveryId: row['delivery_id'] as String?,
      deliveryFee: _num(row['delivery_fee']) ?? 0,
      walletUsed: _num(row['wallet_used']) ?? 0,
      tip: _num(row['tip']) ?? 0,
      subtotal: _num(row['subtotal']),
      discount: _num(row['discount']),
      paymentMethod: _nonEmpty(row['payment_method']) ?? 'cod',
      paymentStatus: _nonEmpty(row['payment_status']) ?? 'pending',
      sellerGstin: _nonEmpty(row['seller_gstin']),
      placeOfSupplyState: _nonEmpty(row['place_of_supply_state']),
      taxInvoiceNumber: _nonEmpty(row['tax_invoice_number']),
      taxInvoiceIssuedAt: _ts(row['tax_invoice_issued_at']),
      legacyInvoice: row['legacy_invoice'] as bool? ?? true,
      deliveredAt: _ts(row['delivered_at']),
    );
  }

  String get formattedDate {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    final h12 = dateTime.hour % 12 == 0 ? 12 : dateTime.hour % 12;
    final ap = dateTime.hour < 12 ? 'AM' : 'PM';
    return '${dateTime.day} ${months[dateTime.month - 1]} ${dateTime.year}, '
        '$h12:${dateTime.minute.toString().padLeft(2, '0')} $ap';
  }

  String get shortRef =>
      '#${(id.length > 8 ? id.substring(0, 8) : id).toUpperCase()}';

  String get statusLabel {
    return status
        .split('_')
        .map((w) => w.isEmpty ? w : w[0].toUpperCase() + w.substring(1))
        .join(' ');
  }

  double get itemsSubtotal =>
      items.fold(0.0, (sum, item) => sum + item.totalPrice);

  double get effectiveDiscount {
    final recorded = discount;
    if (recorded != null && recorded > 0) return recorded;
    final remainder = (subtotal ?? itemsSubtotal) +
        deliveryFee +
        tip -
        walletUsed -
        totalAmount;
    return remainder > 0.009 ? remainder : 0;
  }

  bool get hasTaxSnapshot => items.any((i) => i.hasTaxSnapshot);

  double get totalCgst => items.fold(0.0, (s, i) => s + (i.cgst ?? 0));
  double get totalSgst => items.fold(0.0, (s, i) => s + (i.sgst ?? 0));
  double get totalIgst => items.fold(0.0, (s, i) => s + (i.igst ?? 0));
  double get totalTax =>
      hasTaxSnapshot
          ? items.fold(0.0, (s, i) => s + (i.taxAmount ?? 0))
          : 0;

  static int stepIndexFor(String status) {
    switch (status.toLowerCase()) {
      case 'cancelled':
        return -1;
      case 'confirmed':
        return 0;
      case 'preparing':
      case 'ready_for_pickup':
        return 1;
      case 'out_for_delivery':
        return 2;
      case 'delivered':
        return 3;
      default:
        return 0;
    }
  }

  int get stepIndex => stepIndexFor(status);
}
