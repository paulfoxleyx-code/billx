/// Input line item for creating an invoice atomically in a DB transaction.
class BillLineInput {
  final String? productId;
  final String description;
  final String unit;
  final String? hsnSac;
  final int quantity;
  final int? quantityMilli;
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
    this.quantityMilli,
    this.isService = false,
    required this.unitPriceMinor,
    this.discountMinor = 0,
    this.gstRate = 0.0,
    this.taxAmountMinor = 0,
    required this.lineTotalMinor,
  });

  int get effectiveQuantityMilli => quantityMilli ?? (quantity * 1000);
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
  final String? paymentReference;
  final String? paymentNotes;
  final String? notes;
  final String businessNameSnapshot;
  final String businessTaxIdSnapshot;
  final String businessAddressSnapshot;
  final String businessPhoneSnapshot;
  final String customerNameSnapshot;
  final String customerPhoneSnapshot;
  final String customerAddressSnapshot;
  final String customerTaxIdSnapshot;
  final bool blockExpiredBatches;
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
    this.paymentReference,
    this.paymentNotes,
    this.notes,
    this.businessNameSnapshot = '',
    this.businessTaxIdSnapshot = '',
    this.businessAddressSnapshot = '',
    this.businessPhoneSnapshot = '',
    this.customerNameSnapshot = '',
    this.customerPhoneSnapshot = '',
    this.customerAddressSnapshot = '',
    this.customerTaxIdSnapshot = '',
    this.blockExpiredBatches = false,
    required this.items,
  });
}

/// Line item input for creating a quotation inside a single transaction.
class QuoteLineInput {
  final String? productId;
  final String description;
  final String unit;
  final int quantity;
  final int? quantityMilli;
  final int unitPriceMinor;
  final double gstRate;
  final int lineTotalMinor;

  const QuoteLineInput({
    this.productId,
    required this.description,
    this.unit = 'piece',
    required this.quantity,
    this.quantityMilli,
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

/// Thrown when a sale or manual stock deduction exceeds available stock.
class InsufficientStockException implements Exception {
  final String productId;
  final String productName;
  final int availableStock;
  final int requestedQuantity;
  final int? availableStockMilli;
  final int? requestedQuantityMilli;

  const InsufficientStockException({
    required this.productId,
    required this.productName,
    required this.availableStock,
    required this.requestedQuantity,
    this.availableStockMilli,
    this.requestedQuantityMilli,
  });

  String _formatMilli(int milli) {
    final whole = milli ~/ 1000;
    final rem = milli % 1000;
    if (rem == 0) return '$whole';
    final frac = rem.toString().padLeft(3, '0').replaceFirst(RegExp(r'0+$'), '');
    return '$whole.$frac';
  }

  String get message {
    final availMilli = availableStockMilli ?? (availableStock * 1000);
    if (availMilli <= 0) {
      return '$productName is out of stock.';
    }
    final availStr = availableStockMilli != null
        ? _formatMilli(availableStockMilli!)
        : '$availableStock';
    final reqStr = requestedQuantityMilli != null
        ? _formatMilli(requestedQuantityMilli!)
        : '$requestedQuantity';
    return 'Only $availStr of $productName available in stock (requested $reqStr).';
  }

  @override
  String toString() => 'InsufficientStockException: $message';
}

/// Thrown when a checkout attempts to consume an expired product batch while
/// expiry enforcement is active.
class ExpiredStockException implements Exception {
  final String productId;
  final String productName;
  final String? batchNumber;
  final DateTime expiryDate;

  const ExpiredStockException({
    required this.productId,
    required this.productName,
    this.batchNumber,
    required this.expiryDate,
  });

  String get message {
    final d =
        '${expiryDate.year.toString().padLeft(4, '0')}-${expiryDate.month.toString().padLeft(2, '0')}-${expiryDate.day.toString().padLeft(2, '0')}';
    final batchLabel =
        (batchNumber != null && batchNumber!.trim().isNotEmpty)
            ? ' (batch ${batchNumber!.trim()})'
            : '';
    return '$productName$batchLabel expired on $d and cannot be sold.';
  }

  @override
  String toString() => 'ExpiredStockException: $message';
}

/// Item entry passed to [AppDatabase.commitCycleCountTransaction].
class CycleCountItemInput {
  final String productId;
  final int countedMilli;
  final String? note;

  const CycleCountItemInput({
    required this.productId,
    required this.countedMilli,
    this.note,
  });
}
