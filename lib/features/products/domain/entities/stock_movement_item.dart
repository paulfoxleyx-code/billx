import 'package:equatable/equatable.dart';
import '../../../../core/utils/quantity_formatter.dart';

/// Immutable audit ledger entry representing a product stock change.
class StockMovementItem extends Equatable {
  final String id;
  final String productId;
  final String? invoiceId;
  final String? invoiceNumber;
  final int delta;
  final int? deltaMilli;
  final String reason;
  final String? reasonCode;
  final int balanceAfter;
  final int? balanceAfterMilli;
  final String? batchId;
  final String? batchNumber;
  final double? unitCost;
  final DateTime createdAt;

  const StockMovementItem({
    required this.id,
    required this.productId,
    this.invoiceId,
    this.invoiceNumber,
    required this.delta,
    this.deltaMilli,
    required this.reason,
    this.reasonCode,
    required this.balanceAfter,
    this.balanceAfterMilli,
    this.batchId,
    this.batchNumber,
    this.unitCost,
    required this.createdAt,
  });

  int get effectiveDeltaMilli => deltaMilli ?? (delta * QuantityFormatter.scale);

  int get effectiveBalanceAfterMilli =>
      balanceAfterMilli ?? (balanceAfter * QuantityFormatter.scale);

  String get formattedDelta {
    final m = effectiveDeltaMilli;
    final prefix = m > 0 ? '+' : '';
    return '$prefix${QuantityFormatter.formatMilli(m)}';
  }

  String get formattedBalanceAfter =>
      QuantityFormatter.formatMilli(effectiveBalanceAfterMilli);

  bool get isShrinkage {
    if (effectiveDeltaMilli >= 0) return false;
    const codes = {
      'EXPIRED',
      'DAMAGED',
      'THEFT_SHRINKAGE',
      'INTERNAL_USE',
      'CYCLE_COUNT',
    };
    return codes.contains((reasonCode ?? '').trim().toUpperCase());
  }

  double? get shrinkageLossValue {
    if (effectiveDeltaMilli >= 0 || unitCost == null) return null;
    return (-effectiveDeltaMilli / QuantityFormatter.scale) * unitCost!;
  }

  @override
  List<Object?> get props => [
        id,
        productId,
        invoiceId,
        invoiceNumber,
        delta,
        deltaMilli,
        reason,
        reasonCode,
        balanceAfter,
        balanceAfterMilli,
        batchId,
        batchNumber,
        unitCost,
        createdAt,
      ];
}
