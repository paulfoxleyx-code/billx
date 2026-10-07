import '../../domain/entities/parties_summary.dart';

class PartiesSummaryModel extends PartiesSummary {
  const PartiesSummaryModel({
    required super.totalOutstanding,
    required super.unpaidInvoicesCount,
    required super.totalPartiesCount,
  });

  factory PartiesSummaryModel.fromJson(Map<String, dynamic> json) {
    return PartiesSummaryModel(
      totalOutstanding: (json['totalOutstanding'] as num).toDouble(),
      unpaidInvoicesCount: json['unpaidInvoicesCount'] as int,
      totalPartiesCount: json['totalPartiesCount'] as int,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalOutstanding': totalOutstanding,
      'unpaidInvoicesCount': unpaidInvoicesCount,
      'totalPartiesCount': totalPartiesCount,
    };
  }
}
