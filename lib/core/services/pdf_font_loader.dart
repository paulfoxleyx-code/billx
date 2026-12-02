import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

/// Loads bundled Unicode TTF fonts (`NotoSans`) for PDF generation so
/// currency symbols like `₹` (U+20B9) and Latin text render reliably across
/// all platforms without missing-glyph boxes.
class PdfFontLoader {
  const PdfFontLoader._();

  static const String regularAsset = 'assets/fonts/NotoSans-Regular.ttf';
  static const String boldAsset = 'assets/fonts/NotoSans-Bold.ttf';

  static pw.Font? _regular;
  static pw.Font? _bold;

  static Future<pw.ThemeData> loadTheme() async {
    final regular = _regular ??= pw.Font.ttf(
      await rootBundle.load(regularAsset),
    );
    final bold = _bold ??= pw.Font.ttf(
      await rootBundle.load(boldAsset),
    );
    return pw.ThemeData.withFont(
      base: regular,
      bold: bold,
    );
  }

  /// Clears cached font instances (for unit tests).
  static void resetCache() {
    _regular = null;
    _bold = null;
  }
}
