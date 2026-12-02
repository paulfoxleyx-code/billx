import 'package:equatable/equatable.dart';

enum InvoiceStatus {
  paid,
  pending,
  partiallyPaid,
  overdue,
}

enum InvoiceSortOption {
  newest,
  oldest,
  amount,
}

/// Domain entity representing an invoice transaction.
class InvoiceItem extends Equatable {
  final String id;
  final String clientName;
  final String invoiceNumber;
  final DateTime dateTime;
  final double amount;
  final InvoiceStatus status;
  final DateTime? dueDate;
  final double? amountPaid;

  const InvoiceItem({
    required this.id,
    required this.clientName,
    required this.invoiceNumber,
    required this.dateTime,
    required this.amount,
    required this.status,
    this.dueDate,
    this.amountPaid,
  });

  @override
  List<Object?> get props => [
        id,
        clientName,
        invoiceNumber,
        dateTime,
        amount,
        status,
        dueDate,
        amountPaid,
      ];
}
