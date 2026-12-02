import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';

/// Immutable monetary amount represented strictly as integer minor units
/// (e.g., paise for INR, cents for USD) to eliminate floating-point drift.
class Money extends Equatable implements Comparable<Money> {
  final int minorUnits;
  final String currency;

  const Money.fromMinor(
    this.minorUnits, {
    this.currency = 'INR',
  });

  static const Money zero = Money.fromMinor(0);

  /// Converts a major-unit numeric value (e.g. `19.99` rupees) into rounded minor units.
  factory Money.fromMajor(
    num amount, {
    String currency = 'INR',
  }) {
    final factor = minorUnitsPerMajor(currency);
    return Money.fromMinor(
      (amount * factor).round(),
      currency: currency.toUpperCase(),
    );
  }

  /// Returns `10^decimalDigits` for ISO-4217 currency codes.
  static int minorUnitsPerMajor(String currency) {
    switch (currency.toUpperCase().trim()) {
      case 'JPY':
      case 'KRW':
      case 'VND':
      case 'IDR':
        return 1;
      case 'BHD':
      case 'JOD':
      case 'KWD':
      case 'OMR':
      case 'TND':
        return 1000;
      default:
        return 100;
    }
  }

  static int decimalDigitsFor(String currency) {
    final factor = minorUnitsPerMajor(currency);
    if (factor == 1) return 0;
    if (factor == 1000) return 3;
    return 2;
  }

  static String symbolFor(String currency) {
    switch (currency.toUpperCase().trim()) {
      case 'USD':
      case 'CAD':
      case 'AUD':
      case 'SGD':
        return r'$';
      case 'GBP':
        return '£';
      case 'EUR':
        return '€';
      case 'AED':
        return 'AED ';
      case 'SAR':
        return 'SAR ';
      case 'INR':
      default:
        return '₹';
    }
  }

  int get scale => minorUnitsPerMajor(currency);

  double get majorUnits => minorUnits / scale;

  Money operator +(Money other) {
    _assertSameCurrency(other);
    return Money.fromMinor(minorUnits + other.minorUnits, currency: currency);
  }

  Money operator -(Money other) {
    _assertSameCurrency(other);
    return Money.fromMinor(minorUnits - other.minorUnits, currency: currency);
  }

  Money operator -() => Money.fromMinor(-minorUnits, currency: currency);

  Money multiply(int quantity) =>
      Money.fromMinor(minorUnits * quantity, currency: currency);

  /// Computes a percentage using integer basis points (`percent * 100`) and halves-up rounding.
  Money percentage(num percent) {
    final basisPoints = (percent * 100).round();
    final rawNumerator = minorUnits * basisPoints;
    final rounded = rawNumerator >= 0
        ? (rawNumerator + 5000) ~/ 10000
        : -((-rawNumerator + 5000) ~/ 10000);
    return Money.fromMinor(rounded, currency: currency);
  }

  void _assertSameCurrency(Money other) {
    if (currency.toUpperCase() != other.currency.toUpperCase()) {
      throw ArgumentError(
        'Cannot operate across different currencies: $currency vs ${other.currency}',
      );
    }
  }

  String format({bool includeDecimals = false}) {
    final digits = includeDecimals ? decimalDigitsFor(currency) : 0;
    final locale = currency.toUpperCase() == 'INR' ? 'en_IN' : 'en_US';
    final formatter = NumberFormat.currency(
      locale: locale,
      symbol: symbolFor(currency),
      decimalDigits: digits,
    );
    return formatter.format(majorUnits);
  }

  @override
  int compareTo(Money other) {
    _assertSameCurrency(other);
    return minorUnits.compareTo(other.minorUnits);
  }

  @override
  List<Object?> get props => [minorUnits, currency.toUpperCase()];
}
