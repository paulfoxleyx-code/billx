import 'package:equatable/equatable.dart';

enum BillPaymentStatus {
  paid,
  pending,
}

/// Domain entity representing a recent billing transaction.
class RecentBill extends Equatable {
  final String id;
  final String clientName;
  final String invoiceNumber;
  final DateTime date;
  final double amount;
  final BillPaymentStatus status;

  const RecentBill({
    required this.id,
    required this.clientName,
    required this.invoiceNumber,
    required this.date,
    required this.amount,
    required this.status,
  });

  @override
  List<Object?> get props => [
        id,
        clientName,
        invoiceNumber,
        date,
        amount,
        status,
      ];
}
