import '../../../../core/database/app_database_models.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/product_batch_item.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/entities/products_summary.dart';
import '../../domain/entities/stock_movement_item.dart';
import '../../domain/repositories/products_repository.dart';
import '../../domain/services/barcode_validator.dart';
import '../datasources/products_mock_datasource.dart';
import '../models/product_item_model.dart';

class ProductsRepositoryImpl implements ProductsRepository {
  final ProductsDataSource dataSource;

  const ProductsRepositoryImpl({required this.dataSource});

  @override
  Future<List<ProductItem>> getProducts({
    BusinessType? businessType,
    String? category,
  }) {
    return dataSource.getProducts(
      businessType: businessType,
      category: category,
    );
  }

  @override
  Future<ProductsSummary> getProductsSummary({
    BusinessType? businessType,
    String? category,
  }) {
    return dataSource.getProductsSummary(
      businessType: businessType,
      category: category,
    );
  }

  @override
  Future<void> deleteProduct(String productId) {
    return dataSource.deleteProduct(productId);
  }

  @override
  Future<void> addProduct(
    ProductItem product, {
    String? initialBatchNumber,
    DateTime? initialExpiryDate,
    DateTime? initialManufacturedDate,
  }) {
    return dataSource.addProduct(
      ProductItemModel.fromEntity(product),
      initialBatchNumber: initialBatchNumber,
      initialExpiryDate: initialExpiryDate,
      initialManufacturedDate: initialManufacturedDate,
    );
  }

  @override
  Future<void> updateProduct(ProductItem product) {
    return dataSource.updateProduct(
      ProductItemModel.fromEntity(product),
    );
  }

  @override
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
  }) {
    return dataSource.adjustStock(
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

  @override
  Future<List<StockMovementItem>> getStockMovements(String productId) {
    return dataSource.getStockMovements(productId);
  }

  @override
  Future<List<ProductBatchItem>> getBatchesForProduct(String productId) {
    return dataSource.getBatchesForProduct(productId);
  }

  @override
  Future<void> deleteProductBatch(String batchId) {
    return dataSource.deleteProductBatch(batchId);
  }

  @override
  Future<int> commitCycleCount(List<CycleCountItemInput> items) {
    return dataSource.commitCycleCount(items);
  }

  @override
  Future<ProductItem?> findActiveByBarcode(
    String barcode, {
    String? excludeProductId,
  }) {
    return dataSource.findActiveByBarcode(
      barcode,
      excludeProductId: excludeProductId,
    );
  }

  @override
  Future<GeneratedBarcode> generateBarcode({
    required BarcodeSettings settings,
    BarcodeType? typeOverride,
    String? excludeProductId,
  }) {
    return dataSource.generateBarcode(
      settings: settings,
      typeOverride: typeOverride,
      excludeProductId: excludeProductId,
    );
  }

  @override
  Future<BulkBarcodeGenerationResult> generateMissingBarcodes({
    required BarcodeSettings settings,
    Set<String>? targetProductIds,
  }) {
    return dataSource.generateMissingBarcodes(
      settings: settings,
      targetProductIds: targetProductIds,
    );
  }
}
