import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart'
    show
        Canvas,
        Color,
        FontWeight,
        GlobalKey,
        Offset,
        Paint,
        PaintingStyle,
        RRect,
        Radius,
        Rect,
        TextAlign,
        TextPainter,
        TextSpan,
        TextStyle;
import 'package:flutter/rendering.dart' show RenderRepaintBoundary;
import 'package:flutter_email_sender/flutter_email_sender.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:whatsapp_share_plus/whatsapp_share_plus.dart';

import '../../../../core/services/network_connectivity.dart';
import '../../../../core/services/pdf_font_loader.dart';
import '../../../../core/utils/money.dart';
import '../../../quick_bill/domain/entities/quick_bill_draft.dart';
import '../../domain/entities/business_entity.dart';
import '../../domain/entities/client_address.dart';
import '../../domain/entities/invoice_detail.dart';
import '../../domain/entities/invoice_line_item.dart';
import '../../domain/entities/invoice_render_model.dart';

/// Production-ready PDF generation, PNG rasterization, and sharing service for BillX.
/// Both the PDF renderer and PNG Canvas renderer consume a single [InvoiceRenderModel]
/// with bundled offline Unicode fonts (`NotoSans` + `NotoSansArabic` fallback).
class InvoicePdfService {
  static const List<String> _canvasFallbackFonts = [
    'NotoSansArabic',
    'Inter',
  ];

  static bool get _isMobileNative =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  @visibleForTesting
  static bool get isMobileShareSupported => _isMobileNative;

  /// Converts a [QuickBillDraft] to an [InvoiceDetail] domain entity.
  static InvoiceDetail draftToInvoiceDetail(
    QuickBillDraft draft, {
    String storeName = 'Your Store',
    String storeGstin = '',
  }) {
    final breakdown = draft.computeTaxBreakdown();
    final taxLabel = breakdown.currency == 'INR'
        ? 'GST'
        : (breakdown.currency == 'AED' ||
                breakdown.currency == 'SAR' ||
                breakdown.currency == 'GBP')
            ? 'VAT'
            : (breakdown.currency == 'USD' ? 'Sales Tax' : 'Tax');

    return InvoiceDetail(
      invoiceNumber: draft.invoiceNumber,
      issuer: BusinessEntity(
        name: storeName,
        initials: storeName.isNotEmpty ? storeName[0] : 'B',
        gstin: storeGstin,
      ),
      client: ClientAddress(
        clientName: draft.customer.name.isNotEmpty
            ? draft.customer.name
            : 'Walk-in Customer',
        address: draft.customer.description.isNotEmpty
            ? draft.customer.description
            : 'Counter POS Sale',
        invoiceDate: draft.date,
      ),
      items: List<InvoiceLineItem>.generate(draft.products.length, (i) {
        final p = draft.products[i];
        final line = breakdown.lines[i];
        return InvoiceLineItem(
          name: p.name,
          quantity: p.quantity,
          quantityMilli: p.quantityMilli,
          unit: p.unit,
          rate: p.unitPrice,
          amount: Money.fromMinor(line.lineTotalMinor, currency: breakdown.currency)
              .majorUnits,
          hsnSac: line.hsnSac,
          gstRate: line.taxRatePercent,
          taxAmount:
              Money.fromMinor(line.taxMinor, currency: breakdown.currency)
                  .majorUnits,
        );
      }),
      subtotal: Money.fromMinor(
        breakdown.subtotalMinor,
        currency: breakdown.currency,
      ).majorUnits,
      discount: draft.discount,
      gstPercentage: draft.gstPercentage,
      gstAmount: Money.fromMinor(
        breakdown.taxTotalMinor,
        currency: breakdown.currency,
      ).majorUnits,
      total: Money.fromMinor(
        breakdown.grandTotalMinor,
        currency: breakdown.currency,
      ).majorUnits,
      isPaid: true,
      paymentMethod: draft.paymentMethod.name.toUpperCase(),
      paymentDate: draft.date,
      note: 'Thank you for your business.',
      currency: breakdown.currency,
      taxPricingMode: breakdown.pricingMode.name,
      sellerState: breakdown.sellerState,
      placeOfSupply: breakdown.placeOfSupplyState,
      cgstAmount: Money.fromMinor(
        breakdown.cgstMinor,
        currency: breakdown.currency,
      ).majorUnits,
      sgstAmount: Money.fromMinor(
        breakdown.sgstMinor,
        currency: breakdown.currency,
      ).majorUnits,
      igstAmount: Money.fromMinor(
        breakdown.igstMinor,
        currency: breakdown.currency,
      ).majorUnits,
      taxLabel: taxLabel,
    );
  }

  /// Generates a PDF byte buffer for the given invoice in the specified layout format
  /// using bundled `NotoSans` + `NotoSansArabic` fallback fonts and [InvoiceRenderModel].
  static Future<Uint8List> generateInvoicePdf({
    required InvoiceDetail invoice,
    String layout = 'Classic',
  }) async {
    final pdf = pw.Document();
    final theme = await PdfFontLoader.loadTheme();
    final model = InvoiceRenderModel.fromInvoiceDetail(
      invoice,
      layout: layout,
    );

    final normalizedLayout = layout.toLowerCase();
    if (normalizedLayout.contains('compact')) {
      pdf.addPage(_buildCompactPdfPage(model, theme));
    } else if (normalizedLayout.contains('modern')) {
      pdf.addPage(_buildModernBrandedPdfPage(model, theme));
    } else {
      pdf.addPage(_buildClassicPdfPage(model, theme));
    }

    return pdf.save();
  }

