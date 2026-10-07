import '../../domain/entities/sales_metrics.dart';

class SalesMetricsModel extends SalesMetrics {
  const SalesMetricsModel({
    required super.currentMonthTotal,
    required super.previousMonthTotal,
    required super.growthPercentage,
    required super.selectedMonth,
    required super.sparklineTrend,
  });

  factory SalesMetricsModel.fromJson(Map<String, dynamic> json) {
    return SalesMetricsModel(
      currentMonthTotal: (json['currentMonthTotal'] as num).toDouble(),
      previousMonthTotal: (json['previousMonthTotal'] as num).toDouble(),
      growthPercentage: (json['growthPercentage'] as num).toDouble(),
      selectedMonth: json['selectedMonth'] as String,
      sparklineTrend: (json['sparklineTrend'] as List<dynamic>)
          .map((e) => (e as num).toDouble())
          .toList(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currentMonthTotal': currentMonthTotal,
      'previousMonthTotal': previousMonthTotal,
      'growthPercentage': growthPercentage,
      'selectedMonth': selectedMonth,
      'sparklineTrend': sparklineTrend,
    };
  }
}
