import 'dart:io';
import 'dart:typed_data';

import 'package:billx/core/constants/app_text_styles.dart';
import 'package:billx/core/services/pdf_font_loader.dart';
import 'package:billx/core/theme/app_theme.dart';
import 'package:billx/features/invoice_preview/data/services/invoice_pdf_service.dart';
import 'package:billx/features/invoice_preview/domain/entities/business_entity.dart';
import 'package:billx/features/invoice_preview/domain/entities/client_address.dart';
import 'package:billx/features/invoice_preview/domain/entities/invoice_detail.dart';
import 'package:billx/features/invoice_preview/domain/entities/invoice_line_item.dart';
import 'package:billx/features/invoice_preview/domain/entities/invoice_render_model.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';

class _CrossPlatformGoldenComparator extends LocalFileComparator {
  _CrossPlatformGoldenComparator(super.testFile);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    // Cross-OS Skia/FreeType anti-aliasing on Linux CI can shift edge pixels
    // slightly compared to Windows-generated goldens; keep Windows exact (0%).
    final maxDiff = Platform.isWindows ? 0.0 : 0.02;
    if (result.passed || result.diffPercent <= maxDiff) {
      result.dispose();
      return true;
    }
    final error = await generateFailureOutput(result, golden, basedir);
    result.dispose();
    throw FlutterError(error);
  }
}

