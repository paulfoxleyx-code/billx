import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/entities/products_summary.dart';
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
  Future<void> addProduct(ProductItem product) {
    return dataSource.addProduct(
      ProductItemModel.fromEntity(product),
    );
  }

  @override
  Future<void> updateProduct(ProductItem product) {
    return dataSource.updateProduct(
      ProductItemModel.fromEntity(product),
    );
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
