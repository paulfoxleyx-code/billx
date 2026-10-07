import '../../domain/entities/products_summary.dart';

class ProductsSummaryModel extends ProductsSummary {
  const ProductsSummaryModel({
    required super.totalStockValue,
    required super.totalProductsCount,
    required super.categoryCounts,
  });

  factory ProductsSummaryModel.fromJson(Map<String, dynamic> json) {
    return ProductsSummaryModel(
      totalStockValue: (json['totalStockValue'] as num).toDouble(),
      totalProductsCount: json['totalProductsCount'] as int,
      categoryCounts: Map<String, int>.from(json['categoryCounts'] as Map),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'totalStockValue': totalStockValue,
      'totalProductsCount': totalProductsCount,
      'categoryCounts': categoryCounts,
    };
  }
}
