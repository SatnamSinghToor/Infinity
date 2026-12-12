import 'package:intl/intl.dart';

String formatRupees(num amount) {
  final whole = amount == amount.roundToDouble();
  final formatter = NumberFormat.decimalPatternDigits(
    locale: 'en_IN',
    decimalDigits: whole ? 0 : 2,
  );
  return '₹${formatter.format(amount)}';
}
