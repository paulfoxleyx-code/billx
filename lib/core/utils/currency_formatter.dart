import 'package:intl/intl.dart';
import 'money.dart';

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

  static String formatMinor(
    int minorUnits, {
    String currency = 'INR',
    bool includeDecimals = false,
  }) {
    return Money.fromMinor(minorUnits, currency: currency)
        .format(includeDecimals: includeDecimals);
  }

  static String formatWithoutSymbol(num amount) {
    final formatted = _inrFormat.format(amount);
    return formatted.replaceAll('₹', '').trim();
  }
}
