import '../../domain/entities/billing_summary.dart';

class BillingSummaryModel extends BillingSummary {
  const BillingSummaryModel({
    required super.totalAmount,
    required super.totalInvoices,
    required super.periodLabel,
    required super.paidCount,
    required super.pendingCount,
    super.partiallyPaidCount = 0,
    required super.overdueCount,
  });

  factory BillingSummaryModel.fromJson(Map<String, dynamic> json) {
    return BillingSummaryModel(
      totalAmount: (json['totalAmount'] as num).toDouble(),
      totalInvoices: json['totalInvoices'] as int,
      periodLabel: json['periodLabel'] as String,
      paidCount: json['paidCount'] as int,
      pendingCount: json['pendingCount'] as int,
      partiallyPaidCount: json['partiallyPaidCount'] as int? ?? 0,
      overdueCount: json['overdueCount'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalAmount': totalAmount,
      'totalInvoices': totalInvoices,
      'periodLabel': periodLabel,
      'paidCount': paidCount,
      'pendingCount': pendingCount,
      'partiallyPaidCount': partiallyPaidCount,
      'overdueCount': overdueCount,
    };
  }
}
