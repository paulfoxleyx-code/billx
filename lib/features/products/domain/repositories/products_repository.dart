import '../../../account/domain/entities/onboarding_preferences.dart';
import '../entities/product_item.dart';
import '../entities/products_summary.dart';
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
  Future<void> addProduct(ProductItem product);
  Future<void> updateProduct(ProductItem product);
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
