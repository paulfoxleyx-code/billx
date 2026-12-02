/// Input line item for creating an invoice atomically in a DB transaction.
class BillLineInput {
  final String? productId;
  final String description;
  final String unit;
  final String? hsnSac;
  final int quantity;
  final bool isService;
  final int unitPriceMinor;
  final int discountMinor;
  final double gstRate;
  final int taxAmountMinor;
  final int lineTotalMinor;

  const BillLineInput({
    this.productId,
    required this.description,
    this.unit = 'piece',
    this.hsnSac,
    required this.quantity,
    this.isService = false,
    required this.unitPriceMinor,
    this.discountMinor = 0,
    this.gstRate = 0.0,
    this.taxAmountMinor = 0,
    required this.lineTotalMinor,
  });
}

/// Request payload for atomically persisting a complete bill in one SQLite transaction.
class CreateBillRequest {
  final String? invoiceId;
  final String series;
  final String? invoiceNumber;
  final bool useAtomicSeriesNumber;
  final String? partyId;
  final String clientName;
  final DateTime invoiceDate;
  final DateTime? dueDate;
  final int subtotalMinor;
  final int discountTotalMinor;
  final int taxTotalMinor;
  final int totalMinor;
  final int amountPaidMinor;
  final String currency;
  final String paymentMethod;
  final String? notes;
  final String businessNameSnapshot;
  final String businessTaxIdSnapshot;
  final String businessAddressSnapshot;
  final String businessPhoneSnapshot;
  final String customerNameSnapshot;
  final String customerPhoneSnapshot;
  final String customerAddressSnapshot;
  final String customerTaxIdSnapshot;
  final List<BillLineInput> items;

  const CreateBillRequest({
    this.invoiceId,
    this.series = 'INV',
    this.invoiceNumber,
    this.useAtomicSeriesNumber = true,
    this.partyId,
    required this.clientName,
    required this.invoiceDate,
    this.dueDate,
    required this.subtotalMinor,
    this.discountTotalMinor = 0,
    this.taxTotalMinor = 0,
    required this.totalMinor,
    required this.amountPaidMinor,
    this.currency = 'INR',
    required this.paymentMethod,
    this.notes,
    this.businessNameSnapshot = '',
    this.businessTaxIdSnapshot = '',
    this.businessAddressSnapshot = '',
    this.businessPhoneSnapshot = '',
    this.customerNameSnapshot = '',
    this.customerPhoneSnapshot = '',
    this.customerAddressSnapshot = '',
    this.customerTaxIdSnapshot = '',
    required this.items,
  });
}

/// Line item input for creating a quotation inside a single transaction.
class QuoteLineInput {
  final String? productId;
  final String description;
  final String unit;
  final int quantity;
  final int unitPriceMinor;
  final double gstRate;
  final int lineTotalMinor;

  const QuoteLineInput({
    this.productId,
    required this.description,
    this.unit = 'piece',
    required this.quantity,
    required this.unitPriceMinor,
    this.gstRate = 0.0,
    required this.lineTotalMinor,
  });
}

/// Request payload for persisting a quotation and its items atomically.
class CreateQuoteRequest {
  final String? quoteId;
  final String series;
  final String? quoteNumber;
  final String? partyId;
  final String clientName;
  final DateTime quoteDate;
  final DateTime? validUntil;
  final int subtotalMinor;
  final int discountTotalMinor;
  final int taxTotalMinor;
  final int totalMinor;
  final String currency;
  final String status;
  final String? notes;
  final List<QuoteLineInput> items;

  const CreateQuoteRequest({
    this.quoteId,
    this.series = 'QT',
    this.quoteNumber,
    this.partyId,
    required this.clientName,
    required this.quoteDate,
    this.validUntil,
    required this.subtotalMinor,
    this.discountTotalMinor = 0,
    this.taxTotalMinor = 0,
    required this.totalMinor,
    this.currency = 'INR',
    this.status = 'DRAFT',
    this.notes,
    required this.items,
  });
}
