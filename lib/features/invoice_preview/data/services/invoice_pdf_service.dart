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
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:whatsapp_share_plus/whatsapp_share_plus.dart';
import 'package:flutter_email_sender/flutter_email_sender.dart';

import '../../../quick_bill/domain/entities/quick_bill_draft.dart';
import '../../domain/entities/business_entity.dart';
import '../../domain/entities/client_address.dart';
import '../../domain/entities/invoice_detail.dart';
import '../../domain/entities/invoice_line_item.dart';

/// Production-ready PDF generation and sharing service for BillX.
/// Generates genuine PDF documents in all 3 merchant-selected formats:
/// 1. Classic (Recommended): Standard single-column business tax invoice.
/// 2. Compact: Condensed layout with tighter margins and spacing.
/// 3. Modern Branded: High-contrast header banner with corporate branding and UPI section.
class InvoicePdfService {
  /// Converts a [QuickBillDraft] to an [InvoiceDetail] domain entity.
  static InvoiceDetail draftToInvoiceDetail(
    QuickBillDraft draft, {
    String storeName = 'Ananya Stores',
    String storeGstin = '32ABCDE1234F1Z5',
  }) {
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
      items: draft.products.map((p) {
        return InvoiceLineItem(
          name: p.name,
          quantity: p.quantity,
          rate: p.unitPrice,
          amount: p.lineTotal,
        );
      }).toList(),
      subtotal: draft.subtotal,
      discount: draft.discount,
      gstPercentage: draft.gstPercentage,
      gstAmount: draft.gstAmount,
      total: draft.grandTotal,
      isPaid: true,
      paymentMethod: draft.paymentMethod.name.toUpperCase(),
      paymentDate: draft.date,
      note: 'Thank you for your business.',
    );
  }

  /// Generates a PDF byte buffer for the given invoice in the specified layout format.
  static Future<Uint8List> generateInvoicePdf({
    required InvoiceDetail invoice,
    String layout = 'Classic',
  }) async {
    final pdf = pw.Document();
    final theme = pw.ThemeData.withFont(
      base: pw.Font.helvetica(),
      bold: pw.Font.helveticaBold(),
    );

    final normalizedLayout = layout.toLowerCase();

    if (normalizedLayout.contains('compact')) {
      pdf.addPage(_buildCompactPdfPage(invoice, theme));
    } else if (normalizedLayout.contains('modern')) {
      pdf.addPage(_buildModernBrandedPdfPage(invoice, theme));
    } else {
      // Default to Classic
      pdf.addPage(_buildClassicPdfPage(invoice, theme));
    }

    return pdf.save();
  }

  // ─── 1. Classic Layout PDF Page ─────────────────────────────────────────────
  static pw.Page _buildClassicPdfPage(
    InvoiceDetail invoice,
    pw.ThemeData theme,
  ) {
    final dateFormat = DateFormat('dd MMM yyyy');

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      theme: theme,
      margin: const pw.EdgeInsets.all(32),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Top Header: Business name and TAX INVOICE title
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.start,
                  children: [
                    pw.Text(
                      invoice.issuer.name,
                      style: pw.TextStyle(
                        fontSize: 20,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'GSTIN: ${invoice.issuer.gstin}',
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                    pw.Text(
                      'Original for Recipient',
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                    ),
                  ],
                ),
                pw.Column(
                  crossAxisAlignment: pw.CrossAxisAlignment.end,
                  children: [
                    pw.Text(
                      'TAX INVOICE',
                      style: pw.TextStyle(
                        fontSize: 18,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.blue900,
                      ),
                    ),
                    pw.SizedBox(height: 3),
                    pw.Text(
                      'Invoice No: ${invoice.invoiceNumber}',
                      style: pw.TextStyle(
                        fontSize: 11,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      'Date: ${dateFormat.format(invoice.client.invoiceDate)}',
                      style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
                    ),
                    pw.Text(
                      'Format: Classic',
                      style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
                    ),
                  ],
                ),
              ],
            ),
            pw.SizedBox(height: 12),
            pw.Divider(color: PdfColors.blue900, thickness: 1.5),
            pw.SizedBox(height: 12),

            // Bill To Section
            pw.Container(
              padding: const pw.EdgeInsets.all(10),
              decoration: pw.BoxDecoration(
                color: PdfColors.grey100,
                borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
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
                        invoice.client.clientName,
                        style: pw.TextStyle(
                          fontSize: 12,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      if (invoice.client.address.isNotEmpty) ...[
                        pw.SizedBox(height: 2),
                        pw.Text(
                          invoice.client.address,
                          style: const pw.TextStyle(fontSize: 10, color: PdfColors.grey700),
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
                        invoice.isPaid ? 'PAID (${invoice.paymentMethod})' : 'PENDING',
                        style: pw.TextStyle(
                          fontSize: 11,
                          fontWeight: pw.FontWeight.bold,
                          color: invoice.isPaid ? PdfColors.green700 : PdfColors.orange700,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 16),

            // Items Table
            _buildClassicItemsTable(invoice),
            pw.SizedBox(height: 16),

            // Summary / Calculations Block
            pw.Row(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                // Notes & terms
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
                        invoice.note.isNotEmpty ? invoice.note : 'Thank you for your business.',
                        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey600),
                      ),
                      pw.SizedBox(height: 16),
                      pw.Text(
                        'Authorized Signatory',
                        style: const pw.TextStyle(fontSize: 9, color: PdfColors.grey500),
                      ),
                      pw.SizedBox(height: 20),
                      pw.Container(width: 120, height: 1, color: PdfColors.grey400),
                      pw.SizedBox(height: 2),
                      pw.Text(
                        invoice.issuer.name,
                        style: pw.TextStyle(fontSize: 8, fontWeight: pw.FontWeight.bold),
                      ),
                    ],
                  ),
                ),
                pw.SizedBox(width: 20),
                // Price calculations
                pw.Expanded(
                  flex: 4,
                  child: _buildClassicTotalsCard(invoice),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  static pw.Widget _buildClassicItemsTable(InvoiceDetail invoice) {
    final headers = ['#', 'Item Description', 'Qty', 'Rate', 'Amount'];

    return pw.TableHelper.fromTextArray(
      headers: headers,
      data: List<List<dynamic>>.generate(invoice.items.length, (index) {
        final item = invoice.items[index];
        return [
          '${index + 1}',
          item.name,
          '${item.quantity}',
          'Rs. ${item.rate.toStringAsFixed(2)}',
          'Rs. ${item.amount.toStringAsFixed(2)}',
        ];
      }),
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

  static pw.Widget _buildClassicTotalsCard(InvoiceDetail invoice) {
    return pw.Container(
      padding: const pw.EdgeInsets.all(10),
      decoration: pw.BoxDecoration(
        border: pw.Border.all(color: PdfColors.grey300),
        borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
      ),
      child: pw.Column(
        children: [
          _buildSummaryLine('Subtotal', 'Rs. ${invoice.subtotal.toStringAsFixed(2)}'),
          if (invoice.discount > 0)
            _buildSummaryLine('Discount', '-Rs. ${invoice.discount.toStringAsFixed(2)}', isNegative: true),
          _buildSummaryLine(
            'GST (${invoice.gstPercentage.toStringAsFixed(0)}%)',
            'Rs. ${invoice.gstAmount.toStringAsFixed(2)}',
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
                'Rs. ${invoice.total.toStringAsFixed(2)}',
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
    InvoiceDetail invoice,
    pw.ThemeData theme,
  ) {
    final dateFormat = DateFormat('dd/MM/yyyy');

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      theme: theme,
      margin: const pw.EdgeInsets.all(18),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Compact Header Bar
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
                        invoice.issuer.name,
                        style: pw.TextStyle(fontSize: 14, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        'GST: ${invoice.issuer.gstin} | Compact Receipt',
                        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                  pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.end,
                    children: [
                      pw.Text(
                        invoice.invoiceNumber,
                        style: pw.TextStyle(fontSize: 11, fontWeight: pw.FontWeight.bold),
                      ),
                      pw.Text(
                        'Date: ${dateFormat.format(invoice.client.invoiceDate)}',
                        style: const pw.TextStyle(fontSize: 8, color: PdfColors.grey700),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            pw.SizedBox(height: 6),

            // Compact Client Line
            pw.Row(
              mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
              children: [
                pw.Text(
                  'Customer: ${invoice.client.clientName}',
                  style: pw.TextStyle(fontSize: 9, fontWeight: pw.FontWeight.bold),
                ),
                pw.Text(
                  'Status: ${invoice.isPaid ? 'PAID (${invoice.paymentMethod})' : 'PENDING'}',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                    color: invoice.isPaid ? PdfColors.green800 : PdfColors.orange800,
                  ),
                ),
              ],
            ),
            pw.SizedBox(height: 8),

            // Compact Items Table
            pw.TableHelper.fromTextArray(
              headers: ['Item', 'Qty', 'Rate', 'Total'],
              data: invoice.items.map((item) {
                return [
                  item.name,
                  '${item.quantity}',
                  'Rs. ${item.rate.toStringAsFixed(2)}',
                  'Rs. ${item.amount.toStringAsFixed(2)}',
                ];
              }).toList(),
              headerStyle: pw.TextStyle(
                fontWeight: pw.FontWeight.bold,
                fontSize: 8.5,
                color: PdfColors.black,
              ),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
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

            // Compact Total Row
            pw.Align(
              alignment: pw.Alignment.centerRight,
              child: pw.Container(
                width: 200,
                padding: const pw.EdgeInsets.all(6),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.grey400, width: 0.5),
                ),
                child: pw.Column(
                  children: [
                    _buildSummaryLine('Subtotal', 'Rs. ${invoice.subtotal.toStringAsFixed(2)}', fontSize: 8),
                    _buildSummaryLine(
                      'GST (${invoice.gstPercentage.toStringAsFixed(0)}%)',
                      'Rs. ${invoice.gstAmount.toStringAsFixed(2)}',
                      fontSize: 8,
                    ),
                    pw.Divider(thickness: 0.5),
                    _buildSummaryLine(
                      'NET PAYABLE',
                      'Rs. ${invoice.total.toStringAsFixed(2)}',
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
    InvoiceDetail invoice,
    pw.ThemeData theme,
  ) {
    final dateFormat = DateFormat('MMMM dd, yyyy');
    const brandBlue = PdfColor.fromInt(0xFF0F3E99);

    return pw.Page(
      pageFormat: PdfPageFormat.a4,
      theme: theme,
      margin: const pw.EdgeInsets.all(0),
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            // Top Modern Branded Banner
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
                        invoice.issuer.name,
                        style: pw.TextStyle(
                          color: PdfColors.white,
                          fontSize: 24,
                          fontWeight: pw.FontWeight.bold,
                        ),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Text(
                        'GSTIN: ${invoice.issuer.gstin}',
                        style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 10),
                      ),
                      pw.SizedBox(height: 4),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: const pw.BoxDecoration(
                          color: PdfColors.white,
                          borderRadius: pw.BorderRadius.all(pw.Radius.circular(4)),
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
                        invoice.invoiceNumber,
                        style: pw.TextStyle(color: PdfColors.white, fontSize: 12, fontWeight: pw.FontWeight.bold),
                      ),
                      if (invoice.orderNumber != null && invoice.orderNumber!.trim().isNotEmpty)
                        pw.Text(
                          'Order: ${invoice.orderNumber!}',
                          style: const pw.TextStyle(color: PdfColors.grey200, fontSize: 10),
                        ),
                      pw.Text(
                        dateFormat.format(invoice.client.invoiceDate),
                        style: const pw.TextStyle(color: PdfColors.grey300, fontSize: 10),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Body with padding
            pw.Padding(
              padding: const pw.EdgeInsets.fromLTRB(36, 20, 36, 32),
              child: pw.Column(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Client Card & Payment Pill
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
                            invoice.client.clientName,
                            style: pw.TextStyle(fontSize: 13, fontWeight: pw.FontWeight.bold),
                          ),
                          if (invoice.client.businessName != null && invoice.client.businessName!.trim().isNotEmpty)
                            pw.Text(
                              invoice.client.businessName!,
                              style: pw.TextStyle(fontSize: 10, fontWeight: pw.FontWeight.bold, color: PdfColors.grey900),
                            ),
                          if (invoice.client.address.isNotEmpty)
                            pw.Text(
                              invoice.client.address,
                              style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
                            ),
                          if (invoice.client.phone != null && invoice.client.phone!.trim().isNotEmpty)
                            pw.Text(
                              'Mobile: ${invoice.client.phone!}',
                              style: const pw.TextStyle(fontSize: 9.5, color: PdfColors.grey700),
                            ),
                        ],
                      ),
                      pw.Container(
                        padding: const pw.EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: pw.BoxDecoration(
                          color: invoice.isPaid ? PdfColors.green50 : PdfColors.orange50,
                          borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
                          border: pw.Border.all(
                            color: invoice.isPaid ? PdfColors.green700 : PdfColors.orange700,
                          ),
                        ),
                        child: pw.Text(
                          invoice.isPaid ? 'PAID VIA ${invoice.paymentMethod}' : 'PENDING PAYMENT',
                          style: pw.TextStyle(
                            fontSize: 9,
                            fontWeight: pw.FontWeight.bold,
                            color: invoice.isPaid ? PdfColors.green800 : PdfColors.orange800,
                          ),
                        ),
                      ),
                    ],
                  ),
                  pw.SizedBox(height: 16),

                  // Zebra Styled Table
                  pw.TableHelper.fromTextArray(
                    headers: ['#', 'DESCRIPTION', 'QTY', 'UNIT PRICE', 'TOTAL'],
                    data: List<List<dynamic>>.generate(invoice.items.length, (idx) {
                      final it = invoice.items[idx];
                      return [
                        '${idx + 1}',
                        it.name,
                        '${it.quantity}',
                        'Rs. ${it.rate.toStringAsFixed(2)}',
                        'Rs. ${it.amount.toStringAsFixed(2)}',
                      ];
                    }),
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

                  // Bottom Calculation & QR / UPI area
                  pw.Row(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      // UPI / Brand guarantee box
                      pw.Expanded(
                        flex: 5,
                        child: pw.Container(
                          padding: const pw.EdgeInsets.all(10),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.grey100,
                            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(6)),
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
                                'Verified by BillX Point-of-Sale.\nThank you for choosing ${invoice.issuer.name}.',
                                style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey700),
                              ),
                            ],
                          ),
                        ),
                      ),
                      pw.SizedBox(width: 20),
                      // Modern Totals card
                      pw.Expanded(
                        flex: 5,
                        child: pw.Container(
                          padding: const pw.EdgeInsets.all(10),
                          decoration: pw.BoxDecoration(
                            color: PdfColors.blue50,
                            borderRadius: const pw.BorderRadius.all(pw.Radius.circular(8)),
                            border: pw.Border.all(color: brandBlue, width: 1),
                          ),
                          child: pw.Column(
                            children: [
                              _buildSummaryLine('Subtotal', 'Rs. ${invoice.subtotal.toStringAsFixed(2)}'),
                              if (invoice.discount > 0)
                                _buildSummaryLine('Discount', '-Rs. ${invoice.discount.toStringAsFixed(2)}', isNegative: true),
                              _buildSummaryLine(
                                'GST (${invoice.gstPercentage.toStringAsFixed(0)}%)',
                                'Rs. ${invoice.gstAmount.toStringAsFixed(2)}',
                              ),
                              pw.Divider(color: brandBlue, thickness: 1),
                              pw.Row(
                                mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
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
                                    'Rs. ${invoice.total.toStringAsFixed(2)}',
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

  /// Cleans phone number to international format without spaces or symbols (e.g. +91 79025 66908 -> 917902566908).
  static String normalizePhoneNumber(String phone) {
    return phone.replaceAll(RegExp(r'[^0-9]'), '');
  }

  /// Builds a friendly, structured WhatsApp message body.
  static String buildWhatsAppMessage({
    required InvoiceDetail invoice,
    required String layout,
  }) {
    final buffer = StringBuffer();
    buffer.writeln('🧾 *TAX INVOICE - ${invoice.issuer.name.toUpperCase()}*');
    buffer.writeln('Invoice No: *${invoice.invoiceNumber}*');
    buffer.writeln('Format: *$layout*');
    buffer.writeln('Customer: ${invoice.client.clientName}');
    buffer.writeln('Total Amount: *₹${invoice.total.toStringAsFixed(2)}*');
    buffer.writeln('Status: *${invoice.isPaid ? 'PAID (${invoice.paymentMethod})' : 'PENDING'}*');
    buffer.writeln('');
    buffer.writeln('Items:');
    for (final it in invoice.items) {
      buffer.writeln('• ${it.name} (x${it.quantity}) - ₹${it.amount.toStringAsFixed(2)}');
    }
    buffer.writeln('');
    buffer.writeln('Thank you for your business! Please find your official PDF attached.');
    return buffer.toString();
  }

  /// Shares the invoice as a PDF file directly to a specific WhatsApp number (+91 79025 66908).
  /// Uses WhatsApp direct sharing to send the genuine PDF document directly to the target recipient
  /// without opening the general all-apps share chooser.
  static Future<bool> shareToWhatsApp({
    required InvoiceDetail invoice,
    required String layout,
    String phoneNumber = '+91 79025 66908',
  }) async {
    // 1. Generate PDF in the exact selected layout
    final pdfBytes = await generateInvoicePdf(invoice: invoice, layout: layout);
    final filename = '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.pdf';

    // 2. Save PDF to local file
    final file = await savePdfToTempFile(bytes: pdfBytes, filename: filename);
    if (file == null) return false;

    final caption = 'Tax Invoice ${invoice.invoiceNumber} (${invoice.issuer.name}) · Rs. ${invoice.total.toStringAsFixed(2)}';
    final cleanPhone = normalizePhoneNumber(phoneNumber);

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

    // Direct WhatsApp fallback: Launch directly into WhatsApp chat with target number
    try {
      final waUri = Uri.parse('whatsapp://send?phone=$cleanPhone&text=${Uri.encodeComponent(caption)}');
      if (await canLaunchUrl(waUri)) {
        return await launchUrl(waUri, mode: LaunchMode.externalApplication);
      }
      final webUri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(caption)}');
      return await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('WhatsApp direct launch fallback error: $e');
      return false;
    }
  }

  /// Sends the invoice as a PDF file directly to the provided email address (e.g. paul91810@gmail.com).
  /// Attaches the genuine PDF document, sets the email subject, and formats the body text with invoice details.
  static Future<bool> sendInvoiceEmail({
    required InvoiceDetail invoice,
    required String layout,
    String emailAddress = 'paul91810@gmail.com',
  }) async {
    final pdfBytes = await generateInvoicePdf(invoice: invoice, layout: layout);
    final filename = '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.pdf';
    final file = await savePdfToTempFile(bytes: pdfBytes, filename: filename);
    if (file == null) return false;

    final emailSubject = 'Tax Invoice ${invoice.invoiceNumber} - ${invoice.issuer.name}';
    final emailBody = buildEmailBody(invoice: invoice, layout: layout);

    try {
      final email = Email(
        body: emailBody,
        subject: emailSubject,
        recipients: [emailAddress],
        attachmentPaths: [file.path],
        isHTML: false,
      );
      await FlutterEmailSender.send(email);
      return true;
    } catch (e) {
      debugPrint('FlutterEmailSender error: $e. Falling back to mailto:');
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
  }

  /// Builds a structured, professional email body summarizing the invoice details.
  static String buildEmailBody({
    required InvoiceDetail invoice,
    required String layout,
  }) {
    final dateFormat = DateFormat('dd MMM yyyy');
    final buffer = StringBuffer();
    buffer.writeln('Dear ${invoice.client.clientName},');
    buffer.writeln('');
    buffer.writeln('Thank you for your business. Please find attached your tax invoice in $layout format.');
    buffer.writeln('');
    buffer.writeln('INVOICE DETAILS:');
    buffer.writeln('----------------------------------------');
    buffer.writeln('Invoice No:   ${invoice.invoiceNumber}');
    buffer.writeln('Date:         ${dateFormat.format(invoice.client.invoiceDate)}');
    buffer.writeln('Issuer:       ${invoice.issuer.name} (GSTIN: ${invoice.issuer.gstin})');
    buffer.writeln('Payment:      ${invoice.isPaid ? 'PAID (${invoice.paymentMethod})' : 'PENDING'}');
    buffer.writeln('----------------------------------------');
    buffer.writeln('ITEMS:');
    for (final it in invoice.items) {
      buffer.writeln('• ${it.name} (Qty: ${it.quantity}) - Rs. ${it.amount.toStringAsFixed(2)}');
    }
    buffer.writeln('----------------------------------------');
    buffer.writeln('Subtotal:     Rs. ${invoice.subtotal.toStringAsFixed(2)}');
    if (invoice.discount > 0) {
      buffer.writeln('Discount:     -Rs. ${invoice.discount.toStringAsFixed(2)}');
    }
    if (invoice.gstAmount > 0) {
      buffer.writeln('GST (${invoice.gstPercentage.toStringAsFixed(0)}%):  Rs. ${invoice.gstAmount.toStringAsFixed(2)}');
    }
    buffer.writeln('TOTAL AMOUNT: Rs. ${invoice.total.toStringAsFixed(2)}');
    buffer.writeln('----------------------------------------');
    buffer.writeln('');
    buffer.writeln('For questions or support, contact ${invoice.issuer.name}.');
    buffer.writeln('');
    buffer.writeln('Best regards,');
    buffer.writeln(invoice.issuer.name);
    return buffer.toString();
  }

  /// Downloads/saves the invoice PDF file directly to device phone storage (Downloads or Documents).
  static Future<File?> downloadInvoicePdf({
    required InvoiceDetail invoice,
    required String layout,
  }) async {
    final pdfBytes = await generateInvoicePdf(invoice: invoice, layout: layout);
    final filename = '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.pdf';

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
        dir = await getApplicationDocumentsDirectory();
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

  /// Sends a quick text invoice summary via WhatsApp (wa.me) link if the user prefers text messaging.
  static Future<bool> sendWhatsAppTextMessage({
    required InvoiceDetail invoice,
    required String layout,
    String phoneNumber = '+91 79025 66908',
  }) async {
    final cleanPhone = normalizePhoneNumber(phoneNumber);
    final message = buildWhatsAppMessage(invoice: invoice, layout: layout);
    final uri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}');
    return await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// Shares the invoice as a PDF file across other apps (Email, Drive, etc.).
  static Future<bool> sharePdfDocument({
    required InvoiceDetail invoice,
    required String layout,
    String? subject,
    String? caption,
  }) async {
    final pdfBytes = await generateInvoicePdf(invoice: invoice, layout: layout);
    final filename = '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.pdf';

    final file = await savePdfToTempFile(bytes: pdfBytes, filename: filename);
    if (file == null) return false;

    final shareCaption = caption ??
        'Tax Invoice ${invoice.invoiceNumber} from ${invoice.issuer.name} · Rs. ${invoice.total.toStringAsFixed(2)}';
    final shareSubject = subject ?? 'Invoice ${invoice.invoiceNumber} from ${invoice.issuer.name}';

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

  /// Captures an on-screen widget wrapped in a [RepaintBoundary] identified by [boundaryKey] as a PNG.
  static Future<Uint8List?> captureWidgetToImage(
    GlobalKey boundaryKey, {
    double pixelRatio = 2.5,
  }) async {
    try {
      final boundary = boundaryKey.currentContext?.findRenderObject()
          as RenderRepaintBoundary?;
      if (boundary == null) return null;
      final ui.Image image = await boundary.toImage(pixelRatio: pixelRatio);
      final byteData =
          await image.toByteData(format: ui.ImageByteFormat.png);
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

  /// Generates a high-resolution PNG image of the invoice in the selected layout format.
  static Future<Uint8List> generateInvoiceImageBytes({
    required InvoiceDetail invoice,
    required String layout,
  }) async {
    const double width = 800.0;
    final int itemCount = invoice.items.length;
    final double tableHeight = 60.0 + (itemCount * 38.0);
    final double height = 650.0 + tableHeight;

    final recorder = ui.PictureRecorder();
    final canvas = Canvas(recorder, Rect.fromLTWH(0, 0, width, height));

    final normalizedLayout = layout.toLowerCase();
    if (normalizedLayout.contains('compact')) {
      _drawCompactImage(canvas, invoice, width, height);
    } else if (normalizedLayout.contains('modern')) {
      _drawModernBrandedImage(canvas, invoice, width, height);
    } else {
      _drawClassicImage(canvas, invoice, width, height);
    }

    final picture = recorder.endRecording();
    final img = await picture.toImage(width.toInt(), height.toInt());
    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
    return byteData!.buffer.asUint8List();
  }

  /// Shares the invoice layout as an image directly to the target WhatsApp number (+91 79025 66908).
  /// Sends the layout photo directly to the recipient without opening the general share sheet.
  static Future<bool> shareImageToWhatsApp({
    required InvoiceDetail invoice,
    required String layout,
    String phoneNumber = '+91 79025 66908',
    Uint8List? imageBytes,
  }) async {
    final bytes = imageBytes ??
        await generateInvoiceImageBytes(invoice: invoice, layout: layout);
    final filename =
        '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.png';
    final file = await saveImageToTempFile(bytes: bytes, filename: filename);
    if (file == null) return false;

    final caption =
        'Tax Invoice ${invoice.invoiceNumber} (${invoice.issuer.name}) · Rs. ${invoice.total.toStringAsFixed(2)}';
    final cleanPhone = normalizePhoneNumber(phoneNumber);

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

    // Direct WhatsApp fallback: Launch directly into WhatsApp chat with target number
    try {
      final waUri = Uri.parse('whatsapp://send?phone=$cleanPhone&text=${Uri.encodeComponent(caption)}');
      if (await canLaunchUrl(waUri)) {
        return await launchUrl(waUri, mode: LaunchMode.externalApplication);
      }
      final webUri = Uri.parse('https://wa.me/$cleanPhone?text=${Uri.encodeComponent(caption)}');
      return await launchUrl(webUri, mode: LaunchMode.externalApplication);
    } catch (e) {
      debugPrint('WhatsApp direct image launch fallback error: $e');
      return false;
    }
  }

  /// Shares the invoice layout as an image across other apps (Gallery, Drive, etc.).
  static Future<bool> shareImageDocument({
    required InvoiceDetail invoice,
    required String layout,
    String? subject,
    String? caption,
    Uint8List? imageBytes,
  }) async {
    final bytes = imageBytes ??
        await generateInvoiceImageBytes(invoice: invoice, layout: layout);
    final filename =
        '${invoice.invoiceNumber}_${layout.replaceAll(' ', '_')}.png';
    final file = await saveImageToTempFile(bytes: bytes, filename: filename);
    if (file == null) return false;

    final shareCaption = caption ??
        'Tax Invoice ${invoice.invoiceNumber} from ${invoice.issuer.name} · Rs. ${invoice.total.toStringAsFixed(2)}';
    final shareSubject =
        subject ?? 'Invoice ${invoice.invoiceNumber} from ${invoice.issuer.name}';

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
        fontSize: fontSize,
        fontWeight: fontWeight,
        color: color,
      ),
    );
    final tp = TextPainter(
      text: span,
      textAlign: textAlign,
      textDirection: ui.TextDirection.ltr,
    );
    tp.layout(maxWidth: maxWidth);
    tp.paint(canvas, offset);
  }

  static void _drawClassicImage(
    Canvas canvas,
    InvoiceDetail invoice,
    double width,
    double height,
  ) {
    final dateFormat = DateFormat('dd MMM yyyy');
    const brandBlue = Color(0xFF0F3E99);

    // 1. Background
    canvas.drawRect(Rect.fromLTWH(0, 0, width, height), Paint()..color = const Color(0xFFFFFFFF));
    // Top border
    canvas.drawRect(Rect.fromLTWH(0, 0, width, 10), Paint()..color = brandBlue);

    // 2. Header
    _paintText(canvas, invoice.issuer.name, const Offset(36, 30), fontSize: 24, fontWeight: FontWeight.bold, color: brandBlue);
    _paintText(canvas, 'GSTIN: ${invoice.issuer.gstin}', const Offset(36, 62), fontSize: 12, color: const Color(0xFF475569));
    _paintText(canvas, 'Original for Recipient', const Offset(36, 80), fontSize: 11, color: const Color(0xFF94A3B8));

    _paintText(canvas, 'TAX INVOICE', Offset(width - 236, 30), fontSize: 20, fontWeight: FontWeight.bold, color: brandBlue, textAlign: TextAlign.right, maxWidth: 200);
    _paintText(canvas, 'Invoice: ${invoice.invoiceNumber}', Offset(width - 236, 58), fontSize: 13, fontWeight: FontWeight.w600, textAlign: TextAlign.right, maxWidth: 200);
    _paintText(canvas, 'Date: ${dateFormat.format(invoice.client.invoiceDate)}', Offset(width - 236, 78), fontSize: 12, color: const Color(0xFF64748B), textAlign: TextAlign.right, maxWidth: 200);
    _paintText(canvas, 'Format: Classic', Offset(width - 236, 96), fontSize: 11, color: const Color(0xFF94A3B8), textAlign: TextAlign.right, maxWidth: 200);

    // Divider
    canvas.drawLine(const Offset(36, 122), Offset(width - 36, 122), Paint()..color = brandBlue..strokeWidth = 2);

    // 3. Bill To Box
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(36, 136, width - 72, 64), const Radius.circular(8)),
      Paint()..color = const Color(0xFFF8FAFC),
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(36, 136, width - 72, 64), const Radius.circular(8)),
      Paint()..color = const Color(0xFFE2E8F0)..style = PaintingStyle.stroke..strokeWidth = 1,
    );
    _paintText(canvas, 'BILL TO:', const Offset(50, 146), fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF64748B));
    _paintText(canvas, invoice.client.clientName, const Offset(50, 162), fontSize: 14, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A));
    if (invoice.client.address.isNotEmpty) {
      _paintText(canvas, invoice.client.address, const Offset(50, 180), fontSize: 11, color: const Color(0xFF64748B));
    }
    _paintText(
      canvas,
      invoice.isPaid ? 'PAID (${invoice.paymentMethod})' : 'PENDING',
      Offset(width - 200, 158),
      fontSize: 12,
      fontWeight: FontWeight.bold,
      color: invoice.isPaid ? const Color(0xFF16A34A) : const Color(0xFFD97706),
      textAlign: TextAlign.right,
      maxWidth: 150,
    );

    // 4. Table Header
    double y = 216;
    canvas.drawRect(Rect.fromLTWH(36, y, width - 72, 34), Paint()..color = brandBlue);
    _paintText(canvas, '#', const Offset(48, 226), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));
    _paintText(canvas, 'Item Description', const Offset(90, 226), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));
    _paintText(canvas, 'Qty', const Offset(460, 226), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));
    _paintText(canvas, 'Rate', const Offset(560, 226), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));
    _paintText(canvas, 'Amount', const Offset(680, 226), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));

    // Rows
    y += 34;
    for (int i = 0; i < invoice.items.length; i++) {
      final it = invoice.items[i];
      final isEven = i % 2 == 0;
      if (!isEven) {
        canvas.drawRect(Rect.fromLTWH(36, y, width - 72, 34), Paint()..color = const Color(0xFFF8FAFC));
      }
      canvas.drawLine(Offset(36, y + 34), Offset(width - 36, y + 34), Paint()..color = const Color(0xFFE2E8F0)..strokeWidth = 1);

      _paintText(canvas, '${i + 1}', Offset(50, y + 10), fontSize: 11, color: const Color(0xFF334155));
      _paintText(canvas, it.name, Offset(90, y + 10), fontSize: 11, fontWeight: FontWeight.w500, color: const Color(0xFF0F172A), maxWidth: 350);
      _paintText(canvas, '${it.quantity}', Offset(465, y + 10), fontSize: 11, color: const Color(0xFF334155));
      _paintText(canvas, 'Rs. ${it.rate.toStringAsFixed(2)}', Offset(550, y + 10), fontSize: 11, color: const Color(0xFF334155));
      _paintText(canvas, 'Rs. ${it.amount.toStringAsFixed(2)}', Offset(670, y + 10), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF0F172A));

      y += 34;
    }

    // 5. Summary / Totals
    y += 24;
    // Notes on Left
    _paintText(canvas, 'Notes & Terms:', Offset(36, y), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFF334155));
    _paintText(canvas, invoice.note.isNotEmpty ? invoice.note : 'Thank you for your business.', Offset(36, y + 18), fontSize: 10, color: const Color(0xFF64748B), maxWidth: 320);
    _paintText(canvas, 'Authorized Signatory', Offset(36, y + 60), fontSize: 10, color: const Color(0xFF94A3B8));
    canvas.drawLine(Offset(36, y + 80), Offset(180, y + 80), Paint()..color = const Color(0xFFCBD5E1));
    _paintText(canvas, invoice.issuer.name, Offset(36, y + 85), fontSize: 10, fontWeight: FontWeight.bold, color: const Color(0xFF334155));

    // Totals card on Right
    final totalsRect = Rect.fromLTWH(width - 340, y, 304, 110);
    canvas.drawRRect(RRect.fromRectAndRadius(totalsRect, const Radius.circular(8)), Paint()..color = const Color(0xFFF8FAFC));
    canvas.drawRRect(RRect.fromRectAndRadius(totalsRect, const Radius.circular(8)), Paint()..color = const Color(0xFFCBD5E1)..style = PaintingStyle.stroke..strokeWidth = 1);

    _paintText(canvas, 'Subtotal', Offset(width - 324, y + 12), fontSize: 11, color: const Color(0xFF64748B));
    _paintText(canvas, 'Rs. ${invoice.subtotal.toStringAsFixed(2)}', Offset(width - 150, y + 12), fontSize: 11, textAlign: TextAlign.right, maxWidth: 100);

    _paintText(canvas, 'GST (${invoice.gstPercentage.toStringAsFixed(0)}%)', Offset(width - 324, y + 34), fontSize: 11, color: const Color(0xFF64748B));
    _paintText(canvas, 'Rs. ${invoice.gstAmount.toStringAsFixed(2)}', Offset(width - 150, y + 34), fontSize: 11, textAlign: TextAlign.right, maxWidth: 100);

    canvas.drawLine(Offset(width - 324, y + 58), Offset(width - 50, y + 58), Paint()..color = const Color(0xFFCBD5E1));

    _paintText(canvas, 'Grand Total:', Offset(width - 324, y + 68), fontSize: 13, fontWeight: FontWeight.bold, color: brandBlue);
    _paintText(canvas, 'Rs. ${invoice.total.toStringAsFixed(2)}', Offset(width - 170, y + 68), fontSize: 16, fontWeight: FontWeight.bold, color: brandBlue, textAlign: TextAlign.right, maxWidth: 120);
  }

  static void _drawCompactImage(
    Canvas canvas,
    InvoiceDetail invoice,
    double width,
    double height,
  ) {
    final dateFormat = DateFormat('dd/MM/yyyy');
    canvas.drawRect(Rect.fromLTWH(0, 0, width, height), Paint()..color = const Color(0xFFFFFFFF));

    // Grey top bar
    canvas.drawRect(Rect.fromLTWH(20, 20, width - 40, 56), Paint()..color = const Color(0xFFF1F5F9));
    _paintText(canvas, invoice.issuer.name, const Offset(36, 30), fontSize: 16, fontWeight: FontWeight.bold);
    _paintText(canvas, 'GST: ${invoice.issuer.gstin} | Compact Receipt', const Offset(36, 52), fontSize: 10, color: const Color(0xFF64748B));

    _paintText(canvas, invoice.invoiceNumber, Offset(width - 200, 30), fontSize: 13, fontWeight: FontWeight.bold, textAlign: TextAlign.right, maxWidth: 150);
    _paintText(canvas, 'Date: ${dateFormat.format(invoice.client.invoiceDate)}', Offset(width - 200, 52), fontSize: 10, color: const Color(0xFF64748B), textAlign: TextAlign.right, maxWidth: 150);

    // Client line
    double y = 88;
    _paintText(canvas, 'Customer: ${invoice.client.clientName}', Offset(24, y), fontSize: 11, fontWeight: FontWeight.bold);
    _paintText(canvas, 'Status: ${invoice.isPaid ? 'PAID (${invoice.paymentMethod})' : 'PENDING'}', Offset(width - 200, y), fontSize: 10, fontWeight: FontWeight.bold, color: invoice.isPaid ? const Color(0xFF16A34A) : const Color(0xFFD97706), textAlign: TextAlign.right, maxWidth: 170);

    // Compact table
    y += 24;
    canvas.drawRect(Rect.fromLTWH(20, y, width - 40, 28), Paint()..color = const Color(0xFFE2E8F0));
    _paintText(canvas, 'Item', Offset(30, y + 7), fontSize: 10, fontWeight: FontWeight.bold);
    _paintText(canvas, 'Qty', Offset(460, y + 7), fontSize: 10, fontWeight: FontWeight.bold);
    _paintText(canvas, 'Rate', Offset(560, y + 7), fontSize: 10, fontWeight: FontWeight.bold);
    _paintText(canvas, 'Total', Offset(680, y + 7), fontSize: 10, fontWeight: FontWeight.bold);

    y += 28;
    for (int i = 0; i < invoice.items.length; i++) {
      final it = invoice.items[i];
      canvas.drawLine(Offset(20, y + 26), Offset(width - 20, y + 26), Paint()..color = const Color(0xFFF1F5F9));
      _paintText(canvas, it.name, Offset(30, y + 6), fontSize: 10, maxWidth: 400);
      _paintText(canvas, '${it.quantity}', Offset(465, y + 6), fontSize: 10);
      _paintText(canvas, 'Rs. ${it.rate.toStringAsFixed(2)}', Offset(550, y + 6), fontSize: 10);
      _paintText(canvas, 'Rs. ${it.amount.toStringAsFixed(2)}', Offset(670, y + 6), fontSize: 10, fontWeight: FontWeight.bold);
      y += 26;
    }

    // Totals card
    y += 16;
    final cardRect = Rect.fromLTWH(width - 280, y, 260, 90);
    canvas.drawRect(cardRect, Paint()..color = const Color(0xFFF8FAFC));
    canvas.drawRect(cardRect, Paint()..color = const Color(0xFFCBD5E1)..style = PaintingStyle.stroke);

    _paintText(canvas, 'Subtotal', Offset(width - 268, y + 10), fontSize: 10, color: const Color(0xFF64748B));
    _paintText(canvas, 'Rs. ${invoice.subtotal.toStringAsFixed(2)}', Offset(width - 120, y + 10), fontSize: 10, textAlign: TextAlign.right, maxWidth: 100);

    _paintText(canvas, 'GST (${invoice.gstPercentage.toStringAsFixed(0)}%)', Offset(width - 268, y + 28), fontSize: 10, color: const Color(0xFF64748B));
    _paintText(canvas, 'Rs. ${invoice.gstAmount.toStringAsFixed(2)}', Offset(width - 120, y + 28), fontSize: 10, textAlign: TextAlign.right, maxWidth: 100);

    canvas.drawLine(Offset(width - 268, y + 48), Offset(width - 32, y + 48), Paint()..color = const Color(0xFFCBD5E1));

    _paintText(canvas, 'NET PAYABLE', Offset(width - 268, y + 58), fontSize: 12, fontWeight: FontWeight.bold);
    _paintText(canvas, 'Rs. ${invoice.total.toStringAsFixed(2)}', Offset(width - 150, y + 58), fontSize: 14, fontWeight: FontWeight.bold, textAlign: TextAlign.right, maxWidth: 130);
  }

  static void _drawModernBrandedImage(
    Canvas canvas,
    InvoiceDetail invoice,
    double width,
    double height,
  ) {
    final dateFormat = DateFormat('MMMM dd, yyyy');
    const brandBlue = Color(0xFF0F3E99);
    canvas.drawRect(Rect.fromLTWH(0, 0, width, height), Paint()..color = const Color(0xFFFFFFFF));

    // Top banner
    canvas.drawRect(Rect.fromLTWH(0, 0, width, 130), Paint()..color = brandBlue);

    _paintText(canvas, invoice.issuer.name, const Offset(36, 28), fontSize: 26, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));
    _paintText(canvas, 'GSTIN: ${invoice.issuer.gstin}', const Offset(36, 64), fontSize: 11, color: const Color(0xFFCBD5E1));

    // Pill badge: MODERN BRANDED TEMPLATE
    canvas.drawRRect(RRect.fromRectAndRadius(const Rect.fromLTWH(36, 86, 175, 22), const Radius.circular(4)), Paint()..color = const Color(0xFFFFFFFF));
    _paintText(canvas, 'MODERN BRANDED TEMPLATE', const Offset(42, 91), fontSize: 9.5, fontWeight: FontWeight.bold, color: brandBlue);

    _paintText(canvas, 'INVOICE', Offset(width - 236, 24), fontSize: 22, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF), textAlign: TextAlign.right, maxWidth: 200);
    _paintText(canvas, invoice.invoiceNumber, Offset(width - 236, 52), fontSize: 13, fontWeight: FontWeight.w600, color: const Color(0xFFFFFFFF), textAlign: TextAlign.right, maxWidth: 200);
    if (invoice.orderNumber != null && invoice.orderNumber!.trim().isNotEmpty) {
      _paintText(canvas, 'Order: ${invoice.orderNumber!}', Offset(width - 236, 70), fontSize: 10, color: const Color(0xFFE2E8F0), textAlign: TextAlign.right, maxWidth: 200);
    }
    _paintText(canvas, dateFormat.format(invoice.client.invoiceDate), Offset(width - 236, 86), fontSize: 11, color: const Color(0xFFCBD5E1), textAlign: TextAlign.right, maxWidth: 200);

    // Billed to
    double y = 150;
    _paintText(canvas, 'BILLED TO', Offset(36, y), fontSize: 10, fontWeight: FontWeight.bold, color: brandBlue);
    _paintText(canvas, invoice.client.clientName, Offset(36, y + 16), fontSize: 14, fontWeight: FontWeight.bold);
    double clientOffset = y + 34;
    if (invoice.client.businessName != null && invoice.client.businessName!.trim().isNotEmpty) {
      _paintText(canvas, invoice.client.businessName!, Offset(36, clientOffset), fontSize: 11, fontWeight: FontWeight.w600, color: const Color(0xFF334155));
      clientOffset += 16;
    }
    if (invoice.client.address.isNotEmpty) {
      _paintText(canvas, invoice.client.address, Offset(36, clientOffset), fontSize: 11, color: const Color(0xFF64748B));
      clientOffset += 16;
    }
    if (invoice.client.phone != null && invoice.client.phone!.trim().isNotEmpty) {
      _paintText(canvas, 'Mobile: ${invoice.client.phone!}', Offset(36, clientOffset), fontSize: 10.5, color: const Color(0xFF64748B));
    }

    // Payment status badge
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(width - 210, y + 10, 174, 28), const Radius.circular(6)),
      Paint()..color = invoice.isPaid ? const Color(0xFFDCFCE7) : const Color(0xFFFEF3C7),
    );
    _paintText(
      canvas,
      invoice.isPaid ? 'PAID VIA ${invoice.paymentMethod}' : 'PENDING PAYMENT',
      Offset(width - 200, y + 17),
      fontSize: 10,
      fontWeight: FontWeight.bold,
      color: invoice.isPaid ? const Color(0xFF166534) : const Color(0xFFB45309),
    );

    // Table
    y += 70;
    canvas.drawRect(Rect.fromLTWH(36, y, width - 72, 34), Paint()..color = brandBlue);
    _paintText(canvas, '#', Offset(48, y + 10), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));
    _paintText(canvas, 'DESCRIPTION', Offset(90, y + 10), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));
    _paintText(canvas, 'QTY', Offset(460, y + 10), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));
    _paintText(canvas, 'UNIT PRICE', Offset(550, y + 10), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));
    _paintText(canvas, 'TOTAL', Offset(680, y + 10), fontSize: 11, fontWeight: FontWeight.bold, color: const Color(0xFFFFFFFF));

    y += 34;
    for (int i = 0; i < invoice.items.length; i++) {
      final it = invoice.items[i];
      if (i % 2 == 1) {
        canvas.drawRect(Rect.fromLTWH(36, y, width - 72, 32), Paint()..color = const Color(0xFFF8FAFC));
      }
      canvas.drawLine(Offset(36, y + 32), Offset(width - 36, y + 32), Paint()..color = const Color(0xFFE2E8F0));
      _paintText(canvas, '${i + 1}', Offset(50, y + 8), fontSize: 11);
      _paintText(canvas, it.name, Offset(90, y + 8), fontSize: 11, fontWeight: FontWeight.w500, maxWidth: 350);
      _paintText(canvas, '${it.quantity}', Offset(465, y + 8), fontSize: 11);
      _paintText(canvas, 'Rs. ${it.rate.toStringAsFixed(2)}', Offset(550, y + 8), fontSize: 11);
      _paintText(canvas, 'Rs. ${it.amount.toStringAsFixed(2)}', Offset(670, y + 8), fontSize: 11, fontWeight: FontWeight.bold);
      y += 32;
    }

    // Bottom cards
    y += 20;
    // Verified by BillX card on left
    final leftRect = Rect.fromLTWH(36, y, 320, 85);
    canvas.drawRRect(RRect.fromRectAndRadius(leftRect, const Radius.circular(8)), Paint()..color = const Color(0xFFF1F5F9));
    _paintText(canvas, 'Instant Digital Receipt', Offset(50, y + 14), fontSize: 12, fontWeight: FontWeight.bold, color: brandBlue);
    _paintText(canvas, 'Verified by BillX Point-of-Sale.\nThank you for choosing ${invoice.issuer.name}.', Offset(50, y + 36), fontSize: 10, color: const Color(0xFF475569), maxWidth: 290);

    // Amount Paid card on right
    final rightRect = Rect.fromLTWH(width - 340, y, 304, 110);
    canvas.drawRRect(RRect.fromRectAndRadius(rightRect, const Radius.circular(8)), Paint()..color = const Color(0xFFEFF6FF));
    canvas.drawRRect(RRect.fromRectAndRadius(rightRect, const Radius.circular(8)), Paint()..color = brandBlue..style = PaintingStyle.stroke..strokeWidth = 1.5);

    _paintText(canvas, 'Subtotal', Offset(width - 324, y + 12), fontSize: 11, color: const Color(0xFF64748B));
    _paintText(canvas, 'Rs. ${invoice.subtotal.toStringAsFixed(2)}', Offset(width - 150, y + 12), fontSize: 11, textAlign: TextAlign.right, maxWidth: 100);

    _paintText(canvas, 'GST (${invoice.gstPercentage.toStringAsFixed(0)}%)', Offset(width - 324, y + 34), fontSize: 11, color: const Color(0xFF64748B));
    _paintText(canvas, 'Rs. ${invoice.gstAmount.toStringAsFixed(2)}', Offset(width - 150, y + 34), fontSize: 11, textAlign: TextAlign.right, maxWidth: 100);

    canvas.drawLine(Offset(width - 324, y + 58), Offset(width - 50, y + 58), Paint()..color = brandBlue);

    _paintText(canvas, 'AMOUNT PAID:', Offset(width - 324, y + 68), fontSize: 12, fontWeight: FontWeight.bold, color: brandBlue);
    _paintText(canvas, 'Rs. ${invoice.total.toStringAsFixed(2)}', Offset(width - 170, y + 68), fontSize: 16, fontWeight: FontWeight.bold, color: brandBlue, textAlign: TextAlign.right, maxWidth: 120);
  }
}