  // ─── 1. Classic Layout PDF Page ─────────────────────────────────────────────
  static pw.Page _buildClassicPdfPage(
    InvoiceRenderModel model,
    pw.ThemeData theme,
  ) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      theme: theme,
      margin: const pw.EdgeInsets.all(32),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      model.issuerName,
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    if (model.issuerTaxId.isNotEmpty)
                      pw.Text(
                        '${model.issuerTaxIdLabel}: ${model.issuerTaxId}',
                        style: const pw.TextStyle(
                          fontSize: 10,
                          color: PdfColors.grey700,
                        ),
                      ),
                    pw.Text(
                      'Original for Recipient',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey600,
                      ),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      model.documentTitle,
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Invoice No: ${model.invoiceNumber}',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Date: ${model.dateLongFormatted}',
                      style: const pw.TextStyle(
                        fontSize: 10,
                        color: PdfColors.grey700,
                      ),
                    ),
                    pw.Text(
                      'Format: ${model.layout}',
                      style: const pw.TextStyle(
                        fontSize: 9,
                        color: PdfColors.grey500,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Divider(color: PdfColors.blue900, thickness: 1.5),
            pw.SizedBox(height: 12),

            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: const pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: pw.BorderRadius.all(pw.Radius.circular(6)),
              ),
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'BILL TO:',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey600,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        model.clientName,
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (model.clientAddress.isNotEmpty) ...[
                        pw.SizedBox(height: 2),
                        pw.Text(
                          model.clientAddress,
                          style: const pw.TextStyle(
                            fontSize: 10,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'PAYMENT STATUS',
                        style: pw.TextStyle(
                          fontSize: 9,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey600,
                        ),
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        model.statusText,
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          color: model.isPaid
                              ? PdfColors.green700
                              : PdfColors.orange700,
                        ),
                      ),
                      if (model.placeOfSupply != null &&
                          model.placeOfSupply!.isNotEmpty) ...[
                        pw.SizedBox(height: 2),
                        pw.Text(
                          'Place of Supply: ${model.placeOfSupply}',
                          style: const pw.TextStyle(
                            fontSize: 8.5,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            _buildClassicItemsTable(model),
            pw.SizedBox(height: 16),

            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Expanded(
                  flex: 6,
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        'Notes & Terms:',
                        style: pw.TextStyle(
                          fontSize: 10,
                          fontWeight: pw.FontWeight.bold,
                          color: PdfColors.grey700,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        model.note,
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.grey600,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        model.pricingModeNote,
                        style: const pw.TextStyle(
                          fontSize: 8,
                          color: PdfColors.grey500,
                        ),
                      ),
                      pw.SizedBox(height: 16),
                      pw.Text(
                        'Authorized Signatory',
                        style: const pw.TextStyle(
                          fontSize: 9,
                          color: PdfColors.grey500,
                        ),
                      ),
                      pw.SizedBox(height: 20),
                      pw.Container(
                        width: 120,
                        height: 1,
                        color: PdfColors.grey400,
                      ),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        model.issuerName,
                        style: pw.TextStyle(
                          fontSize: 8,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 20),
                pw.Expanded(
                  flex: 4,
                  child: _buildClassicTotalsCard(model),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  static pw.Widget _buildClassicItemsTable(InvoiceRenderModel model) {
    final headers = ['#', 'Item Description', 'Qty', 'Rate', 'Amount'];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: model.lines
          .map(
            (item) => [
              '${item.index}',
              item.displayName,
              item.quantityFormatted,
              item.rateFormatted,
              item.amountFormatted,
            ],
          )
          .toList(),
      headerStyle: pw.TextStyle(
        fontWeight: pw.FontWeight.bold,
        color: PdfColors.white,
        fontSize: 10,
      ),
      headerDecoration: const pw.BoxDecoration(color: PdfColors.blue900),
      cellStyle: const pw.TextStyle(fontSize: 9.5),
      cellAlignment: pw.Alignment.centerLeft,
      cellAlignments: {
        0: pw.Alignment.center,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.center,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
      headerAlignments: {
        0: pw.Alignment.center,
        1: pw.Alignment.centerLeft,
        2: pw.Alignment.center,
        3: pw.Alignment.centerRight,
        4: pw.Alignment.centerRight,
      },
      cellHeight: 24,
      rowDecoration: const pw.BoxDecoration(
        border: pw.Border(
          bottom: pw.BorderSide(color: PdfColors.grey300, width: 0.5),
        ),
      ),
    );
  }

  static pw.Widget _buildClassicTotalsCard(InvoiceRenderModel model) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        children: [
          _buildSummaryLine('Subtotal', model.subtotalFormatted),
          if (model.hasDiscount)
            _buildSummaryLine(
              'Discount',
              model.discountFormatted,
              isNegative: true,
            ),
          for (final row in model.taxRows)
            _buildSummaryLine(
              row.label,
              row.amountFormatted,
              isNegative: row.isNegative,
            ),
          pw.Divider(color: PdfColors.grey400, thickness: 0.5),
          pw.Row(
            mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
            children: [
              pw.Text(
                'Grand Total:',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
              pw.Text(
                model.totalFormatted,
                style: pw.TextStyle(
                  fontSize: 13,
                  fontWeight: pw.FontWeight.bold,
                  color: PdfColors.blue900,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ─── 2. Compact Layout PDF Page ─────────────────────────────────────────────
  static pw.Page _buildCompactPdfPage(
    InvoiceRenderModel model,
    pw.ThemeData theme,
  ) {
    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      theme: theme,
      margin: const pw.EdgeInsets.all(18),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              color: PdfColors.grey200,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        model.issuerName,
                        style: pw.TextStyle(
                          fontSize: 14,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        '${model.issuerTaxIdLabel}: ${model.issuerTaxId} | Compact Receipt',
                        style: const pw.TextStyle(
                          fontSize: 8,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        model.invoiceNumber,
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.Text(
                        'Date: ${model.dateShortFormatted}',
                        style: const pw.TextStyle(
                          fontSize: 8,
                          color: PdfColors.grey700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 6),

            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Customer: ${model.clientName}',
                  style: pw.TextStyle(
                    fontSize: 9,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Text(
                  'Status: ${model.statusText}',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color:
                        model.isPaid ? PdfColors.green800 : PdfColors.orange800,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 8),

            pw.TableHelper.fromTextArray(
              headers: ['Item', 'Qty', 'Rate', 'Total'],
              data: model.lines
                  .map(
                    (item) => [
                      item.displayName,
                      item.quantityFormatted,
                      item.rateFormatted,
                      item.amountFormatted,
                    ],
                  )
                  .toList(),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8.5,
                color: PdfColors.black,
              ),
              headerDecoration:
                  const pw.BoxDecoration(color: PdfColors.grey300),
              cellStyle: const pw.TextStyle(fontSize: 8),
              cellHeight: 18,
              cellAlignments: {
                0: pw.Alignment.centerLeft,
                1: pw.Alignment.center,
                2: pw.Alignment.centerRight,
                3: pw.Alignment.centerRight,
              },
            ),
            pw.SizedBox(height: 8),

            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 210,
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
                ),
                child: pw.Column(
                  children: [
                    _buildSummaryLine(
                      'Subtotal',
                      model.subtotalFormatted,
                      fontSize: 8,
                    ),
                    if (model.hasDiscount)
                      _buildSummaryLine(
                        'Discount',
                        model.discountFormatted,
                        fontSize: 8,
                        isNegative: true,
                      ),
                    for (final row in model.taxRows)
                      _buildSummaryLine(
                        row.label,
                        row.amountFormatted,
                        fontSize: 8,
                      ),
                    pw.Divider(thickness: 0.5),
                    _buildSummaryLine(
                      'NET PAYABLE',
                      model.totalFormatted,
                      isBold: true,
                      fontSize: 10,
                    ),
                  ],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  // ─── 3. Modern Branded Layout PDF Page ──────────────────────────────────────
  static pw.Page _buildModernBrandedPdfPage(
    InvoiceRenderModel model,
    pw.ThemeData theme,
  ) {
    const brandBlue = PdfColor.fromInt(0xFF0F3E99);

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      theme: theme,
      margin: const pw.EdgeInsets.all(0),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Container(
              width: double.infinity,
              padding: const pw.EdgeInsets.fromLTRB(36, 32, 36, 24),
              color: brandBlue,
              child: pw.Row(
                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Text(
                        model.issuerName,
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      if (model.issuerTaxId.isNotEmpty)
                        pw.Text(
                          '${model.issuerTaxIdLabel}: ${model.issuerTaxId}',
                          style: const pw.TextStyle(
                            color: PdfColors.grey300,
                            fontSize: 10,
                          ),
                        ),
                      pw.SizedBox(height: 4),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: const pw.BoxDecoration(
                          color: PdfColors.white,
                          borderRadius:
                              pw.BorderRadius.all(pw.Radius.circular(4)),
                        ),
                        child: pw.Text(
                          'MODERN BRANDED TEMPLATE',
                          style: pw.TextStyle(
                            color: brandBlue,
                            fontSize: 7.5,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        'INVOICE',
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 22,
                          fontWeight: pw.FontWeight.bold,
                          letterSpacing: 2,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        model.invoiceNumber,
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (model.orderNumber != null &&
                          model.orderNumber!.trim().isNotEmpty)
                        pw.Text(
                          'Order: ${model.orderNumber!}',
                          style: const pw.TextStyle(
                            color: PdfColors.grey200,
                            fontSize: 10,
                          ),
                        ),
                      pw.Text(
                        model.dateLongFormatted,
                        style: const pw.TextStyle(
                          color: PdfColors.grey300,
                          fontSize: 10,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            pw.Padding(
              padding: const pw.EdgeInsets.fromLTRB(36, 20, 36, 32),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  pw.Row(
                    mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                    children: [
                      pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            'BILLED TO',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: brandBlue,
                            ),
                          ),
                          pw.SizedBox(height: 2),
                          pw.Text(
                            model.clientName,
                            style: pw.TextStyle(
                              fontSize: 13,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          if (model.clientBusinessName != null &&
                              model.clientBusinessName!.trim().isNotEmpty)
                            pw.Text(
                              model.clientBusinessName!,
                              style: pw.TextStyle(
                                fontSize: 10,
                                fontWeight: pw.FontWeight.bold,
                                color: PdfColors.grey900,
                              ),
                            ),
                          if (model.clientAddress.isNotEmpty)
                            pw.Text(
                              model.clientAddress,
                              style: const pw.TextStyle(
                                fontSize: 9.5,
                                color: PdfColors.grey700,
                              ),
                            ),
                          if (model.clientPhone != null &&
                              model.clientPhone!.trim().isNotEmpty)
                            pw.Text(
                              'Mobile: ${model.clientPhone!}',
                              style: const pw.TextStyle(
                                fontSize: 9.5,
                                color: PdfColors.grey700,
                              ),
                            ),
                        ],
                      ),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: pw.BoxDecoration(
                          color: model.isPaid
                              ? PdfColors.green50
                              : PdfColors.orange50,
                          borderRadius: const pw.BorderRadius.all(
                            pw.Radius.circular(6),
                          ),
                          border: pw.Border.all(
                            color: model.isPaid
                                ? PdfColors.green700
                                : PdfColors.orange700,
                          ),
                        ),
                        child: pw.Text(
                          model.isPaid
                              ? 'PAID VIA ${model.paymentMethod}'
                              : 'PENDING PAYMENT',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            color: model.isPaid
                                ? PdfColors.green800
                                : PdfColors.orange800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 16),

                  pw.TableHelper.fromTextArray(
                    headers: ['#', 'DESCRIPTION', 'QTY', 'UNIT PRICE', 'TOTAL'],
                    data: model.lines
                        .map(
                          (it) => [
                            '${it.index}',
                            it.displayName,
                            it.quantityFormatted,
                            it.rateFormatted,
                            it.amountFormatted,
                          ],
                        )
                        .toList(),
                    headerStyle: pw.TextStyle(
                      fontWeight: pw.FontWeight.bold,
                      color: PdfColors.white,
                      fontSize: 9,
                    ),
                    headerDecoration: const pw.BoxDecoration(color: brandBlue),
                    cellStyle: const pw.TextStyle(fontSize: 9),
                    cellHeight: 22,
                    cellAlignments: {
                      0: pw.Alignment.center,
                      1: pw.Alignment.centerLeft,
                      2: pw.Alignment.center,
                      3: pw.Alignment.centerRight,
                      4: pw.Alignment.centerRight,
                    },
                  ),
                  pw.SizedBox(height: 16),

                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Expanded(
                        flex: 5,
                        child: pw.Container(
                          padding: const pw.EdgeInsets.all(10),
                          decoration: const pw.BoxDecoration(
                            color: PdfColors.grey100,
                            borderRadius: pw.BorderRadius.all(
                              pw.Radius.circular(6),
                            ),
                          ),
                          child: pw.Column(
                            crossAxisAlignment: pw.CrossAxisAlignment.start,
                            children: [
                              pw.Text(
                                'Instant Digital Receipt',
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                  color: brandBlue,
                                ),
                              ),
                              pw.SizedBox(height: 3),
                              pw.Text(
                                'Verified by BillX Point-of-Sale.\nThank you for choosing ${model.issuerName}.',
                                style: const pw.TextStyle(
                                  fontSize: 8.5,
                                  color: PdfColors.grey700,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      pw.SizedBox(width: 20),
                      pw.Expanded(
                        flex: 5,
                        child: pw.Container(
                          padding: const pw.EdgeInsets.all(10),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.blue50,
                            borderRadius: const pw.BorderRadius.all(
                              pw.Radius.circular(8),
                            ),
                            border: pw.Border.all(color: brandBlue, width: 1),
                          ),
                          child: pw.Column(
                            children: [
                              _buildSummaryLine(
                                'Subtotal',
                                model.subtotalFormatted,
                              ),
                              if (model.hasDiscount)
                                _buildSummaryLine(
                                  'Discount',
                                  model.discountFormatted,
                                  isNegative: true,
                                ),
                              for (final row in model.taxRows)
                                _buildSummaryLine(
                                  row.label,
                                  row.amountFormatted,
                                ),
                              pw.Divider(color: brandBlue, thickness: 1),
                              pw.Row(
                                mainAxisAlignment:
                                    pw.MainAxisAlignment.spaceBetween,
                                children: [
                                  pw.Text(
                                    'AMOUNT PAID:',
                                    style: pw.TextStyle(
                                      fontSize: 11,
                                      fontWeight: pw.FontWeight.bold,
                                      color: brandBlue,
                                    ),
                                  ),
                                  pw.Text(
                                    model.totalFormatted,
                                    style: pw.TextStyle(
                                      fontSize: 14,
                                      fontWeight: pw.FontWeight.bold,
                                      color: brandBlue,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  static pw.Widget _buildSummaryLine(
    String label,
    String value, {
    bool isNegative = false,
    bool isBold = false,
    double fontSize = 9,
  }) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: isNegative ? PdfColors.red700 : PdfColors.grey700,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: fontSize,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
              color: isNegative ? PdfColors.red700 : PdfColors.black,
            ),
          ),
        ],
      ),
    );
  }

  /// Writes PDF bytes to a local file in the temporary directory.
  static Future<File?> savePdfToTempFile({
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(bytes);
      return file;
    } catch (e) {
      debugPrint('Error saving PDF to temp file: $e');
      return null;
    }
  }

  /// Cleans phone number to international format without spaces or symbols.
  static String normalizePhoneNumber(String phone) {
    return phone.replaceAll(RegExp(r'[^0-9]'), '');
  }

  /// Builds a friendly, structured WhatsApp message body from [InvoiceRenderModel].
  static String buildWhatsAppMessage({
    required InvoiceDetail invoice,
    required String layout,
  }) {
    final model = InvoiceRenderModel.fromInvoiceDetail(
      invoice,
      layout: layout,
    );
    final buffer = StringBuffer();
    buffer.writeln('🧾 *TAX INVOICE - ${model.issuerName.toUpperCase()}*');
    buffer.writeln('Invoice No: *${model.invoiceNumber}*');
    buffer.writeln('Format: *${model.layout}*');
    buffer.writeln('Customer: ${model.clientName}');
    buffer.writeln('Total Amount: *${model.totalFormatted}*');
    buffer.writeln('Status: *${model.statusText}*');
    buffer.writeln('');
    buffer.writeln('Items:');
    for (final it in model.lines) {
      buffer.writeln('• ${it.displayName} (x${it.quantityFormatted}) - ${it.amountFormatted}');
    }
    buffer.writeln('');
    buffer.writeln(
      'Thank you for your business! Please find your official PDF attached.',
    );
    return buffer.toString();
  }

  /// Shares the invoice as a PDF file directly to a WhatsApp number.
  static Future<bool> shareToWhatsApp({
    required InvoiceDetail invoice,
    required String layout,
    String phoneNumber = '+91 79025 66908',
  }) async {
    final model = InvoiceRenderModel.fromInvoiceDetail(
      invoice,
      layout: layout,
    );
    final pdfBytes = await generateInvoicePdf(invoice: invoice, layout: layout);
    final filename =
        '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.pdf';

    final file = await savePdfToTempFile(bytes: pdfBytes, filename: filename);
    if (file == null) return false;

    final caption =
        'Tax Invoice ${model.invoiceNumber} (${model.issuerName}) · ${model.totalFormatted}';
    final cleanPhone = normalizePhoneNumber(phoneNumber);

    if (_isMobileNative) {
      try {
        final result = await WhatsAppShare.share(
          phone: cleanPhone,
          files: [ShareFile.fromPath(file.path)],
          text: caption,
        );
        if (result.isSuccess) {
          return true;
        }
      } catch (e) {
        debugPrint('WhatsAppShare error: $e');
      }
    }

    try {
      final waUri = Uri.parse(
        'whatsapp://send?phone=$cleanPhone&text=${Uri.encodeComponent(caption)}',
      );
      if (await canLaunchUrl(waUri)) {
        return await launchUrl(waUri, mode: LaunchMode.externalApplication);
      }
      final webUri = Uri.parse(
        'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(caption)}',
      );
      if (!await NetworkConnectivity.hasInternet()) {
        return false;
      }
      return await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('WhatsApp direct launch fallback error: $e');
      return false;
    }
  }

  /// Sends the invoice as a PDF file via email.
  static Future<bool> sendInvoiceEmail({
    required InvoiceDetail invoice,
    required String layout,
    String emailAddress = '',
  }) async {
    final pdfBytes = await generateInvoicePdf(invoice: invoice, layout: layout);
    final filename =
        '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.pdf';
    final file = await savePdfToTempFile(bytes: pdfBytes, filename: filename);
    if (file == null) return false;

    final emailSubject =
        'Tax Invoice ${invoice.invoiceNumber} - ${invoice.issuer.name}';
    final emailBody = buildEmailBody(invoice: invoice, layout: layout);

    if (_isMobileNative) {
      try {
        final email = Email(
          body: emailBody,
          subject: emailSubject,
          recipients: emailAddress.isNotEmpty ? [emailAddress] : [],
          attachmentPaths: [file.path],
          isHTML: false,
        );
        await FlutterEmailSender.send(email);
        return true;
      } catch (e) {
        debugPrint('FlutterEmailSender error: $e. Falling back to mailto:');
      }
    }
    try {
      final mailtoUri = Uri(
        scheme: 'mailto',
        path: emailAddress,
        queryParameters: {
          'subject': emailSubject,
          'body': emailBody,
        },
      );
      return await launchUrl(mailtoUri, mode: LaunchMode.externalApplication);
    } catch (err) {
      debugPrint('Mailto fallback error: $err');
      return false;
    }
  }

  /// Builds a structured email body summarizing the invoice from [InvoiceRenderModel].
  static String buildEmailBody({
    required InvoiceDetail invoice,
    required String layout,
  }) {
    final model = InvoiceRenderModel.fromInvoiceDetail(
      invoice,
      layout: layout,
    );
    final buffer = StringBuffer();
    buffer.writeln('Dear ${model.clientName},');
    buffer.writeln('');
    buffer.writeln(
      'Thank you for your business. Please find attached your tax invoice in ${model.layout} format.',
    );
    buffer.writeln('');
    buffer.writeln('INVOICE DETAILS:');
    buffer.writeln('----------------------------------------');
    buffer.writeln('Invoice No:   ${model.invoiceNumber}');
    buffer.writeln('Date:         ${model.dateLongFormatted}');
    buffer.writeln(
      'Issuer:       ${model.issuerName} (${model.issuerTaxIdLabel}: ${model.issuerTaxId})',
    );
    buffer.writeln('Payment:      ${model.statusText}');
    buffer.writeln('----------------------------------------');
    buffer.writeln('ITEMS:');
    for (final it in model.lines) {
      buffer.writeln(
        '• ${it.displayName} (Qty: ${it.quantityFormatted}) - ${it.amountFormatted}',
      );
    }
    buffer.writeln('----------------------------------------');
    buffer.writeln('Subtotal:     ${model.subtotalFormatted}');
    if (model.hasDiscount) {
      buffer.writeln('Discount:     ${model.discountFormatted}');
    }
    for (final row in model.taxRows) {
      buffer.writeln('${row.label}:     ${row.amountFormatted}');
    }
    buffer.writeln('TOTAL AMOUNT: ${model.totalFormatted}');
    buffer.writeln('----------------------------------------');
    buffer.writeln('');
    buffer.writeln(
      'For questions or support, contact ${model.issuerName}.',
    );
    buffer.writeln('');
    buffer.writeln('Best regards,');
    buffer.writeln(model.issuerName);
    return buffer.toString();
  }

  /// Downloads/saves the invoice PDF file to device storage / app temporary directory.
  static Future<File?> downloadInvoicePdf({
    required InvoiceDetail invoice,
    required String layout,
  }) async {
    final pdfBytes = await generateInvoicePdf(invoice: invoice, layout: layout);
    final filename =
        '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.pdf';

    Directory? dir;
    try {
      if (Platform.isAndroid) {
        final androidDownload = Directory('/storage/emulated/0/Download');
        if (await androidDownload.exists()) {
          dir = androidDownload;
        }
      }
    } catch (_) {}

    if (dir == null) {
      try {
        dir = await getDownloadsDirectory();
      } catch (_) {}
    }

    if (dir == null) {
      try {
        dir = await getExternalStorageDirectory();
      } catch (_) {}
    }

    if (dir == null) {
      try {
        dir = await getTemporaryDirectory();
      } catch (_) {}
    }

    if (dir == null) {
      try {
        dir = Directory.systemTemp;
      } catch (_) {}
    }

    if (dir != null) {
      try {
        final savePath = '${dir.path}/$filename';
        final file = File(savePath);
        await file.writeAsBytes(pdfBytes);
        return file;
      } catch (e) {
        debugPrint('Error writing PDF file: $e');
      }
    }

    return null;
  }

  /// Sends a quick text invoice summary via WhatsApp (wa.me).
  static Future<bool> sendWhatsAppTextMessage({
    required InvoiceDetail invoice,
    required String layout,
    String phoneNumber = '+91 79025 66908',
  }) async {
    if (!await NetworkConnectivity.hasInternet()) {
      return false;
    }
    final cleanPhone = normalizePhoneNumber(phoneNumber);
    final message = buildWhatsAppMessage(invoice: invoice, layout: layout);
    final uri = Uri.parse(
      'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}',
    );
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Shares the invoice as a PDF file across other apps.
  static Future<bool> sharePdfDocument({
    required InvoiceDetail invoice,
    required String layout,
    String? subject,
    String? caption,
  }) async {
    final model = InvoiceRenderModel.fromInvoiceDetail(
      invoice,
      layout: layout,
    );
    final pdfBytes = await generateInvoicePdf(invoice: invoice, layout: layout);
    final filename =
        '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.pdf';

    final file = await savePdfToTempFile(bytes: pdfBytes, filename: filename);
    if (file == null) return false;

    final shareCaption = caption ??
        'Tax Invoice ${model.invoiceNumber} from ${model.issuerName} · ${model.totalFormatted}';
    final shareSubject =
        subject ?? 'Invoice ${model.invoiceNumber} from ${model.issuerName}';

    try {
      // ignore: deprecated_member_use
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf', name: filename)],
        text: shareCaption,
        subject: shareSubject,
        sharePositionOrigin: const Rect.fromLTWH(0, 0, 400, 400),
      );
      return true;
    } catch (e) {
      debugPrint('Error sharing PDF document: $e');
      return false;
    }
  }

  /// Captures an on-screen widget wrapped in a [RepaintBoundary] as a PNG.
  static Future<Uint8List?> captureWidgetToImage(
    GlobalKey boundaryKey, {
    double pixelRatio = 2.5,
  }) async {
    try {
      final boundary = boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      return byteData?.buffer.asUint8List();
    } catch (e) {
      debugPrint('Error capturing widget to image: $e');
      return null;
    }
  }

  /// Writes image bytes to a local file in the temporary directory.
  static Future<File?> saveImageToTempFile({
    required Uint8List bytes,
    required String filename,
  }) async {
    try {
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/$filename');
      await file.writeAsBytes(bytes);
      return file;
    } catch (e) {
      debugPrint('Error saving image to temp file: $e');
      return null;
    }
  }

  /// Generates a high-resolution PNG image from [InvoiceRenderModel] using
  /// bundled `NotoSans` + `NotoSansArabic` Canvas fonts.
  static Future<Uint8List> generateInvoiceImageBytes({
    required InvoiceDetail invoice,
    required String layout,
  }) async {
    await PdfFontLoader.ensureCanvasFontsLoaded();
    final model = InvoiceRenderModel.fromInvoiceDetail(
      invoice,
      layout: layout,
    );

    const double width = 800.0;
    final int itemCount = model.lines.length;
    final double tableHeight = 60.0 + (itemCount * 38.0);
    final int summaryRows =
        1 + (model.hasDiscount ? 1 : 0) + model.taxRows.length;
    final double height = 610.0 + tableHeight + (summaryRows * 22.0);

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width, height));

    final normalizedLayout = layout.toLowerCase();
    if (normalizedLayout.contains('compact')) {
      _drawCompactImage(canvas, model, width, height);
    } else if (normalizedLayout.contains('modern')) {
      _drawModernBrandedImage(canvas, model, width, height);
    } else {
      _drawClassicImage(canvas, model, width, height);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  /// Shares the invoice layout as a PNG image directly via WhatsApp.
  static Future<bool> shareImageToWhatsApp({
    required InvoiceDetail invoice,
    required String layout,
    String phoneNumber = '+91 79025 66908',
    Uint8List? imageBytes,
  }) async {
    final model = InvoiceRenderModel.fromInvoiceDetail(
      invoice,
      layout: layout,
    );
    final bytes = imageBytes ??
        await generateInvoiceImageBytes(invoice: invoice, layout: layout);
    final filename =
        '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.png';
    final file = await saveImageToTempFile(bytes: bytes, filename: filename);
    if (file == null) return false;

    final caption =
        'Tax Invoice ${model.invoiceNumber} (${model.issuerName}) · ${model.totalFormatted}';
    final cleanPhone = normalizePhoneNumber(phoneNumber);

    if (_isMobileNative) {
      try {
        final result = await WhatsAppShare.share(
          phone: cleanPhone,
          files: [ShareFile.fromPath(file.path)],
          text: caption,
        );
        if (result.isSuccess) {
          return true;
        }
      } catch (e) {
        debugPrint('WhatsAppShare image error: $e');
      }
    }

    try {
      final webUri = Uri.parse(
        'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(caption)}',
      );
      if (!await NetworkConnectivity.hasInternet()) {
        return false;
      }
      return await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('WhatsApp direct image launch fallback error: $e');
      return false;
    }
  }

  /// Shares the invoice layout as a PNG image across other apps.
  static Future<bool> shareImageDocument({
    required InvoiceDetail invoice,
    required String layout,
    String? subject,
    String? caption,
    Uint8List? imageBytes,
  }) async {
    final model = InvoiceRenderModel.fromInvoiceDetail(
      invoice,
      layout: layout,
    );
    final bytes = imageBytes ??
        await generateInvoiceImageBytes(invoice: invoice, layout: layout);
    final filename =
        '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.png';
    final file = await saveImageToTempFile(bytes: bytes, filename: filename);
    if (file == null) return false;

    final shareCaption = caption ??
        'Tax Invoice ${model.invoiceNumber} from ${model.issuerName} · ${model.totalFormatted}';
    final shareSubject =
        subject ?? 'Invoice ${model.invoiceNumber} from ${model.issuerName}';

    try {
      // ignore: deprecated_member_use
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'image/png', name: filename)],
        text: shareCaption,
        subject: shareSubject,
        sharePositionOrigin: const Rect.fromLTWH(0, 0, 400, 400),
      );
      return true;
    } catch (e) {
      debugPrint('Error sharing invoice image: $e');
      return false;
    }
  }

  static void _paintText(
    Canvas canvas,
    String text,
    Offset offset, {
    double fontSize = 12,
    FontWeight fontWeight = FontWeight.normal,
    Color color = const Color(0xFF000000),
    double maxWidth = 700,
    TextAlign textAlign = TextAlign.left,
  }) {
    final span = TextSpan(
      text: text,
      style: TextStyle(
        fontFamily: 'NotoSans',
        fontFamilyFallback: _canvasFallbackFonts,
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
      ),
    );
    final hasArabic = RegExp(r'[\u0600-\u06FF]').hasMatch(text);
    final tp = TextPainter(
      text: span,
      textAlign: textAlign,
      textDirection: hasArabic ? ui.TextDirection.rtl : ui.TextDirection.ltr,
    );
    tp.layout(maxWidth: maxWidth);
    tp.paint(canvas, offset);
  }

  static void _drawClassicImage(
    Canvas canvas,
    InvoiceRenderModel model,
    double width,
    double height,
  ) {
    const brandBlue = Color(0xFF0F3E99);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, 10),
      Paint()..color = brandBlue,
    );

    _paintText(
      canvas,
      model.issuerName,
      const Offset(36, 30),
      fontSize: 24,
      fontWeight: FontWeight.bold,
      color: brandBlue,
      maxWidth: 420,
    );
    if (model.issuerTaxId.isNotEmpty) {
      _paintText(
        canvas,
        '${model.issuerTaxIdLabel}: ${model.issuerTaxId}',
        const Offset(36, 62),
        fontSize: 12,
        color: const Color(0xFF475569),
      );
    }
    _paintText(
      canvas,
      'Original for Recipient',
      const Offset(36, 80),
      fontSize: 11,
      color: const Color(0xFF94A3B8),
    );

    _paintText(
      canvas,
      model.documentTitle,
      Offset(width - 236, 30),
      fontSize: 20,
      fontWeight: FontWeight.bold,
      color: brandBlue,
      textAlign: TextAlign.right,
      maxWidth: 200,
    );
    _paintText(
      canvas,
      'Invoice: ${model.invoiceNumber}',
      Offset(width - 236, 58),
      fontSize: 13,
      fontWeight: FontWeight.w600,
      textAlign: TextAlign.right,
      maxWidth: 200,
    );
    _paintText(
      canvas,
      'Date: ${model.dateLongFormatted}',
      Offset(width - 236, 78),
      fontSize: 12,
      color: const Color(0xFF64748B),
      textAlign: TextAlign.right,
      maxWidth: 200,
    );
    _paintText(
      canvas,
      'Format: ${model.layout}',
      Offset(width - 236, 96),
      fontSize: 11,
      color: const Color(0xFF94A3B8),
      textAlign: TextAlign.right,
      maxWidth: 200,
    );

    canvas.drawLine(
      const Offset(36, 122),
      Offset(width - 36, 122),
      Paint()
        ..color = brandBlue
        ..strokeWidth = 2,
    );

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(36, 136, width - 72, 64),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFFF8FAFC),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(36, 136, width - 72, 64),
        const Radius.circular(8),
      ),
      Paint()
        ..color = const Color(0xFFE2E8F0)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );
    _paintText(
      canvas,
      'BILL TO:',
      const Offset(50, 146),
      fontSize: 10,
      fontWeight: FontWeight.bold,
      color: const Color(0xFF64748B),
    );
    _paintText(
      canvas,
      model.clientName,
      const Offset(50, 162),
      fontSize: 14,
      fontWeight: FontWeight.bold,
      color: const Color(0xFF0F172A),
      maxWidth: 420,
    );
    if (model.clientAddress.isNotEmpty) {
      _paintText(
        canvas,
        model.clientAddress,
        const Offset(50, 180),
        fontSize: 11,
        color: const Color(0xFF64748B),
        maxWidth: 420,
      );
    }
    _paintText(
      canvas,
      model.statusText,
      Offset(width - 220, 158),
      fontSize: 12,
      fontWeight: FontWeight.bold,
      color: model.isPaid ? const Color(0xFF16A34A) : const Color(0xFFD97706),
      textAlign: TextAlign.right,
      maxWidth: 170,
    );

    double y = 216;
    canvas.drawRect(
      Rect.fromLTWH(36, y, width - 72, 34),
      Paint()..color = brandBlue,
    );
    _paintText(
      canvas,
      '#',
      const Offset(48, 226),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );
    _paintText(
      canvas,
      'Item Description',
      const Offset(90, 226),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );
    _paintText(
      canvas,
      'Qty',
      const Offset(450, 226),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );
    _paintText(
      canvas,
      'Rate',
      const Offset(540, 226),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );
    _paintText(
      canvas,
      'Amount',
      const Offset(660, 226),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );

    y += 34;
    for (int i = 0; i < model.lines.length; i++) {
      final it = model.lines[i];
      if (i % 2 == 1) {
        canvas.drawRect(
          Rect.fromLTWH(36, y, width - 72, 34),
          Paint()..color = const Color(0xFFF8FAFC),
        );
      }
      canvas.drawLine(
        Offset(36, y + 34),
        Offset(width - 36, y + 34),
        Paint()
          ..color = const Color(0xFFE2E8F0)
          ..strokeWidth = 1,
      );

      _paintText(
        canvas,
        '${it.index}',
        Offset(50, y + 10),
        fontSize: 11,
        color: const Color(0xFF334155),
      );
      _paintText(
        canvas,
        it.displayName,
        Offset(90, y + 10),
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: const Color(0xFF0F172A),
        maxWidth: 345,
      );
      _paintText(
        canvas,
        it.quantityFormatted,
        Offset(455, y + 10),
        fontSize: 11,
        color: const Color(0xFF334155),
      );
      _paintText(
        canvas,
        it.rateFormatted,
        Offset(510, y + 10),
        fontSize: 11,
        color: const Color(0xFF334155),
        textAlign: TextAlign.right,
        maxWidth: 110,
      );
      _paintText(
        canvas,
        it.amountFormatted,
        Offset(630, y + 10),
        fontSize: 11,
        fontWeight: FontWeight.bold,
        color: const Color(0xFF0F172A),
        textAlign: TextAlign.right,
        maxWidth: 120,
      );

      y += 34;
    }

    y += 24;
    _paintText(
      canvas,
      'Notes & Terms:',
      Offset(36, y),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFF334155),
    );
    _paintText(
      canvas,
      model.note,
      Offset(36, y + 18),
      fontSize: 10,
      color: const Color(0xFF64748B),
      maxWidth: 320,
    );
    _paintText(
      canvas,
      model.pricingModeNote,
      Offset(36, y + 40),
      fontSize: 9,
      color: const Color(0xFF94A3B8),
    );
    _paintText(
      canvas,
      'Authorized Signatory',
      Offset(36, y + 66),
      fontSize: 10,
      color: const Color(0xFF94A3B8),
    );
    canvas.drawLine(
      Offset(36, y + 86),
      Offset(180, y + 86),
      Paint()..color = const Color(0xFFCBD5E1),
    );
    _paintText(
      canvas,
      model.issuerName,
      Offset(36, y + 92),
      fontSize: 10,
      fontWeight: FontWeight.bold,
      color: const Color(0xFF334155),
    );

    final int lineCount = 1 + (model.hasDiscount ? 1 : 0) + model.taxRows.length;
    final double cardHeight = 56.0 + (lineCount * 22.0);
    final totalsRect = Rect.fromLTWH(width - 340, y, 304, cardHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(totalsRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFFF8FAFC),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(totalsRect, const Radius.circular(8)),
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1,
    );

    double rowY = y + 12;
    _paintText(
      canvas,
      'Subtotal',
      Offset(width - 324, rowY),
      fontSize: 11,
      color: const Color(0xFF64748B),
    );
    _paintText(
      canvas,
      model.subtotalFormatted,
      Offset(width - 170, rowY),
      fontSize: 11,
      textAlign: TextAlign.right,
      maxWidth: 120,
    );
    rowY += 22;

    if (model.hasDiscount) {
      _paintText(
        canvas,
        'Discount',
        Offset(width - 324, rowY),
        fontSize: 11,
        color: const Color(0xFFDC2626),
      );
      _paintText(
        canvas,
        model.discountFormatted,
        Offset(width - 170, rowY),
        fontSize: 11,
        color: const Color(0xFFDC2626),
        textAlign: TextAlign.right,
        maxWidth: 120,
      );
      rowY += 22;
    }

    for (final tax in model.taxRows) {
      _paintText(
        canvas,
        tax.label,
        Offset(width - 324, rowY),
        fontSize: 11,
        color: const Color(0xFF64748B),
      );
      _paintText(
        canvas,
        tax.amountFormatted,
        Offset(width - 170, rowY),
        fontSize: 11,
        textAlign: TextAlign.right,
        maxWidth: 120,
      );
      rowY += 22;
    }

    canvas.drawLine(
      Offset(width - 324, rowY + 2),
      Offset(width - 50, rowY + 2),
      Paint()..color = const Color(0xFFCBD5E1),
    );

    _paintText(
      canvas,
      'Grand Total:',
      Offset(width - 324, rowY + 12),
      fontSize: 13,
      fontWeight: FontWeight.bold,
      color: brandBlue,
    );
    _paintText(
      canvas,
      model.totalFormatted,
      Offset(width - 190, rowY + 12),
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: brandBlue,
      textAlign: TextAlign.right,
      maxWidth: 140,
    );
  }

  static void _drawCompactImage(
    Canvas canvas,
    InvoiceRenderModel model,
    double width,
    double height,
  ) {
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    canvas.drawRect(
      Rect.fromLTWH(20, 20, width - 40, 56),
      Paint()..color = const Color(0xFFF1F5F9),
    );
    _paintText(
      canvas,
      model.issuerName,
      const Offset(36, 30),
      fontSize: 16,
      fontWeight: FontWeight.bold,
    );
    _paintText(
      canvas,
      '${model.issuerTaxIdLabel}: ${model.issuerTaxId} | Compact Receipt',
      const Offset(36, 52),
      fontSize: 10,
      color: const Color(0xFF64748B),
    );

    _paintText(
      canvas,
      model.invoiceNumber,
      Offset(width - 200, 30),
      fontSize: 13,
      fontWeight: FontWeight.bold,
      textAlign: TextAlign.right,
      maxWidth: 150,
    );
    _paintText(
      canvas,
      'Date: ${model.dateShortFormatted}',
      Offset(width - 200, 52),
      fontSize: 10,
      color: const Color(0xFF64748B),
      textAlign: TextAlign.right,
      maxWidth: 150,
    );

    double y = 88;
    _paintText(
      canvas,
      'Customer: ${model.clientName}',
      Offset(24, y),
      fontSize: 11,
      fontWeight: FontWeight.bold,
    );
    _paintText(
      canvas,
      'Status: ${model.statusText}',
      Offset(width - 200, y),
      fontSize: 10,
      fontWeight: FontWeight.bold,
      color: model.isPaid ? const Color(0xFF16A34A) : const Color(0xFFD97706),
      textAlign: TextAlign.right,
      maxWidth: 170,
    );

    y += 24;
    canvas.drawRect(
      Rect.fromLTWH(20, y, width - 40, 28),
      Paint()..color = const Color(0xFFE2E8F0),
    );
    _paintText(
      canvas,
      'Item',
      Offset(30, y + 7),
      fontSize: 10,
      fontWeight: FontWeight.bold,
    );
    _paintText(
      canvas,
      'Qty',
      Offset(460, y + 7),
      fontSize: 10,
      fontWeight: FontWeight.bold,
    );
    _paintText(
      canvas,
      'Rate',
      Offset(540, y + 7),
      fontSize: 10,
      fontWeight: FontWeight.bold,
    );
    _paintText(
      canvas,
      'Total',
      Offset(660, y + 7),
      fontSize: 10,
      fontWeight: FontWeight.bold,
    );

    y += 28;
    for (int i = 0; i < model.lines.length; i++) {
      final it = model.lines[i];
      canvas.drawLine(
        Offset(20, y + 26),
        Offset(width - 20, y + 26),
        Paint()..color = const Color(0xFFF1F5F9),
      );
      _paintText(
        canvas,
        it.displayName,
        Offset(30, y + 6),
        fontSize: 10,
        maxWidth: 400,
      );
      _paintText(
        canvas,
        it.quantityFormatted,
        Offset(465, y + 6),
        fontSize: 10,
      );
      _paintText(
        canvas,
        it.rateFormatted,
        Offset(510, y + 6),
        fontSize: 10,
        textAlign: TextAlign.right,
        maxWidth: 110,
      );
      _paintText(
        canvas,
        it.amountFormatted,
        Offset(630, y + 6),
        fontSize: 10,
        fontWeight: FontWeight.bold,
        textAlign: TextAlign.right,
        maxWidth: 120,
      );
      y += 26;
    }

    y += 16;
    final int lineCount = 1 + (model.hasDiscount ? 1 : 0) + model.taxRows.length;
    final double cardHeight = 46.0 + (lineCount * 18.0);
    final cardRect = Rect.fromLTWH(width - 290, y, 270, cardHeight);
    canvas.drawRect(cardRect, Paint()..color = const Color(0xFFF8FAFC));
    canvas.drawRect(
      cardRect,
      Paint()
        ..color = const Color(0xFFCBD5E1)
        ..style = PaintingStyle.stroke,
    );

    double rowY = y + 10;
    _paintText(
      canvas,
      'Subtotal',
      Offset(width - 278, rowY),
      fontSize: 10,
      color: const Color(0xFF64748B),
    );
    _paintText(
      canvas,
      model.subtotalFormatted,
      Offset(width - 140, rowY),
      fontSize: 10,
      textAlign: TextAlign.right,
      maxWidth: 110,
    );
    rowY += 18;

    if (model.hasDiscount) {
      _paintText(
        canvas,
        'Discount',
        Offset(width - 278, rowY),
        fontSize: 10,
        color: const Color(0xFFDC2626),
      );
      _paintText(
        canvas,
        model.discountFormatted,
        Offset(width - 140, rowY),
        fontSize: 10,
        color: const Color(0xFFDC2626),
        textAlign: TextAlign.right,
        maxWidth: 110,
      );
      rowY += 18;
    }

    for (final tax in model.taxRows) {
      _paintText(
        canvas,
        tax.label,
        Offset(width - 278, rowY),
        fontSize: 10,
        color: const Color(0xFF64748B),
      );
      _paintText(
        canvas,
        tax.amountFormatted,
        Offset(width - 140, rowY),
        fontSize: 10,
        textAlign: TextAlign.right,
        maxWidth: 110,
      );
      rowY += 18;
    }

    canvas.drawLine(
      Offset(width - 278, rowY + 2),
      Offset(width - 30, rowY + 2),
      Paint()..color = const Color(0xFFCBD5E1),
    );

    _paintText(
      canvas,
      'NET PAYABLE',
      Offset(width - 278, rowY + 10),
      fontSize: 12,
      fontWeight: FontWeight.bold,
    );
    _paintText(
      canvas,
      model.totalFormatted,
      Offset(width - 160, rowY + 10),
      fontSize: 14,
      fontWeight: FontWeight.bold,
      textAlign: TextAlign.right,
      maxWidth: 130,
    );
  }

  static void _drawModernBrandedImage(
    Canvas canvas,
    InvoiceRenderModel model,
    double width,
    double height,
  ) {
    const brandBlue = Color(0xFF0F3E99);
    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, height),
      Paint()..color = const Color(0xFFFFFFFF),
    );

    canvas.drawRect(
      Rect.fromLTWH(0, 0, width, 130),
      Paint()..color = brandBlue,
    );

    _paintText(
      canvas,
      model.issuerName,
      const Offset(36, 28),
      fontSize: 26,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );
    if (model.issuerTaxId.isNotEmpty) {
      _paintText(
        canvas,
        '${model.issuerTaxIdLabel}: ${model.issuerTaxId}',
        const Offset(36, 64),
        fontSize: 11,
        color: const Color(0xFFCBD5E1),
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(36, 86, 175, 22),
        const Radius.circular(4),
      ),
      Paint()..color = const Color(0xFFFFFFFF),
    );
    _paintText(
      canvas,
      'MODERN BRANDED TEMPLATE',
      const Offset(42, 91),
      fontSize: 9.5,
      fontWeight: FontWeight.bold,
      color: brandBlue,
    );

    _paintText(
      canvas,
      'INVOICE',
      Offset(width - 236, 24),
      fontSize: 22,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
      textAlign: TextAlign.right,
      maxWidth: 200,
    );
    _paintText(
      canvas,
      model.invoiceNumber,
      Offset(width - 236, 52),
      fontSize: 13,
      fontWeight: FontWeight.w600,
      color: const Color(0xFFFFFFFF),
      textAlign: TextAlign.right,
      maxWidth: 200,
    );
    if (model.orderNumber != null && model.orderNumber!.trim().isNotEmpty) {
      _paintText(
        canvas,
        'Order: ${model.orderNumber!}',
        Offset(width - 236, 70),
        fontSize: 10,
        color: const Color(0xFFE2E8F0),
        textAlign: TextAlign.right,
        maxWidth: 200,
      );
    }
    _paintText(
      canvas,
      model.dateLongFormatted,
      Offset(width - 236, 86),
      fontSize: 11,
      color: const Color(0xFFCBD5E1),
      textAlign: TextAlign.right,
      maxWidth: 200,
    );

    double y = 150;
    _paintText(
      canvas,
      'BILLED TO',
      Offset(36, y),
      fontSize: 10,
      fontWeight: FontWeight.bold,
      color: brandBlue,
    );
    _paintText(
      canvas,
      model.clientName,
      Offset(36, y + 16),
      fontSize: 14,
      fontWeight: FontWeight.bold,
    );
    double clientOffset = y + 34;
    if (model.clientBusinessName != null &&
        model.clientBusinessName!.trim().isNotEmpty) {
      _paintText(
        canvas,
        model.clientBusinessName!,
        Offset(36, clientOffset),
        fontSize: 11,
        fontWeight: FontWeight.w600,
        color: const Color(0xFF334155),
      );
      clientOffset += 16;
    }
    if (model.clientAddress.isNotEmpty) {
      _paintText(
        canvas,
        model.clientAddress,
        Offset(36, clientOffset),
        fontSize: 11,
        color: const Color(0xFF64748B),
      );
      clientOffset += 16;
    }
    if (model.clientPhone != null && model.clientPhone!.trim().isNotEmpty) {
      _paintText(
        canvas,
        'Mobile: ${model.clientPhone!}',
        Offset(36, clientOffset),
        fontSize: 10.5,
        color: const Color(0xFF64748B),
      );
    }

    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(width - 210, y + 10, 174, 28),
        const Radius.circular(6),
      ),
      Paint()
        ..color =
            model.isPaid ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
    );
    _paintText(
      canvas,
      model.isPaid
          ? 'PAID VIA ${model.paymentMethod}'
          : 'PENDING PAYMENT',
      Offset(width - 200, y + 17),
      fontSize: 10,
      fontWeight: FontWeight.bold,
      color:
          model.isPaid ? const Color(0xFF166534) : const Color(0xFFB45309),
    );

    y += 70;
    canvas.drawRect(
      Rect.fromLTWH(36, y, width - 72, 34),
      Paint()..color = brandBlue,
    );
    _paintText(
      canvas,
      '#',
      Offset(48, y + 10),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );
    _paintText(
      canvas,
      'DESCRIPTION',
      Offset(90, y + 10),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );
    _paintText(
      canvas,
      'QTY',
      Offset(455, y + 10),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );
    _paintText(
      canvas,
      'UNIT PRICE',
      Offset(540, y + 10),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );
    _paintText(
      canvas,
      'TOTAL',
      Offset(660, y + 10),
      fontSize: 11,
      fontWeight: FontWeight.bold,
      color: const Color(0xFFFFFFFF),
    );

    y += 34;
    for (int i = 0; i < model.lines.length; i++) {
      final it = model.lines[i];
      if (i % 2 == 1) {
        canvas.drawRect(
          Rect.fromLTWH(36, y, width - 72, 32),
          Paint()..color = const Color(0xFFF8FAFC),
        );
      }
      canvas.drawLine(
        Offset(36, y + 32),
        Offset(width - 36, y + 32),
        Paint()..color = const Color(0xFFE2E8F0),
      );
      _paintText(canvas, '${it.index}', Offset(50, y + 8), fontSize: 11);
      _paintText(
        canvas,
        it.displayName,
        Offset(90, y + 8),
        fontSize: 11,
        fontWeight: FontWeight.w500,
        maxWidth: 345,
      );
      _paintText(canvas, it.quantityFormatted, Offset(460, y + 8), fontSize: 11);
      _paintText(
        canvas,
        it.rateFormatted,
        Offset(510, y + 8),
        fontSize: 11,
        textAlign: TextAlign.right,
        maxWidth: 110,
      );
      _paintText(
        canvas,
        it.amountFormatted,
        Offset(630, y + 8),
        fontSize: 11,
        fontWeight: FontWeight.bold,
        textAlign: TextAlign.right,
        maxWidth: 120,
      );
      y += 32;
    }

    y += 20;
    final leftRect = Rect.fromLTWH(36, y, 320, 85);
    canvas.drawRRect(
      RRect.fromRectAndRadius(leftRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFFF1F5F9),
    );
    _paintText(
      canvas,
      'Instant Digital Receipt',
      Offset(50, y + 14),
      fontSize: 12,
      fontWeight: FontWeight.bold,
      color: brandBlue,
    );
    _paintText(
      canvas,
      'Verified by BillX Point-of-Sale.\nThank you for choosing ${model.issuerName}.',
      Offset(50, y + 36),
      fontSize: 10,
      color: const Color(0xFF475569),
      maxWidth: 290,
    );

    final int lineCount = 1 + (model.hasDiscount ? 1 : 0) + model.taxRows.length;
    final double cardHeight = 56.0 + (lineCount * 22.0);
    final rightRect = Rect.fromLTWH(width - 340, y, 304, cardHeight);
    canvas.drawRRect(
      RRect.fromRectAndRadius(rightRect, const Radius.circular(8)),
      Paint()..color = const Color(0xFFEFF6FF),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(rightRect, const Radius.circular(8)),
      Paint()
        ..color = brandBlue
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    double rowY = y + 12;
    _paintText(
      canvas,
      'Subtotal',
      Offset(width - 324, rowY),
      fontSize: 11,
      color: const Color(0xFF64748B),
    );
    _paintText(
      canvas,
      model.subtotalFormatted,
      Offset(width - 170, rowY),
      fontSize: 11,
      textAlign: TextAlign.right,
      maxWidth: 120,
    );
    rowY += 22;

    if (model.hasDiscount) {
      _paintText(
        canvas,
        'Discount',
        Offset(width - 324, rowY),
        fontSize: 11,
        color: const Color(0xFFDC2626),
      );
      _paintText(
        canvas,
        model.discountFormatted,
        Offset(width - 170, rowY),
        fontSize: 11,
        color: const Color(0xFFDC2626),
        textAlign: TextAlign.right,
        maxWidth: 120,
      );
      rowY += 22;
    }

    for (final tax in model.taxRows) {
      _paintText(
        canvas,
        tax.label,
        Offset(width - 324, rowY),
        fontSize: 11,
        color: const Color(0xFF64748B),
      );
      _paintText(
        canvas,
        tax.amountFormatted,
        Offset(width - 170, rowY),
        fontSize: 11,
        textAlign: TextAlign.right,
        maxWidth: 120,
      );
      rowY += 22;
    }

    canvas.drawLine(
      Offset(width - 324, rowY + 2),
      Offset(width - 50, rowY + 2),
      Paint()..color = brandBlue,
    );

    _paintText(
      canvas,
      'AMOUNT PAID:',
      Offset(width - 324, rowY + 12),
      fontSize: 12,
      fontWeight: FontWeight.bold,
      color: brandBlue,
    );
    _paintText(
      canvas,
      model.totalFormatted,
      Offset(width - 190, rowY + 12),
      fontSize: 16,
      fontWeight: FontWeight.bold,
      color: brandBlue,
      textAlign: TextAlign.right,
      maxWidth: 140,
    );
  }
}
