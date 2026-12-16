import '../../domain/entities/products_summary.dart';

class ProductsSummaryModel extends ProductsSummary {
  const ProductsSummaryModel({
    required super.totalStockValue,
    super.totalCostValue = 0.0,
    super.costedProductsCount = 0,
    required super.totalProductsCount,
    super.expiringSoonCount = 0,
    super.expiredCount = 0,
    required super.categoryCounts,
  });

  factory ProductsSummaryModel.fromJson(Map<String, dynamic> json) {
    return ProductsSummaryModel(
      totalStockValue: (json['totalStockValue'] as num).toDouble(),
      totalCostValue: (json['totalCostValue'] as num?)?.toDouble() ?? 0.0,
      costedProductsCount: (json['costedProductsCount'] as num?)?.toInt() ?? 0,
      totalProductsCount: json['totalProductsCount'] as int,
      expiringSoonCount: (json['expiringSoonCount'] as num?)?.toInt() ?? 0,
      expiredCount: (json['expiredCount'] as num?)?.toInt() ?? 0,
      categoryCounts: Map<String, int>.from(json['categoryCounts'] as Map),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalStockValue': totalStockValue,
      'totalCostValue': totalCostValue,
      'costedProductsCount': costedProductsCount,
      'totalProductsCount': totalProductsCount,
      'expiringSoonCount': expiringSoonCount,
      'expiredCount': expiredCount,
      'categoryCounts': categoryCounts,
    };
  }
}
