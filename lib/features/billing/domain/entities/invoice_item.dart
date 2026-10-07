import 'package:equatable/equatable.dart';

enum InvoiceStatus {
  paid,
  pending,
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

  const InvoiceItem({
    required this.id,
    required this.clientName,
    required this.invoiceNumber,
    required this.dateTime,
    required this.amount,
    required this.status,
  });

  @override
  List<Object?> get props => [
        id,
        clientName,
        invoiceNumber,
        dateTime,
        amount,
        status,
      ];
}