void main() {
  setUpAll(() {
    final previous = goldenFileComparator;
    if (previous is LocalFileComparator) {
      goldenFileComparator = _CrossPlatformGoldenComparator(
        previous.basedir.resolve('invoice_render_golden_test.dart'),
      );
    }
  });
  InvoiceDetail buildSampleInvoice({
    required String currency,
    required String issuerName,
    required String clientName,
    required String taxLabel,
    required String taxId,
    double cgst = 0,
    double sgst = 0,
    double igst = 0,
    double gstPct = 18.0,
    double gstAmount = 180.0,
  }) {
    return InvoiceDetail(
      invoiceNumber: 'INV-$currency-001',
      issuer: BusinessEntity(name: issuerName, initials: 'BX', gstin: taxId),
      client: ClientAddress(
        clientName: clientName,
        address: 'Downtown District',
        invoiceDate: DateTime(2026, 3, 15),
      ),
      items: const [
        InvoiceLineItem(
          name: 'POS Terminal',
          quantity: 1,
          rate: 1000.0,
          amount: 1000.0,
          hsnSac: '847130',
          gstRate: 18.0,
        ),
      ],
      subtotal: 1000.0,
      discount: 0.0,
      gstPercentage: gstPct,
      gstAmount: gstAmount,
      total: 1000.0 + gstAmount,
      isPaid: true,
      paymentMethod: 'UPI',
      paymentDate: DateTime(2026, 3, 15),
      note: 'Thank you for your business.',
      currency: currency,
      taxLabel: taxLabel,
      cgstAmount: cgst,
      sgstAmount: sgst,
      igstAmount: igst,
    );
  }

  group('Phase 6.2 Fonts, Offline GoogleFonts & Unified InvoiceRenderModel', () {
    testWidgets(
      'GoogleFonts loads bundled Inter offline with allowRuntimeFetching=false',
      (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        expect(GoogleFonts.config.allowRuntimeFetching, isFalse);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Column(
                children: [
                  Text('BillX Header', style: AppTextStyles.storeTitle),
                  Text('₹1,180.00', style: AppTextStyles.salesHeroAmount),
                  Text('Subtitle', style: AppTextStyles.cardSubtitle),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('BillX Header'), findsOneWidget);
        expect(find.text('₹1,180.00'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    test(
      'PdfFontLoader includes NotoSans and NotoSansArabic fallbacks',
      () async {
        PdfFontLoader.resetCache();
        final theme = await PdfFontLoader.loadTheme();
        expect(theme.defaultTextStyle.font, isNotNull);
        expect(
          theme.defaultTextStyle.fontFallback.length,
          greaterThanOrEqualTo(3),
        );
      },
    );

    test('InvoiceRenderModel normalizes INR, AED and SAR currency symbols and tax rows', () {
      final inrModel = InvoiceRenderModel.fromInvoiceDetail(
        buildSampleInvoice(
          currency: 'INR',
          issuerName: 'Bazaar India',
          clientName: 'Walk-in',
          taxLabel: 'GST',
          taxId: '27ABCDE1234F1Z5',
          cgst: 90.0,
          sgst: 90.0,
        ),
        layout: 'Classic',
      );
      expect(inrModel.currencySymbol, '₹');
      expect(inrModel.totalFormatted, '₹1180.00');
      expect(inrModel.taxRows.map((r) => r.label).toList(), ['CGST', 'SGST']);
      expect(inrModel.lines.single.displayName, contains('HSN/SAC: 847130'));

      final aedModel = InvoiceRenderModel.fromInvoiceDetail(
        buildSampleInvoice(
          currency: 'AED',
          issuerName: 'Dubai Mart',
          clientName: 'Gulf Retail',
          taxLabel: 'VAT',
          taxId: '100234567890003',
          gstPct: 5.0,
          gstAmount: 50.0,
        ),
        layout: 'Classic',
      );
      expect(aedModel.currencySymbol, 'AED ');
      expect(aedModel.issuerTaxIdLabel, 'TRN');
      expect(aedModel.totalFormatted, 'AED 1050.00');

      final sarModel = InvoiceRenderModel.fromInvoiceDetail(
        buildSampleInvoice(
          currency: 'SAR',
          issuerName: 'متجر الرياض',
          clientName: 'شركة الخليج',
          taxLabel: 'VAT',
          taxId: '300123456700003',
          gstPct: 15.0,
          gstAmount: 150.0,
        ),
        layout: 'Classic',
      );
      expect(sarModel.currencySymbol, 'SAR ');
      expect(sarModel.issuerTaxIdLabel, 'VAT ID');
      expect(sarModel.totalFormatted, 'SAR 1150.00');
    });

    test('generateInvoicePdf renders INR (₹), AED and SAR (Arabic) without missing fonts', () async {
      for (final inv in [
        buildSampleInvoice(
          currency: 'INR',
          issuerName: 'Bazaar India',
          clientName: 'Asha Traders',
          taxLabel: 'GST',
          taxId: '27ABCDE1234F1Z5',
          cgst: 90.0,
          sgst: 90.0,
        ),
        buildSampleInvoice(
          currency: 'AED',
          issuerName: 'Dubai Electronics',
          clientName: 'Al Noor',
          taxLabel: 'VAT',
          taxId: '100234567890003',
          gstPct: 5.0,
          gstAmount: 50.0,
        ),
        buildSampleInvoice(
          currency: 'SAR',
          issuerName: 'متجر الرياض',
          clientName: 'شركة الخليج',
          taxLabel: 'VAT',
          taxId: '300123456700003',
          gstPct: 15.0,
          gstAmount: 150.0,
        ),
      ]) {
        final pdfBytes = await InvoicePdfService.generateInvoicePdf(
          invoice: inv,
          layout: 'Classic',
        );
        expect(
          pdfBytes.sublist(0, 4),
          equals([0x25, 0x50, 0x44, 0x46]),
        ); // %PDF
        expect(pdfBytes.length, greaterThan(5000));
      }
    });

    test('PNG Canvas golden matches for INR (₹), AED and SAR', () async {
      final scenarios = <String, InvoiceDetail>{
        'goldens/invoice_inr.png': buildSampleInvoice(
          currency: 'INR',
          issuerName: 'Bazaar India',
          clientName: 'Asha Traders',
          taxLabel: 'GST',
          taxId: '27ABCDE1234F1Z5',
          cgst: 90.0,
          sgst: 90.0,
        ),
        'goldens/invoice_aed.png': buildSampleInvoice(
          currency: 'AED',
          issuerName: 'Dubai Electronics',
          clientName: 'Al Noor Trading',
          taxLabel: 'VAT',
          taxId: '100234567890003',
          gstPct: 5.0,
          gstAmount: 50.0,
        ),
        'goldens/invoice_sar.png': buildSampleInvoice(
          currency: 'SAR',
          issuerName: 'متجر الرياض',
          clientName: 'شركة الخليج',
          taxLabel: 'VAT',
          taxId: '300123456700003',
          gstPct: 15.0,
          gstAmount: 150.0,
        ),
      };

      for (final entry in scenarios.entries) {
        final bytes = await InvoicePdfService.generateInvoiceImageBytes(
          invoice: entry.value,
          layout: 'Classic',
        );
        expect(bytes.length, greaterThan(1000));
        await expectLater(bytes, matchesGoldenFile(entry.key));
      }
    });
  });
}
