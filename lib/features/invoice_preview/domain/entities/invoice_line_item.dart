import 'package:equatable/equatable.dart';

/// Represents a single itemized row on the invoice.
class InvoiceLineItem extends Equatable {
  final String name;
  final int quantity;
  final double rate;
  final double amount;
  final String? hsnSac;
  final double? gstRate;
  final double? taxAmount;

  const InvoiceLineItem({
    required this.name,
    required this.quantity,
    required this.rate,
    required this.amount,
    this.hsnSac,
    this.gstRate,
    this.taxAmount,
  });

  @override
  List<Object?> get props => [
        name,
        quantity,
        rate,
        amount,
        hsnSac,
        gstRate,
        taxAmount,
      ];
}
