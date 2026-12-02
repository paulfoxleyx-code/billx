import 'package:equatable/equatable.dart';

/// Domain entity representing the aggregate billing figures and status tallies.
class BillingSummary extends Equatable {
  final double totalAmount;
  final int totalInvoices;
  final String periodLabel;
  final int paidCount;
  final int pendingCount;
  final int partiallyPaidCount;
  final int overdueCount;

  const BillingSummary({
    required this.totalAmount,
    required this.totalInvoices,
    required this.periodLabel,
    required this.paidCount,
    required this.pendingCount,
    this.partiallyPaidCount = 0,
    required this.overdueCount,
  });

  @override
  List<Object?> get props => [
        totalAmount,
        totalInvoices,
        periodLabel,
        paidCount,
        pendingCount,
        partiallyPaidCount,
        overdueCount,
      ];
}
