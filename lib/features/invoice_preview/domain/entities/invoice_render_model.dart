import 'package:equatable/equatable.dart';
import 'package:intl/intl.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/quantity_formatter.dart';
import 'invoice_detail.dart';

class InvoiceRenderLine extends Equatable {
  final int index;
  final String name;
  final String? hsnSac;
  final int quantity;
  final int? quantityMilli;
  final String? unit;
  final double rate;
  final double amount;
  final String rateFormatted;
  final String amountFormatted;

  const InvoiceRenderLine({
    required this.index,
    required this.name,
    this.hsnSac,
    required this.quantity,
    this.quantityMilli,
    this.unit,
    required this.rate,
    required this.amount,
    required this.rateFormatted,
    required this.amountFormatted,
  });

  String get quantityFormatted =>
      QuantityFormatter.formatMilli(quantityMilli ?? (quantity * 1000));

  String get displayName => (hsnSac != null && hsnSac!.trim().isNotEmpty)
      ? '$name (HSN/SAC: ${hsnSac!.trim()})'
      : name;

  @override
  List<Object?> get props => [
        index,
        name,
        hsnSac,
        quantity,
        quantityMilli,
        unit,
        rate,
        amount,
        rateFormatted,
        amountFormatted,
      ];
}

class InvoiceRenderTaxRow extends Equatable {
  final String label;
  final String amountFormatted;
  final bool isNegative;

  const InvoiceRenderTaxRow({
    required this.label,
    required this.amountFormatted,
    this.isNegative = false,
  });

  @override
  List<Object?> get props => [label, amountFormatted, isNegative];
}

/// Canonical invoice presentation snapshot shared between the PDF renderer
/// and the PNG Canvas image renderer so amounts, currencies, tax rows, and
/// HSN/SAC lines stay strictly identical.
class InvoiceRenderModel extends Equatable {
  final String layout;
  final String documentTitle;
  final String invoiceNumber;
  final String? orderNumber;
  final String dateLongFormatted;
  final String dateShortFormatted;
  final String issuerName;
  final String issuerTaxIdLabel;
  final String issuerTaxId;
  final String? sellerState;
  final String? placeOfSupply;
  final String clientName;
  final String? clientBusinessName;
  final String clientAddress;
  final String? clientPhone;
  final bool isPaid;
  final String paymentMethod;
  final String statusText;
  final String currencyCode;
  final String currencySymbol;
  final String pricingModeNote;
  final List<InvoiceRenderLine> lines;
  final String subtotalFormatted;
  final bool hasDiscount;
  final String discountFormatted;
  final List<InvoiceRenderTaxRow> taxRows;
  final String totalFormatted;
  final String note;

  const InvoiceRenderModel({
    required this.layout,
    required this.documentTitle,
    required this.invoiceNumber,
    this.orderNumber,
    required this.dateLongFormatted,
    required this.dateShortFormatted,
    required this.issuerName,
    required this.issuerTaxIdLabel,
    required this.issuerTaxId,
    this.sellerState,
    this.placeOfSupply,
    required this.clientName,
    this.clientBusinessName,
    required this.clientAddress,
    this.clientPhone,
    required this.isPaid,
    required this.paymentMethod,
    required this.statusText,
    required this.currencyCode,
    required this.currencySymbol,
    required this.pricingModeNote,
    required this.lines,
    required this.subtotalFormatted,
    required this.hasDiscount,
    required this.discountFormatted,
    required this.taxRows,
    required this.totalFormatted,
    required this.note,
  });

  static String formatAmount(double amount, String symbol) =>
      '$symbol${amount.toStringAsFixed(2)}';

