import 'dart:io';
import 'dart:typed_data';

import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../../core/services/pdf_font_loader.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/barcode_label_item.dart';

/// Metadata + encoded bytes returned when building a barcode label PDF.
class BarcodePdfDocumentResult {
  final Uint8List bytes;
  final int pageCount;
  final int totalLabelsCount;
  final PdfPageFormat pageFormat;

  const BarcodePdfDocumentResult({
    required this.bytes,
    required this.pageCount,
    required this.totalLabelsCount,
    required this.pageFormat,
  });
}

/// Generates sticker and A4 3x8 grid barcode label PDFs with bundled `NotoSans`
/// Unicode fonts (`₹` support) and shares them via `share_plus`.
class BarcodeLabelPdfService {
  const BarcodeLabelPdfService._();

  static const int a4Columns = 3;
  static const int a4Rows = 8;
  static const int a4LabelsPerPage = a4Columns * a4Rows;

  static pw.Barcode toPdfBarcode(BarcodeType type) {
    switch (type) {
      case BarcodeType.ean13:
        return pw.Barcode.ean13();
      case BarcodeType.ean8:
        return pw.Barcode.ean8();
      case BarcodeType.upca:
        return pw.Barcode.upcA();
      case BarcodeType.qr:
        return pw.Barcode.qrCode();
      case BarcodeType.code128:
        return pw.Barcode.code128();
    }
  }

  static String formatPriceInr(double price) {
    if (price == price.roundToDouble()) {
      return '\u20B9${price.toInt()}';
    }
    return '\u20B9${price.toStringAsFixed(2)}';
  }

  /// Resolves exact PDF page format from [settings].
  static PdfPageFormat resolvePageFormat(BarcodeSettings settings) {
    if (settings.labelSize == BarcodeLabelSize.a4Sheet3x8) {
      return PdfPageFormat.a4;
    }
    return PdfPageFormat(
      settings.effectiveWidthMm * PdfPageFormat.mm,
      settings.effectiveHeightMm * PdfPageFormat.mm,
      marginAll: 2.0 * PdfPageFormat.mm,
    );
  }

