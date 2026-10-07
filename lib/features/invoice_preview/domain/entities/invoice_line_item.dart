import 'package:equatable/equatable.dart';

/// Represents a single itemized row on the invoice.
class InvoiceLineItem extends Equatable {
  final String name;
  final int quantity;
  final double rate;
  final double amount;

  const InvoiceLineItem({
    required this.name,
    required this.quantity,
    required this.rate,
    required this.amount,
  });

  @override
  List<Object?> get props => [name, quantity, rate, amount];
}
