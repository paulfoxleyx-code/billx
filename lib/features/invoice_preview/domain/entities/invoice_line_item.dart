import 'package:equatable/equatable.dart';
import '../../../../core/utils/quantity_formatter.dart';

/// Represents a single itemized row on the invoice.
class InvoiceLineItem extends Equatable {
  final String name;
  final int quantity;
  final int? quantityMilli;
  final String? unit;
  final double rate;
  final double amount;
  final String? hsnSac;
  final double? gstRate;
  final double? taxAmount;

  const InvoiceLineItem({
    required this.name,
    required this.quantity,
    this.quantityMilli,
    this.unit,
    required this.rate,
    required this.amount,
    this.hsnSac,
    this.gstRate,
    this.taxAmount,
  });

  int get effectiveQuantityMilli =>
      quantityMilli ?? (quantity * QuantityFormatter.scale);

  String get formattedQuantity =>
      QuantityFormatter.formatMilli(effectiveQuantityMilli);

  @override
  List<Object?> get props => [
        name,
        quantity,
        quantityMilli,
        unit,
        rate,
        amount,
        hsnSac,
        gstRate,
        taxAmount,
      ];
}
