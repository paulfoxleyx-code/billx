import 'package:equatable/equatable.dart';

/// Summary metrics entity for Parties (Total outstanding, unpaid invoices count).
class PartiesSummary extends Equatable {
  final double totalOutstanding;
  final int unpaidInvoicesCount;
  final int totalPartiesCount;

  const PartiesSummary({
    required this.totalOutstanding,
    required this.unpaidInvoicesCount,
    required this.totalPartiesCount,
  });

  @override
  List<Object?> get props => [
        totalOutstanding,
        unpaidInvoicesCount,
        totalPartiesCount,
      ];
}
