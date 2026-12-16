import 'package:equatable/equatable.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/quantity_formatter.dart';
import 'product_item.dart';

/// Aggregated stock value, cost valuation, and expiry/count metrics for the catalogue.
class ProductsSummary extends Equatable {
  final double totalStockValue;
  final double totalCostValue;
  final int costedProductsCount;
  final int totalProductsCount;
  final int expiringSoonCount;
  final int expiredCount;
  final Map<String, int> categoryCounts; // e.g. {'All': 24, 'Stationery': 12, ...}

  const ProductsSummary({
    required this.totalStockValue,
    this.totalCostValue = 0.0,
    this.costedProductsCount = 0,
    required this.totalProductsCount,
    this.expiringSoonCount = 0,
    this.expiredCount = 0,
    required this.categoryCounts,
  });

  double get estimatedGrossProfit => totalStockValue - totalCostValue;

  double? get estimatedMarginPercent => totalStockValue > 0 && costedProductsCount > 0
      ? ((estimatedGrossProfit / totalStockValue) * 100.0)
      : null;

  factory ProductsSummary.fromProducts(
    List<ProductItem> items, {
    int expiryAlertDays = 15,
  }) {
    var totalStockMinor = 0;
    var totalCostMinor = 0;
    var costedCount = 0;
    var expiringSoon = 0;
    var expired = 0;
    final counts = <String, int>{'All': items.length};
    final now = DateTime.now();

    for (final p in items) {
      if (!p.isService) {
        final stockMilli = p.effectiveStockMilli;
        if (stockMilli > 0) {
          totalStockMinor += QuantityFormatter.computeLineTotalMinor(
            unitPriceMinor: Money.fromMajor(p.price).minorUnits,
            quantityMilli: stockMilli,
          );
          if (p.costPrice != null && p.costPrice! >= 0) {
            totalCostMinor += QuantityFormatter.computeLineTotalMinor(
              unitPriceMinor: Money.fromMajor(p.costPrice!).minorUnits,
              quantityMilli: stockMilli,
            );
          }
        }
        if (p.costPrice != null && p.costPrice! >= 0) {
          costedCount++;
        }
        if (p.isExpiredNearestAt(now)) {
          expired++;
        } else if (p.isExpiringWithinDays(expiryAlertDays, now)) {
          expiringSoon++;
        }
      }
      final sub = p.subCategory ?? p.category;
      if (sub.isNotEmpty) {
        counts[sub] = (counts[sub] ?? 0) + 1;
      }
    }

    return ProductsSummary(
      totalStockValue: Money.fromMinor(totalStockMinor).majorUnits,
      totalCostValue: Money.fromMinor(totalCostMinor).majorUnits,
      costedProductsCount: costedCount,
      totalProductsCount: items.length,
      expiringSoonCount: expiringSoon,
      expiredCount: expired,
      categoryCounts: counts,
    );
  }

  @override
  List<Object?> get props => [
        totalStockValue,
        totalCostValue,
        costedProductsCount,
        totalProductsCount,
        expiringSoonCount,
        expiredCount,
        categoryCounts,
      ];
}
