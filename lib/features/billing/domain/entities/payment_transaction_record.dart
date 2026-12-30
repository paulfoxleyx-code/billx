import 'package:equatable/equatable.dart';
import '../../../../core/utils/quantity_formatter.dart';

/// Indicates whether a payment happened digitally/online or offline at counter.
enum PaymentChannel {
  online,
  offline;

  String get label {
    switch (this) {
      case PaymentChannel.online:
        return 'Online';
      case PaymentChannel.offline:
        return 'Offline';
    }
  }

  String get detailedLabel {
    switch (this) {
      case PaymentChannel.online:
        return 'Online Payment';
      case PaymentChannel.offline:
        return 'Offline Payment';
    }
  }
}

/// Classifies a stored payment method string into [PaymentChannel.online] or
/// [PaymentChannel.offline].
PaymentChannel classifyPaymentMethod(String rawMethod) {
  final m = rawMethod.toUpperCase().trim();
  if (m.contains('UPI') ||
      m.contains('CARD') ||
      m.contains('ONLINE') ||
      m.contains('NET') ||
      m.contains('BANK') ||
      m.contains('NEFT') ||
      m.contains('IMPS') ||
      m.contains('RTGS') ||
      m.contains('WALLET') ||
      m.contains('QR')) {
    return PaymentChannel.online;
  }
  return PaymentChannel.offline;
}

/// Formats a raw method identifier (e.g. `'UPI'`, `'BANK_TRANSFER'`) for UI.
String formatPaymentMethodLabel(String rawMethod) {
  final m = rawMethod.toUpperCase().trim();
  switch (m) {
    case 'UPI':
      return 'UPI';
    case 'CASH':
      return 'Cash';
    case 'CARD':
      return 'Card';
    case 'BANK_TRANSFER':
    case 'BANK':
      return 'Bank Transfer';
    case 'NETBANKING':
    case 'NET_BANKING':
      return 'NetBanking';
    case 'CHEQUE':
      return 'Cheque';
    case 'WALLET':
      return 'Wallet';
    case 'ONLINE':
      return 'Online';
    case 'OFFLINE':
      return 'Offline';
    case 'CREDIT':
      return 'Credit';
    default:
      final clean = rawMethod.trim();
      if (clean.isEmpty) return 'Cash';
      return clean[0].toUpperCase() + clean.substring(1).toLowerCase();
  }
}

/// Generates collision-resistant, human-trackable Payment Reference IDs:
/// - `PAY-ONL-YYYYMMDD-XXXXXX` for Online payments (UPI, Card, Bank Transfer)
/// - `PAY-OFL-YYYYMMDD-XXXXXX` for Offline payments (Cash, Cheque)
class PaymentReferenceGenerator {
  const PaymentReferenceGenerator._();

  static int _sequence = 0;

  static String normalize(String raw) => raw.trim().toUpperCase();

  static String generate({
    required String method,
    DateTime? paidAt,
  }) {
    final dt = paidAt ?? DateTime.now();
    final channelCode =
        classifyPaymentMethod(method) == PaymentChannel.online ? 'ONL' : 'OFL';
    final datePart =
        '${dt.year.toString().padLeft(4, '0')}'
        '${dt.month.toString().padLeft(2, '0')}'
        '${dt.day.toString().padLeft(2, '0')}';

    _sequence = (_sequence + 1) % 46656; // 36^3
    final micros = DateTime.now().microsecondsSinceEpoch;
    final tokenVal = ((micros & 0xFFFFF) * 17 + _sequence) % 2176782336; // 36^6
    final suffix = tokenVal
        .toRadixString(36)
        .toUpperCase()
        .padLeft(6, '0')
        .substring(0, 6);

    return 'PAY-$channelCode-$datePart-$suffix';
  }

  /// Resolves an explicit reference if provided, otherwise generates a new one.
  static String resolveOrGenerate({
    String? explicitReference,
    required String method,
    DateTime? paidAt,
  }) {
    final clean = (explicitReference ?? '').trim();
    if (clean.isNotEmpty) return clean;
    return generate(method: method, paidAt: paidAt);
  }

