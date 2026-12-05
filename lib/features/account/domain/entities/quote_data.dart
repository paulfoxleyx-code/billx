import 'package:intl/intl.dart';

/// Single line item inside a Quotation.
class QuotedItem {
  final String name;
  final int quantity;
  final String unit;
  final double unitPrice;

  const QuotedItem({
    required this.name,
    required this.quantity,
    this.unit = 'packs',
    required this.unitPrice,
  });

  double get total => quantity * unitPrice;
  String get detail => '$quantity $unit × ₹${unitPrice.toStringAsFixed(0)}';
  String get formattedTotal => '₹${NumberFormat('#,##,###').format(total.toInt())}';

  QuotedItem copyWith({
    String? name,
    int? quantity,
    String? unit,
    double? unitPrice,
  }) {
    return QuotedItem(
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unit: unit ?? this.unit,
      unitPrice: unitPrice ?? this.unitPrice,
    );
  }
}

/// Representation of a business quotation item in the quote listing.
class QuoteData {
  final String client;
  final String number;
  final String validity;
  final String amount;
  final String status;
  final double totalValue;
  final List<QuotedItem> items;
  final DateTime? validUntilDate;

  const QuoteData({
    required this.client,
    required this.number,
    required this.validity,
    required this.amount,
    required this.status,
    this.totalValue = 0.0,
    this.items = const [],
    this.validUntilDate,
  });

  QuoteData copyWith({
    String? client,
    String? number,
    String? validity,
    String? amount,
    String? status,
    double? totalValue,
    List<QuotedItem>? items,
    DateTime? validUntilDate,
  }) {
    return QuoteData(
      client: client ?? this.client,
      number: number ?? this.number,
      validity: validity ?? this.validity,
      amount: amount ?? this.amount,
      status: status ?? this.status,
      totalValue: totalValue ?? this.totalValue,
      items: items ?? this.items,
      validUntilDate: validUntilDate ?? this.validUntilDate,
    );
  }
}

