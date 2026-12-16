import '../../../../core/database/app_database_models.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../entities/product_batch_item.dart';
import '../entities/product_item.dart';
import '../entities/products_summary.dart';
import '../entities/stock_movement_item.dart';
import '../services/barcode_validator.dart';

/// Abstract repository contract for Products catalogue operations.
/// Follows Dependency Inversion Principle (DIP).
abstract class ProductsRepository {
  Future<List<ProductItem>> getProducts({
    BusinessType? businessType,
    String? category,
  });
  Future<ProductsSummary> getProductsSummary({
    BusinessType? businessType,
    String? category,
  });
  Future<void> deleteProduct(String productId);
  Future<void> addProduct(
    ProductItem product, {
    String? initialBatchNumber,
    DateTime? initialExpiryDate,
    DateTime? initialManufacturedDate,
  });
  Future<void> updateProduct(ProductItem product);
  Future<ProductItem> adjustStock({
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
  });
  Future<List<StockMovementItem>> getStockMovements(String productId);
  Future<List<ProductBatchItem>> getBatchesForProduct(String productId);
  Future<void> deleteProductBatch(String batchId);
  Future<int> commitCycleCount(List<CycleCountItemInput> items);
  Future<ProductItem?> findActiveByBarcode(
    String barcode, {
    String? excludeProductId,
  });
  Future<GeneratedBarcode> generateBarcode({
    required BarcodeSettings settings,
    BarcodeType? typeOverride,
    String? excludeProductId,
  });
  Future<BulkBarcodeGenerationResult> generateMissingBarcodes({
    required BarcodeSettings settings,
    Set<String>? targetProductIds,
  });
}
