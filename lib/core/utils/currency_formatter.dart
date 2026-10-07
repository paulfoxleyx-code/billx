import 'package:intl/intl.dart';

/// Formatter for Indian Rupee currency representations.
class CurrencyFormatter {
  CurrencyFormatter._();

  static final NumberFormat _inrFormat = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  static String format(num amount) {
    return _inrFormat.format(amount);
  }

  static String formatWithoutSymbol(num amount) {
    final formatted = _inrFormat.format(amount);
    return formatted.replaceAll('₹', '').trim();
  }
}
