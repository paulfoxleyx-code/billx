import 'package:drift/drift.dart' as drift;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/money.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/services/barcode_validator.dart';
import '../models/product_item_model.dart';
import '../models/products_summary_model.dart';
import 'products_mock_datasource.dart';

/// Drift SQLite v2-backed [ProductsDataSource] persisting all product, service,
/// pricing (integer minor units), tax, stock threshold, and barcode columns natively.
class ProductsLocalDataSource implements ProductsDataSource {
  final AppDatabase database;
  final SharedPreferences? sharedPreferences;

  const ProductsLocalDataSource({
    required this.database,
    this.sharedPreferences,
  });

  ProductItemModel _rowToModel(ProductEntry row) {
    return ProductItemModel(
      id: row.id,
      name: row.name,
      price: Money.fromMinor(row.priceMinor).majorUnits,
      unit: row.unit,
      stockQuantity: row.stockQuantity,
      category: row.category,
      gstRate: row.gstRate,
      isService: row.isService,
      subCategory: row.subCategory,
      durationMinutes: row.durationMinutes,
      specialist: row.specialist,
      mrp: row.mrpMinor != null ? Money.fromMinor(row.mrpMinor!).majorUnits : null,
      description: row.description,
      itemCode: row.itemCode,
      iconEmoji: row.iconEmoji,
      imagePath: row.imagePath,
      hsnSac: row.hsnSac,
      lowStockThreshold: row.lowStockThreshold,
      archivedAt: row.archivedAt,
      barcode: row.barcode,
      barcodeType: row.barcodeType,
    );
  }

  ProductsCompanion _modelToCompanion(ProductItemModel p) {
    final now = DateTime.now();
    return ProductsCompanion(
      id: drift.Value(p.id),
      name: drift.Value(p.name),
      priceMinor: drift.Value(Money.fromMajor(p.price).minorUnits),
      mrpMinor: drift.Value(
        p.mrp != null ? Money.fromMajor(p.mrp!).minorUnits : null,
      ),
      unit: drift.Value(p.unit),
      stockQuantity: drift.Value(p.stockQuantity),
      category: drift.Value(p.category),
      subCategory: drift.Value(p.subCategory),
      gstRate: drift.Value(p.gstRate),
      itemCode: drift.Value(p.itemCode),
      hsnSac: drift.Value(p.hsnSac),
      isService: drift.Value(p.isService),
      durationMinutes: drift.Value(p.durationMinutes),
      specialist: drift.Value(p.specialist),
      lowStockThreshold: drift.Value(p.lowStockThreshold),
      description: drift.Value(p.description),
      iconEmoji: drift.Value(p.iconEmoji),
      imagePath: drift.Value(p.imagePath),
      archivedAt: drift.Value(p.archivedAt),
      barcode: drift.Value(
        p.barcode != null && p.barcode!.trim().isNotEmpty
            ? p.barcode!.trim()
            : null,
      ),
      barcodeType: drift.Value(
        p.barcode != null && p.barcode!.trim().isNotEmpty
            ? p.barcodeType
            : null,
      ),
      updatedAt: drift.Value(now),
    );
  }

  bool _matchesCategoryFilter(
    ProductItemModel p, {
    BusinessType? businessType,
    String? category,
  }) {
    if (category == null || category.trim().isEmpty || category.trim() == 'All') {
      return true;
    }
    final catKey = category.toLowerCase().trim();
    if (p.category.toLowerCase().trim() == catKey) return true;
    if ((p.subCategory?.toLowerCase().trim() ?? '') == catKey) return true;
    if (businessType == BusinessType.services && p.isService) return true;
    return false;
  }

  @override
  Future<List<ProductItemModel>> getProducts({
    BusinessType? businessType,
    String? category,
  }) async {
    final rows = await database.getAllProducts();
    final models = rows
        .map(_rowToModel)
        .where(
          (p) => _matchesCategoryFilter(
            p,
            businessType: businessType,
            category: category,
          ),
        )
        .toList();
    return List.unmodifiable(models);
  }

