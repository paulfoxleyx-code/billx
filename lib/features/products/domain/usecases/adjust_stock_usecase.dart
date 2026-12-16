import '../entities/product_item.dart';
import '../repositories/products_repository.dart';

class AdjustStockUseCase {
  final ProductsRepository repository;

  const AdjustStockUseCase(this.repository);

  Future<ProductItem> call({
    required String productId,
    required int delta,
    int? deltaMilli,
    required String reason,
    String? reasonCode,
    String? note,
    String? batchId,
    String? batchNumber,
    DateTime? expiryDate,
    DateTime? manufacturedDate,
    double? unitCost,
  }) {
    return repository.adjustStock(
      productId: productId,
      delta: delta,
      deltaMilli: deltaMilli,
      reason: reason,
      reasonCode: reasonCode,
      note: note,
      batchId: batchId,
      batchNumber: batchNumber,
      expiryDate: expiryDate,
      manufacturedDate: manufacturedDate,
      unitCost: unitCost,
    );
  }
}
