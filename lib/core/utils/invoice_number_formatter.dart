/// Helper for India Financial Year (Apr-Mar) identifiers and GST Rule 46(b)
/// invoice numbering (`<= 16` characters, consecutive, unique per series & FY).
class InvoiceNumberFormatter {
  InvoiceNumberFormatter._();

  /// India CGST Rules Rule 46(b) maximum invoice number length.
  static const int gstMaxLength = 16;

  /// Returns canonical India FY label `'YYYY-YY'` (e.g., `2026-27` for Apr 2026 - Mar 2027).
  static String indiaFinancialYear(DateTime date) {
    final startYear = date.month >= DateTime.april ? date.year : date.year - 1;
    final endYearShort = ((startYear + 1) % 100).toString().padLeft(2, '0');
    return '$startYear-$endYearShort';
  }

  /// Returns compact `'YY-YY'` FY token (e.g. `26-27`) from a canonical `'YYYY-YY'` string.
  static String shortFinancialYear(String financialYear) {
    final parts = financialYear.split('-');
    if (parts.length == 2 && parts[0].length == 4 && parts[1].length == 2) {
      return '${parts[0].substring(2)}-${parts[1]}';
    }
    return financialYear.replaceAll(RegExp(r'[^A-Za-z0-9-]'), '');
  }

  /// Sanitizes a document series prefix (`A-Z0-9-`, max 6 chars, default `'INV'`).
  static String sanitizeSeries(String series) {
    final cleaned = series.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');
    if (cleaned.isEmpty) return 'INV';
    return cleaned.length > 6 ? cleaned.substring(0, 6) : cleaned;
  }

  /// Formats a consecutive sequence number for [series] and [financialYear]
  /// guaranteed to stay within [gstMaxLength] (16 chars) using only `A-Z`, `0-9`, and `-`.
  static String formatInvoiceNumber({
    String series = 'INV',
    required String financialYear,
    required int sequence,
  }) {
    if (sequence <= 0) {
      throw ArgumentError.value(sequence, 'sequence', 'Must be >= 1');
    }

    final cleanSeries = sanitizeSeries(series);
    final shortFy = shortFinancialYear(financialYear); // 5 chars e.g. '26-27'
    final compactFy = shortFy.replaceAll('-', ''); // 4 chars e.g. '2627'

    final seqStr = sequence.toString().padLeft(4, '0');
    final standard = '$cleanSeries-$shortFy-$seqStr';
    if (standard.length <= gstMaxLength) {
      return standard;
    }

    final compact = '$cleanSeries-$compactFy-$seqStr';
    if (compact.length <= gstMaxLength) {
      return compact;
    }

    // Reserve space for '-$compactFy-$seqStr' and trim series prefix cleanly.
    final suffix = '-$compactFy-${sequence.toString()}';
    final availableForSeries = gstMaxLength - suffix.length;
    if (availableForSeries >= 1) {
      final prefix = cleanSeries.length > availableForSeries
          ? cleanSeries.substring(0, availableForSeries)
          : cleanSeries;
      return '$prefix$suffix';
    }

    final raw = '$cleanSeries-$sequence';
    return raw.length <= gstMaxLength
        ? raw
        : raw.substring(raw.length - gstMaxLength);
  }
}
