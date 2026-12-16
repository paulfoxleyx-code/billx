import 'package:equatable/equatable.dart';
import '../../../../core/utils/quantity_formatter.dart';

/// Represents a tracked batch / lot of a product with optional expiry & cost.
class ProductBatchItem extends Equatable {
  final String id;
  final String productId;
  final String batchNumber;
  final DateTime? expiryDate;
  final DateTime? manufacturedDate;
  final int quantityMilli;
  final double? costPrice;
  final String? notes;
  final DateTime createdAt;

  const ProductBatchItem({
    required this.id,
    required this.productId,
    required this.batchNumber,
    this.expiryDate,
    this.manufacturedDate,
    required this.quantityMilli,
    this.costPrice,
    this.notes,
    required this.createdAt,
  });

  double get quantity => QuantityFormatter.fromMilli(quantityMilli);

  String get formattedQuantity => QuantityFormatter.formatMilli(quantityMilli);

  int? daysUntilExpiry([DateTime? referenceDate]) {
    if (expiryDate == null) return null;
    final ref = referenceDate ?? DateTime.now();
    final expDay = DateTime(expiryDate!.year, expiryDate!.month, expiryDate!.day);
    final refDay = DateTime(ref.year, ref.month, ref.day);
    return expDay.difference(refDay).inDays;
  }

  bool isExpiredAt([DateTime? referenceDate]) {
    final days = daysUntilExpiry(referenceDate);
    return days != null && days < 0;
  }

  bool isExpiringWithinDays(int alertDays, [DateTime? referenceDate]) {
    final days = daysUntilExpiry(referenceDate);
    return days != null && days >= 0 && days <= alertDays;
  }

  @override
  List<Object?> get props => [
        id,
        productId,
        batchNumber,
        expiryDate,
        manufacturedDate,
        quantityMilli,
        costPrice,
        notes,
        createdAt,
      ];
}
