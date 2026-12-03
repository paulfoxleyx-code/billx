import 'package:flutter/services.dart';
import 'package:pdf/widgets.dart' as pw;

/// Loads bundled Unicode TTF fonts (`NotoSans` + `NotoSansArabic` fallback)
/// for both PDF generation (`package:pdf`) and Flutter Canvas rendering so
/// currency symbols like `₹` (U+20B9), `AED`, `SAR`, and Arabic scripts
/// render cleanly offline across all platforms.
class PdfFontLoader {
  const PdfFontLoader._();

  static const String regularAsset = 'assets/fonts/NotoSans-Regular.ttf';
  static const String boldAsset = 'assets/fonts/NotoSans-Bold.ttf';
  static const String arabicRegularAsset =
      'assets/fonts/NotoSansArabic-Regular.ttf';
  static const String arabicBoldAsset =
      'assets/fonts/NotoSansArabic-Bold.ttf';

  static pw.Font? _regular;
  static pw.Font? _bold;
  static pw.Font? _arabicRegular;
  static pw.Font? _arabicBold;
  static bool _canvasFontsLoaded = false;

  static Future<pw.ThemeData> loadTheme() async {
    final regular = _regular ??= pw.Font.ttf(
      await rootBundle.load(regularAsset),
    );
    final bold = _bold ??= pw.Font.ttf(
      await rootBundle.load(boldAsset),
    );
    final arabicRegular = _arabicRegular ??= pw.Font.ttf(
      await rootBundle.load(arabicRegularAsset),
    );
    final arabicBold = _arabicBold ??= pw.Font.ttf(
      await rootBundle.load(arabicBoldAsset),
    );
    return pw.ThemeData.withFont(
      base: regular,
      bold: bold,
      fontFallback: [regular, arabicRegular, arabicBold],
    );
  }

  /// Registers `NotoSans` and `NotoSansArabic` into Flutter's engine [FontLoader]
  /// so offscreen Canvas painters resolve bundled fonts reliably even inside
  /// pure unit/golden test harnesses.
  static Future<void> ensureCanvasFontsLoaded() async {
    if (_canvasFontsLoaded) return;
    try {
      final notoLoader = FontLoader('NotoSans')
        ..addFont(rootBundle.load(regularAsset))
        ..addFont(rootBundle.load(boldAsset));
      final arabicLoader = FontLoader('NotoSansArabic')
        ..addFont(rootBundle.load(arabicRegularAsset))
        ..addFont(rootBundle.load(arabicBoldAsset));
      await Future.wait([notoLoader.load(), arabicLoader.load()]);
      _canvasFontsLoaded = true;
    } catch (_) {
      // If rootBundle or FontLoader is already initialized via pubspec fonts.
    }
  }

  /// Clears cached font instances (for unit tests).
  static void resetCache() {
    _regular = null;
    _bold = null;
    _arabicRegular = null;
    _arabicBold = null;
    _canvasFontsLoaded = false;
  }
}