  @override
  Future<ProductsSummaryModel> getProductsSummary({
    BusinessType? businessType,
    String? category,
  }) async {
    final items = await getProducts(
      businessType: businessType,
      category: category,
    );
    int totalStockMinor = 0;
    final Map<String, int> counts = {'All': items.length};

    for (final p in items) {
      if (!p.isService && p.stockQuantity > 0) {
        totalStockMinor += Money.fromMajor(p.price).multiply(p.stockQuantity).minorUnits;
      }
      final sub = p.subCategory ?? p.category;
      if (sub.isNotEmpty) {
        counts[sub] = (counts[sub] ?? 0) + 1;
      }
    }

    return ProductsSummaryModel(
      totalStockValue: Money.fromMinor(totalStockMinor).majorUnits,
      totalProductsCount: items.length,
      categoryCounts: counts,
    );
  }

  @override
  Future<void> addProduct(ProductItemModel product) async {
    await database.transaction(() async {
      await _ensureNoActiveDuplicateBarcode(product);
      await database.insertProduct(_modelToCompanion(product));
    });
  }

  @override
  Future<void> updateProduct(ProductItemModel product) async {
    await database.transaction(() async {
      await _ensureNoActiveDuplicateBarcode(product);
      await database.insertProduct(_modelToCompanion(product));
    });
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await database.deleteProductById(productId);
  }

  @override
  Future<ProductItemModel?> findActiveByBarcode(
    String barcode, {
    String? excludeProductId,
  }) async {
    final row = await database.findActiveProductByBarcode(
      barcode,
      excludeProductId: excludeProductId,
    );
    return row != null ? _rowToModel(row) : null;
  }

  @override
  Future<GeneratedBarcode> generateBarcode({
    required BarcodeSettings settings,
    BarcodeType? typeOverride,
    String? excludeProductId,
  }) {
    return database.transaction(
      () => _generateUniqueInTx(
        settings: settings,
        typeOverride: typeOverride,
        excludeProductId: excludeProductId,
      ),
    );
  }

  @override
  Future<BulkBarcodeGenerationResult> generateMissingBarcodes({
    required BarcodeSettings settings,
    Set<String>? targetProductIds,
  }) {
    return database.transaction(() async {
      final activeRows = await database.getAllProducts();
      final updated = <ProductItemModel>[];

      for (final row in activeRows) {
        if (row.isService) continue;
        if (row.barcode != null && row.barcode!.trim().isNotEmpty) continue;
        if (targetProductIds != null && !targetProductIds.contains(row.id)) {
          continue;
        }

        final generated = await _generateUniqueInTx(settings: settings);
        await (database.update(database.products)
              ..where((tbl) => tbl.id.equals(row.id)))
            .write(
          ProductsCompanion(
            barcode: drift.Value(generated.value),
            barcodeType: drift.Value(generated.type.storageKey),
            updatedAt: drift.Value(DateTime.now()),
          ),
        );

        final baseModel = _rowToModel(row);
        updated.add(
          ProductItemModel.fromEntity(
            baseModel.copyWith(
              barcode: generated.value,
              barcodeType: generated.type.storageKey,
            ),
          ),
        );
      }

      return BulkBarcodeGenerationResult(
        updatedCount: updated.length,
        updatedProducts: updated,
      );
    });
  }

  Future<void> _ensureNoActiveDuplicateBarcode(ProductItemModel product) async {
    final code = product.barcode?.trim() ?? '';
    if (code.isEmpty) return;
    final conflict = await database.findActiveProductByBarcode(
      code,
      excludeProductId: product.id,
    );
    if (conflict != null) {
      throw DuplicateBarcodeException(
        barcode: code,
        existingProductId: conflict.id,
        existingProductName: conflict.name,
      );
    }
  }

  Future<GeneratedBarcode> _generateUniqueInTx({
    required BarcodeSettings settings,
    BarcodeType? typeOverride,
    String? excludeProductId,
  }) async {
    final targetType = BarcodeValidator.resolveGeneratableType(
      typeOverride ?? settings.defaultType,
    );
    while (true) {
      final seq = await database.allocateNextSeriesNumber(
        series: 'barcode',
        financialYear: '',
      );
      final candidate = BarcodeValidator.buildGeneratedCode(
        type: targetType,
        code128Prefix: settings.code128Prefix,
        sequence: seq,
      );
      final conflict = await database.findActiveProductByBarcode(
        candidate,
        excludeProductId: excludeProductId,
      );
      if (conflict == null) {
        return GeneratedBarcode(value: candidate, type: targetType);
      }
    }
  }
}