  /// Builds encoded PDF bytes plus page/format metadata for [items].
  static Future<BarcodePdfDocumentResult> buildPdf({
    required List<BarcodeLabelItem> items,
    required BarcodeSettings settings,
    String businessName = '',
    pw.ThemeData? themeOverride,
  }) async {
    final expanded = <BarcodeLabelItem>[];
    for (final item in items) {
      if (item.barcodeValue.trim().isEmpty) continue;
      final count = item.copies.clamp(1, 99);
      for (var i = 0; i < count; i++) {
        expanded.add(item);
      }
    }
    if (expanded.isEmpty) {
      throw ArgumentError('At least one product with a barcode is required');
    }

    final theme = themeOverride ?? await PdfFontLoader.loadTheme();
    final pageFormat = resolvePageFormat(settings);
    final doc = pw.Document(theme: theme);
    final trimmedBusiness = businessName.trim();

    var pageCount = 0;
    if (settings.labelSize == BarcodeLabelSize.a4Sheet3x8) {
      const sheetMarginMm = 8.0;
      const colGapMm = 4.0;
      const rowGapMm = 3.0;
      final cellWidth =
          ((210.0 - sheetMarginMm * 2 - colGapMm * (a4Columns - 1)) /
                  a4Columns) *
              PdfPageFormat.mm;
      final cellHeight =
          ((297.0 - sheetMarginMm * 2 - rowGapMm * (a4Rows - 1)) / a4Rows) *
              PdfPageFormat.mm;

      for (var start = 0; start < expanded.length; start += a4LabelsPerPage) {
        final chunk = expanded.sublist(
          start,
          (start + a4LabelsPerPage).clamp(0, expanded.length),
        );
        pageCount++;
        doc.addPage(
          pw.Page(
            pageFormat: pageFormat,
            margin: const pw.EdgeInsets.all(sheetMarginMm * PdfPageFormat.mm),
            build: (_) {
              final rows = <pw.Widget>[];
              for (var r = 0; r < a4Rows; r++) {
                final rowCells = <pw.Widget>[];
                for (var c = 0; c < a4Columns; c++) {
                  final idx = r * a4Columns + c;
                  if (idx < chunk.length) {
                    rowCells.add(
                      pw.Container(
                        width: cellWidth,
                        height: cellHeight,
                        padding: const pw.EdgeInsets.all(2.5 * PdfPageFormat.mm),
                        decoration: pw.BoxDecoration(
                          border: pw.Border.all(
                            color: PdfColors.grey300,
                            width: 0.4,
                          ),
                        ),
                        child: _buildLabelContent(
                          chunk[idx],
                          settings: settings,
                          businessName: trimmedBusiness,
                          availableHeight: cellHeight - 5.0 * PdfPageFormat.mm,
                          availableWidth: cellWidth - 5.0 * PdfPageFormat.mm,
                        ),
                      ),
                    );
                  } else {
                    rowCells.add(
                      pw.SizedBox(width: cellWidth, height: cellHeight),
                    );
                  }
                  if (c < a4Columns - 1) {
                    rowCells.add(pw.SizedBox(width: colGapMm * PdfPageFormat.mm));
                  }
                }
                rows.add(
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: rowCells,
                  ),
                );
                if (r < a4Rows - 1) {
                  rows.add(pw.SizedBox(height: rowGapMm * PdfPageFormat.mm));
                }
              }
              return pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: rows,
              );
            },
          ),
        );
      }
    } else {
      final innerWidth = pageFormat.availableWidth;
      final innerHeight = pageFormat.availableHeight;
      for (final item in expanded) {
        pageCount++;
        doc.addPage(
          pw.Page(
            pageFormat: pageFormat,
            build: (_) => pw.Center(
              child: _buildLabelContent(
                item,
                settings: settings,
                businessName: trimmedBusiness,
                availableHeight: innerHeight,
                availableWidth: innerWidth,
              ),
            ),
          ),
        );
      }
    }

    final bytes = await doc.save();
    return BarcodePdfDocumentResult(
      bytes: bytes,
      pageCount: pageCount,
      totalLabelsCount: expanded.length,
      pageFormat: pageFormat,
    );
  }

  static pw.Widget _buildLabelContent(
    BarcodeLabelItem item, {
    required BarcodeSettings settings,
    required String businessName,
    required double availableWidth,
    required double availableHeight,
  }) {
    final showBiz = settings.showBusinessName && businessName.isNotEmpty;
    final headerLines =
        (showBiz ? 1 : 0) + (settings.showName ? 1 : 0) + (settings.showPrice ? 1 : 0) + (settings.showCodeText ? 1 : 0);
    final reservedForText = headerLines * 9.5 + 4.0;
    final barcodeHeight =
        (availableHeight - reservedForText).clamp(18.0, availableHeight * 0.68);
    final isQr = item.barcodeType == BarcodeType.qr;
    final barcodeWidth = isQr
        ? barcodeHeight
        : (availableWidth * 0.92).clamp(24.0, availableWidth);

    return pw.Column(
      mainAxisSize: pw.MainAxisSize.min,
      mainAxisAlignment: pw.MainAxisAlignment.center,
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        if (showBiz)
          pw.Text(
            businessName,
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            style: pw.TextStyle(
              fontSize: 6.5,
              fontWeight: pw.FontWeight.bold,
              color: PdfColors.grey700,
            ),
          ),
        if (settings.showName)
          pw.Text(
            item.productName,
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            textAlign: pw.TextAlign.center,
            style: pw.TextStyle(
              fontSize: 7.5,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        if (settings.showPrice)
          pw.Text(
            formatPriceInr(item.price),
            maxLines: 1,
            style: pw.TextStyle(
              fontSize: 8.0,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        pw.SizedBox(height: 1.5),
        pw.BarcodeWidget(
          barcode: toPdfBarcode(item.barcodeType),
          data: item.barcodeValue.trim(),
          width: barcodeWidth,
          height: barcodeHeight,
          drawText: false,
        ),
        if (settings.showCodeText) ...[
          pw.SizedBox(height: 1.5),
          pw.Text(
            item.barcodeValue.trim(),
            maxLines: 1,
            overflow: pw.TextOverflow.clip,
            style: const pw.TextStyle(fontSize: 6.5),
          ),
        ],
      ],
    );
  }

  /// Writes built PDF bytes to a temporary file and returns it.
  static Future<File> savePdfToTempFile({
    required List<BarcodeLabelItem> items,
    required BarcodeSettings settings,
    String businessName = '',
    Directory? directoryOverride,
    pw.ThemeData? themeOverride,
  }) async {
    final result = await buildPdf(
      items: items,
      settings: settings,
      businessName: businessName,
      themeOverride: themeOverride,
    );
    final dir = directoryOverride ?? await getTemporaryDirectory();
    final ts = DateTime.now().millisecondsSinceEpoch;
    final file = File('${dir.path}${Platform.pathSeparator}billx_labels_$ts.pdf');
    await file.writeAsBytes(result.bytes, flush: true);
    return file;
  }

  /// Generates and opens the native share sheet for the barcode label PDF.
  static Future<File> sharePdf({
    required List<BarcodeLabelItem> items,
    required BarcodeSettings settings,
    String businessName = '',
    Directory? directoryOverride,
    pw.ThemeData? themeOverride,
  }) async {
    final file = await savePdfToTempFile(
      items: items,
      settings: settings,
      businessName: businessName,
      directoryOverride: directoryOverride,
      themeOverride: themeOverride,
    );
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile(
            file.path,
            mimeType: 'application/pdf',
            name: file.uri.pathSegments.last,
          ),
        ],
        subject: 'BillX Product Barcode Labels',
      ),
    );
    return file;
  }
}