  /// Deterministic Reference ID for historical rows saved before reference tracking.
  static String fallbackForLegacyRow({
    required String paymentId,
    required String method,
    required DateTime paidAt,
  }) {
    final channelCode =
        classifyPaymentMethod(method) == PaymentChannel.online ? 'ONL' : 'OFL';
    final datePart =
        '${paidAt.year.toString().padLeft(4, '0')}'
        '${paidAt.month.toString().padLeft(2, '0')}'
        '${paidAt.day.toString().padLeft(2, '0')}';
    final rawAlpha =
        paymentId.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '').toUpperCase();
    final suffix = rawAlpha.padRight(6, '0').substring(0, 6);
    return 'PAY-$channelCode-$datePart-$suffix';
  }
}

/// Snapshot of a single purchased product/service inside a paid invoice.
class PaymentPurchasedItem extends Equatable {
  final String? productId;
  final String productName;
  final String unit;
  final String? hsnSac;
  final int quantity;
  final int? quantityMilli;
  final bool isService;
  final double unitPrice;
  final double gstRate;
  final double discount;
  final double taxAmount;
  final double lineTotal;

  const PaymentPurchasedItem({
    this.productId,
    required this.productName,
    this.unit = 'piece',
    this.hsnSac,
    required this.quantity,
    this.quantityMilli,
    this.isService = false,
    required this.unitPrice,
    this.gstRate = 0.0,
    this.discount = 0.0,
    this.taxAmount = 0.0,
    required this.lineTotal,
  });

  int get effectiveQuantityMilli =>
      quantityMilli ?? (quantity * QuantityFormatter.scale);

  String get formattedQuantity =>
      QuantityFormatter.formatMilli(effectiveQuantityMilli);

  @override
  List<Object?> get props => [
        productId,
        productName,
        unit,
        hsnSac,
        quantity,
        quantityMilli,
        isService,
        unitPrice,
        gstRate,
        discount,
        taxAmount,
        lineTotal,
      ];
}

/// Complete trackable record for a single payment transaction linked via [referenceId]
/// to its invoice, online/offline channel, customer snapshot, and purchased items.
class PaymentTransactionRecord extends Equatable {
  final String id;
  final String referenceId;
  final String invoiceId;
  final String invoiceNumber;
  final String? partyId;
  final String clientName;
  final String customerPhone;
  final String customerAddress;
  final String customerTaxId;
  final double amount;
  final double invoiceTotal;
  final double invoicePaidTotal;
  final double balanceDue;
  final String currency;
  final String method;
  final PaymentChannel channel;
  final DateTime paidAt;
  final String invoiceStatus;
  final String? notes;
  final List<PaymentPurchasedItem> items;
  final int invoicePaymentsCount;

  const PaymentTransactionRecord({
    required this.id,
    required this.referenceId,
    required this.invoiceId,
    required this.invoiceNumber,
    this.partyId,
    required this.clientName,
    this.customerPhone = '',
    this.customerAddress = '',
    this.customerTaxId = '',
    required this.amount,
    required this.invoiceTotal,
    required this.invoicePaidTotal,
    required this.balanceDue,
    this.currency = 'INR',
    required this.method,
    required this.channel,
    required this.paidAt,
    required this.invoiceStatus,
    this.notes,
    this.items = const [],
    this.invoicePaymentsCount = 1,
  });

  String get methodLabel => formatPaymentMethodLabel(method);

  String get itemsSummary {
    if (items.isEmpty) return 'Invoice settlement';
    if (items.length == 1) return items.first.productName;
    final firstTwo = items.take(2).map((i) => i.productName).join(', ');
    if (items.length <= 2) return firstTwo;
    return '$firstTwo +${items.length - 2} more';
  }

  bool matchesQuery(String rawQuery) {
    final q = rawQuery.trim().toLowerCase();
    if (q.isEmpty) return true;
    return referenceId.toLowerCase().contains(q) ||
        invoiceNumber.toLowerCase().contains(q) ||
        clientName.toLowerCase().contains(q) ||
        customerPhone.toLowerCase().contains(q) ||
        methodLabel.toLowerCase().contains(q) ||
        channel.label.toLowerCase().contains(q) ||
        (notes ?? '').toLowerCase().contains(q) ||
        items.any((item) => item.productName.toLowerCase().contains(q));
  }

  @override
  List<Object?> get props => [
        id,
        referenceId,
        invoiceId,
        invoiceNumber,
        partyId,
        clientName,
        customerPhone,
        customerAddress,
        customerTaxId,
        amount,
        invoiceTotal,
        invoicePaidTotal,
        balanceDue,
        currency,
        method,
        channel,
        paidAt,
        invoiceStatus,
        notes,
        items,
        invoicePaymentsCount,
      ];
}
