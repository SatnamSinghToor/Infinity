/// The delivery-fee rule, in one place.
///
/// Three copies of "₹29 under ₹299, per seller" used to live in the app, in
/// `create-razorpay-order` and in `place_order`. The server's copy reads the
/// numbers from `platform_config` (`delivery.base_fee`,
/// `delivery.free_threshold`, `delivery.charge_per_store`) with these same
/// defaults; this file is the app's reading of that table, and
/// `create-razorpay-order` reads the same rows. Change the fee by inserting
/// a row, not by editing a constant.
library;

class DeliveryPricing {
  const DeliveryPricing({
    this.freeThreshold = defaultFreeThreshold,
    this.baseFee = defaultBaseFee,
    this.perStore = true,
  });

  /// What applies when `platform_config` has no row (and what place_order
  /// falls back to).
  static const double defaultFreeThreshold = 299;
  static const double defaultBaseFee = 29;

  static const keyFreeThreshold = 'delivery.free_threshold';
  static const keyBaseFee = 'delivery.base_fee';
  static const keyPerStore = 'delivery.charge_per_store';

  /// The `platform_config` keys the app needs; what to `select` by.
  static const keys = [keyFreeThreshold, keyBaseFee, keyPerStore];

  final double freeThreshold;
  final double baseFee;

  /// Charge once per seller whose goods are under the threshold (true), or
  /// once for the whole cart (false).
  final bool perStore;

  static const defaults = DeliveryPricing();

  /// Build from `platform_config` rows (`key`, `numeric_value`, `value`).
  /// Unknown or malformed rows are ignored; a missing key keeps its default.
  factory DeliveryPricing.fromConfigRows(Iterable<Map<String, dynamic>> rows) {
    var threshold = defaultFreeThreshold;
    var fee = defaultBaseFee;
    var perStore = true;
    for (final row in rows) {
      final key = row['key'];
      final number =
          (row['numeric_value'] as num?)?.toDouble() ??
          double.tryParse('${row['value'] ?? ''}');
      switch (key) {
        case keyFreeThreshold:
          if (number != null && number >= 0) threshold = number;
        case keyBaseFee:
          if (number != null && number >= 0) fee = number;
        case keyPerStore:
          final raw = '${row['value'] ?? ''}'.trim().toLowerCase();
          if (raw == 'true' || raw == 'false') perStore = raw == 'true';
      }
    }
    return DeliveryPricing(
      freeThreshold: threshold,
      baseFee: fee,
      perStore: perStore,
    );
  }

  /// The fee for one seller's slice of the cart.
  double feeForSubtotal(double subtotal) =>
      subtotal > 0 && subtotal < freeThreshold ? baseFee : 0;

  /// The fee for a cart given each seller's subtotal.
  double feeForSellerSubtotals(Iterable<double> sellerSubtotals) {
    if (perStore) {
      var fee = 0.0;
      for (final subtotal in sellerSubtotals) {
        fee += feeForSubtotal(subtotal);
      }
      return fee;
    }
    var total = 0.0;
    for (final subtotal in sellerSubtotals) {
      total += subtotal;
    }
    return feeForSubtotal(total);
  }
}
