import 'package:equatable/equatable.dart';

/// Aggregated stock value and count for the catalogue.
class ProductsSummary extends Equatable {
  final double totalStockValue;
  final int totalProductsCount;
  final Map<String, int> categoryCounts; // e.g. {'All': 24, 'Stationery': 12, ...}

  const ProductsSummary({
    required this.totalStockValue,
    required this.totalProductsCount,
    required this.categoryCounts,
  });

  @override
  List<Object?> get props => [
        totalStockValue,
        totalProductsCount,
        categoryCounts,
      ];
}
