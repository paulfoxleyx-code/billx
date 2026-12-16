/// Shared precision helpers for 3-decimal (milli-unit) quantities.
///
/// Storing quantities in integer thousandths (`1.000 = 1000`) eliminates
/// floating-point rounding drift across SQLite ledgers and checkout totals
/// while preserving whole-number compatibility (`piece`, `pack`, `box`).
class QuantityFormatter {
  const QuantityFormatter._();

  static const int scale = 1000;

  static int toMilli(double quantity) => (quantity * scale).round();

  static double fromMilli(int milli) => milli / scale;

  /// Converts an exact milli-unit quantity into a legacy integer display/fallback.
  /// For exact integer quantities returns the exact integer; for fractional
  /// quantities < 1 returns 1 when positive so legacy integer-only checks
  /// treat a non-empty cart line as active.
  static int toLegacyInt(int milli, {bool minimumOneIfPositive = false}) {
    if (milli == 0) return 0;
    final floored = milli ~/ scale;
    if (minimumOneIfPositive && milli > 0 && floored == 0) {
      return 1;
    }
    return floored;
  }

  /// Computes exact minor-unit subtotal (`unitPriceMinor * quantityMilli / 1000`)
  /// using symmetric half-up integer rounding.
  static int computeLineTotalMinor({
    required int unitPriceMinor,
    required int quantityMilli,
  }) {
    if (unitPriceMinor == 0 || quantityMilli == 0) return 0;
    final negative = (unitPriceMinor < 0) ^ (quantityMilli < 0);
    final product = unitPriceMinor.abs() * quantityMilli.abs();
    final rounded = (product + (scale ~/ 2)) ~/ scale;
    return negative ? -rounded : rounded;
  }

  /// Formats milli-units concisely (`1000 -> "1"`, `1500 -> "1.5"`, `250 -> "0.25"`).
  static String formatMilli(int milli) {
    final negative = milli < 0;
    final absVal = milli.abs();
    final whole = absVal ~/ scale;
    final rem = absVal % scale;
    final prefix = negative && absVal > 0 ? '-' : '';
    if (rem == 0) {
      return '$prefix$whole';
    }
    var frac = rem.toString().padLeft(3, '0');
    frac = frac.replaceFirst(RegExp(r'0+$'), '');
    return '$prefix$whole.$frac';
  }

  /// Formats a double quantity with up to 3 decimal places without trailing zeros.
  static String formatDouble(double quantity) =>
      formatMilli(toMilli(quantity));

  /// Parses user quantity input into milli-units. Returns `null` if invalid.
  static int? tryParseMilli(
    String raw, {
    required bool allowFractional,
  }) {
    final clean = raw.trim();
    if (clean.isEmpty) return null;
    if (!allowFractional) {
      final intVal = int.tryParse(clean);
      return intVal != null ? intVal * scale : null;
    }
    final doubleVal = double.tryParse(clean);
    if (doubleVal == null || doubleVal.isNaN || doubleVal.isInfinite) {
      return null;
    }
    return toMilli(doubleVal);
  }
}
