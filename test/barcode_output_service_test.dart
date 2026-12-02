import 'dart:convert';

import 'package:billx/core/services/pdf_font_loader.dart';
import 'package:billx/core/services/thermal_printer_service.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/products/data/services/barcode_label_pdf_service.dart';
import 'package:billx/features/products/domain/entities/barcode_label_item.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/pdf.dart';

bool _containsSublist(List<int> haystack, List<int> needle) {
  if (needle.isEmpty || needle.length > haystack.length) return false;
  for (var i = 0; i <= haystack.length - needle.length; i++) {
    var matched = true;
    for (var j = 0; j < needle.length; j++) {
      if (haystack[i + j] != needle[j]) {
        matched = false;
        break;
      }
    }
    if (matched) return true;
  }
  return false;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('PdfFontLoader & BarcodeLabelPdfService', () {
    test('loads bundled NotoSans Unicode fonts for rupee symbol rendering',
        () async {
      PdfFontLoader.resetCache();
      final theme = await PdfFontLoader.loadTheme();
      expect(theme.defaultTextStyle.font, isNotNull);
      expect(theme.defaultTextStyle.fontBold, isNotNull);
    });

    test('renders sticker PDFs matching exact label sizes & copy page counts',
        () async {
      const settings = BarcodeSettings(
        enabled: true,
        labelSize: BarcodeLabelSize.size50x30,
        showBusinessName: true,
        showName: true,
        showPrice: true,
        showCodeText: true,
      );

      final items = [
        const BarcodeLabelItem(
          productId: 'p1',
          productName: 'A4 Copier Paper',
          price: 400.0,
          barcodeValue: 'BX000001',
          barcodeType: BarcodeType.code128,
          copies: 2,
        ),
        const BarcodeLabelItem(
          productId: 'p2',
          productName: 'Packaged Biscuit',
          price: 35.5,
          barcodeValue: '4006381333931',
          barcodeType: BarcodeType.ean13,
          copies: 1,
        ),
      ];

      final res = await BarcodeLabelPdfService.buildPdf(
        items: items,
        settings: settings,
        businessName: 'Sunrise Mart',
      );

      expect(res.pageCount, 3);
      expect(res.totalLabelsCount, 3);
      expect(res.pageFormat.width / PdfPageFormat.mm, closeTo(50.0, 0.05));
      expect(res.pageFormat.height / PdfPageFormat.mm, closeTo(30.0, 0.05));
      expect(ascii.decode(res.bytes.take(5).toList()), '%PDF-');
      expect(res.bytes.length, greaterThan(1000));
    });

    test('renders custom label dimensions and QR/UPC-A/EAN-8 symbologies',
        () async {
      const settings = BarcodeSettings(
        enabled: true,
        labelSize: BarcodeLabelSize.custom,
        customWidthMm: 60.0,
        customHeightMm: 40.0,
      );

      final items = [
        const BarcodeLabelItem(
          productId: 'p_qr',
          productName: 'Smart Lamp',
          price: 999.0,
          barcodeValue: 'BX000009',
          barcodeType: BarcodeType.qr,
          copies: 1,
        ),
        const BarcodeLabelItem(
          productId: 'p_upc',
          productName: 'Soda Can',
          price: 40.0,
          barcodeValue: '036000291452',
          barcodeType: BarcodeType.upca,
          copies: 1,
        ),
        const BarcodeLabelItem(
          productId: 'p_ean8',
          productName: 'Gum Pack',
          price: 10.0,
          barcodeValue: '96385074',
          barcodeType: BarcodeType.ean8,
          copies: 1,
        ),
      ];

      final res = await BarcodeLabelPdfService.buildPdf(
        items: items,
        settings: settings,
      );

      expect(res.pageCount, 3);
      expect(res.pageFormat.width / PdfPageFormat.mm, closeTo(60.0, 0.05));
      expect(res.pageFormat.height / PdfPageFormat.mm, closeTo(40.0, 0.05));
      expect(ascii.decode(res.bytes.take(5).toList()), '%PDF-');
    });

    test('paginates A4 3x8 grid sheets cleanly at 24 labels per page',
        () async {
      const settings = BarcodeSettings(
        enabled: true,
        labelSize: BarcodeLabelSize.a4Sheet3x8,
      );

      final oneSheet = await BarcodeLabelPdfService.buildPdf(
        items: const [
          BarcodeLabelItem(
            productId: 'p1',
            productName: 'Notebook',
            price: 85,
            barcodeValue: 'BX000001',
            barcodeType: BarcodeType.code128,
            copies: 24,
          ),
        ],
        settings: settings,
      );
      expect(oneSheet.pageFormat, PdfPageFormat.a4);
      expect(oneSheet.pageCount, 1);

      final twoSheets = await BarcodeLabelPdfService.buildPdf(
        items: const [
          BarcodeLabelItem(
            productId: 'p1',
            productName: 'Notebook',
            price: 85,
            barcodeValue: 'BX000001',
            barcodeType: BarcodeType.code128,
            copies: 25,
          ),
        ],
        settings: settings,
      );
      expect(twoSheets.pageCount, 2);
      expect(twoSheets.totalLabelsCount, 25);
    });
  });

  group('ThermalPrinterService barcode label ESC/POS output', () {
    final printer = ThermalPrinterService.instance;

    test('emits native GS k commands with {B prefix for Code 128 and EAN-13',
        () async {
      const settings = BarcodeSettings(
        enabled: true,
        showBusinessName: true,
        showName: true,
        showPrice: true,
        showCodeText: true,
      );

      final bytes = await printer.generateBarcodeLabelBytes(
        items: const [
          BarcodeLabelItem(
            productId: 'p1',
            productName: 'Pen ₹10 🖊️',
            price: 10.0,
            barcodeValue: 'BX000001',
            barcodeType: BarcodeType.code128,
            copies: 1,
          ),
          BarcodeLabelItem(
            productId: 'p2',
            productName: 'Tea Box',
            price: 120.5,
            barcodeValue: '4006381333931',
            barcodeType: BarcodeType.ean13,
            copies: 1,
          ),
        ],
        settings: settings,
        paperSize: PaperSize.mm58,
        businessName: 'Sunrise Mart',
      );

      // GS k (0x1D 0x6B) + m=73 (0x49) for CODE128, and '{B' (0x7B 0x42)
      expect(_containsSublist(bytes, [0x1D, 0x6B, 0x49]), isTrue);
      expect(_containsSublist(bytes, ascii.encode('{BBX000001')), isTrue);
      // GS k (0x1D 0x6B) + m=2 (0x02) for EAN-13
      expect(_containsSublist(bytes, [0x1D, 0x6B, 0x02]), isTrue);
      // Transliterated thermal price 'Rs. 10' (avoiding Latin1 throw on ₹)
      expect(_containsSublist(bytes, ascii.encode('Rs. 10')), isTrue);
    });

    test('emits GS v 0 bitmap raster fallback when useBitmapFallback is true',
        () async {
      const settings = BarcodeSettings(
        enabled: true,
        showName: true,
        showPrice: true,
        showCodeText: true,
      );

      final bytes = await printer.generateBarcodeLabelBytes(
        items: const [
          BarcodeLabelItem(
            productId: 'p1',
            productName: 'Paper Pack',
            price: 400.0,
            barcodeValue: 'BX000001',
            barcodeType: BarcodeType.code128,
            copies: 1,
          ),
          BarcodeLabelItem(
            productId: 'p2',
            productName: 'Smart Lamp',
            price: 999.0,
            barcodeValue: 'BX000009',
            barcodeType: BarcodeType.qr,
            copies: 1,
          ),
        ],
        settings: settings,
        paperSize: PaperSize.mm80,
        useBitmapFallback: true,
      );

      // GS v 0 (0x1D 0x76 0x30) raster image command
      expect(_containsSublist(bytes, [0x1D, 0x76, 0x30]), isTrue);
      expect(_containsSublist(bytes, ascii.encode('BX000001')), isTrue);
      expect(_containsSublist(bytes, ascii.encode('BX000009')), isTrue);
    });
  });
}