  factory InvoiceRenderModel.fromInvoiceDetail(
    InvoiceDetail invoice, {
    required String layout,
  }) {
    final code = invoice.currency.trim().isNotEmpty
        ? invoice.currency.trim().toUpperCase()
        : 'INR';
    final symbol = Money.symbolFor(code);

    final rateLabel = invoice.gstPercentage % 1 == 0
        ? invoice.gstPercentage.toStringAsFixed(0)
        : invoice.gstPercentage.toStringAsFixed(1);

    final lines = <InvoiceRenderLine>[
      for (var i = 0; i < invoice.items.length; i++)
        InvoiceRenderLine(
          index: i + 1,
          name: invoice.items[i].name,
          hsnSac: invoice.items[i].hsnSac,
          quantity: invoice.items[i].quantity,
          quantityMilli: invoice.items[i].quantityMilli,
          unit: invoice.items[i].unit,
          rate: invoice.items[i].rate,
          amount: invoice.items[i].amount,
          rateFormatted: formatAmount(invoice.items[i].rate, symbol),
          amountFormatted: formatAmount(invoice.items[i].amount, symbol),
        ),
    ];

    final taxRows = <InvoiceRenderTaxRow>[];
    if (invoice.cgstAmount > 0 || invoice.sgstAmount > 0) {
      taxRows.add(
        InvoiceRenderTaxRow(
          label: 'CGST',
          amountFormatted: formatAmount(invoice.cgstAmount, symbol),
        ),
      );
      taxRows.add(
        InvoiceRenderTaxRow(
          label: 'SGST',
          amountFormatted: formatAmount(invoice.sgstAmount, symbol),
        ),
      );
    } else if (invoice.igstAmount > 0) {
      taxRows.add(
        InvoiceRenderTaxRow(
          label: 'IGST ($rateLabel%)',
          amountFormatted: formatAmount(invoice.igstAmount, symbol),
        ),
      );
    } else {
      taxRows.add(
        InvoiceRenderTaxRow(
          label: '${invoice.taxLabel} ($rateLabel%)',
          amountFormatted: formatAmount(invoice.gstAmount, symbol),
        ),
      );
    }

    final issuerTaxIdLabel = code == 'AED'
        ? 'TRN'
        : (code == 'SAR' || code == 'GBP')
            ? 'VAT ID'
            : (code == 'INR' ? 'GSTIN' : 'Tax ID');

    return InvoiceRenderModel(
      layout: layout,
      documentTitle: 'TAX INVOICE',
      invoiceNumber: invoice.invoiceNumber,
      orderNumber: invoice.orderNumber,
      dateLongFormatted:
          DateFormat('dd MMM yyyy').format(invoice.client.invoiceDate),
      dateShortFormatted:
          DateFormat('dd/MM/yyyy').format(invoice.client.invoiceDate),
      issuerName: invoice.issuer.name,
      issuerTaxIdLabel: issuerTaxIdLabel,
      issuerTaxId: invoice.issuer.gstin,
      sellerState: invoice.sellerState,
      placeOfSupply: invoice.placeOfSupply,
      clientName: invoice.client.clientName,
      clientBusinessName: invoice.client.businessName,
      clientAddress: invoice.client.address,
      clientPhone: invoice.client.phone,
      isPaid: invoice.isPaid,
      paymentMethod: invoice.paymentMethod,
      statusText:
          invoice.isPaid ? 'PAID (${invoice.paymentMethod})' : 'PENDING',
      currencyCode: code,
      currencySymbol: symbol,
      pricingModeNote: invoice.taxPricingMode == 'inclusive'
          ? 'Tax inclusive pricing'
          : 'Tax exclusive pricing',
      lines: List<InvoiceRenderLine>.unmodifiable(lines),
      subtotalFormatted: formatAmount(invoice.subtotal, symbol),
      hasDiscount: invoice.discount > 0,
      discountFormatted: '-${formatAmount(invoice.discount, symbol)}',
      taxRows: List<InvoiceRenderTaxRow>.unmodifiable(taxRows),
      totalFormatted: formatAmount(invoice.total, symbol),
      note: invoice.note.isNotEmpty
          ? invoice.note
          : 'Thank you for your business.',
    );
  }

  @override
  List<Object?> get props => [
        layout,
        documentTitle,
        invoiceNumber,
        orderNumber,
        dateLongFormatted,
        dateShortFormatted,
        issuerName,
        issuerTaxIdLabel,
        issuerTaxId,
        sellerState,
        placeOfSupply,
        clientName,
        clientBusinessName,
        clientAddress,
        clientPhone,
        isPaid,
        paymentMethod,
        statusText,
        currencyCode,
        currencySymbol,
        pricingModeNote,
        lines,
        subtotalFormatted,
        hasDiscount,
        discountFormatted,
        taxRows,
        totalFormatted,
        note,
      ];
}
