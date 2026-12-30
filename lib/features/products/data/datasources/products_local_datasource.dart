import 'package:drift/drift.dart' as drift;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/money.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/utils/uuid_generator.dart';
import '../../../account/data/datasources/preferences_local_datasource.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/product_batch_item.dart';
import '../../domain/entities/products_summary.dart';
import '../../domain/entities/stock_movement_item.dart';
import '../../domain/services/barcode_validator.dart';
import '../models/product_item_model.dart';
import '../models/products_summary_model.dart';
import 'products_mock_datasource.dart';

/// Drift SQLite v3-backed [ProductsDataSource] persisting all product, service,
/// pricing (integer minor units), cost, milli-unit stock, batches/expiry,
/// tax, stock threshold, and barcode columns natively.
class ProductsLocalDataSource implements ProductsDataSource {
  final AppDatabase database;
  final SharedPreferences? sharedPreferences;

  const ProductsLocalDataSource({
    required this.database,
    this.sharedPreferences,
  });

  ProductBatchItem _batchRowToEntity(ProductBatchEntry row) {
    return ProductBatchItem(
      id: row.id,
      productId: row.productId,
      batchNumber: row.batchNumber,
      expiryDate: row.expiryDate,
      manufacturedDate: row.manufacturedDate,
      quantityMilli: row.quantityMilli,
      costPrice: row.costPriceMinor != null
          ? Money.fromMinor(row.costPriceMinor!).majorUnits
          : null,
      notes: row.notes,
      createdAt: row.createdAt,
    );
  }

  ProductItemModel _rowToModel(
    ProductEntry row, {
    List<ProductBatchEntry> batches = const [],
  }) {
    final activeBatches = batches.where((b) => b.quantityMilli > 0).toList();
    DateTime? nearestExpiry;
    var hasExpired = false;
    final today = DateTime.now();
    for (final b in activeBatches) {
      final exp = b.expiryDate;
      if (exp != null) {
        if (nearestExpiry == null || exp.isBefore(nearestExpiry)) {
          nearestExpiry = exp;
        }
        if (AppDatabase.isExpiryDateExpired(exp, today)) {
          hasExpired = true;
        }
      }
    }
    final resolvedStockMilli = AppDatabase.resolveProductStockMilli(row);
    final resolvedThresholdMilli = AppDatabase.resolveThresholdMilli(row);
    return ProductItemModel(
      id: row.id,
      name: row.name,
      price: Money.fromMinor(row.priceMinor).majorUnits,
      costPrice: row.costPriceMinor != null
          ? Money.fromMinor(row.costPriceMinor!).majorUnits
          : null,
      unit: row.unit,
      stockQuantity: row.stockQuantity,
      stockMilli: resolvedStockMilli,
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
      lowStockThresholdMilli: resolvedThresholdMilli,
      maxStockLevel: row.maxStockLevel,
      shelfLocation: row.shelfLocation,
      nearestExpiryDate: nearestExpiry,
      activeBatchCount: activeBatches.length,
      hasExpiredBatch: hasExpired,
      archivedAt: row.archivedAt,
      barcode: row.barcode,
      barcodeType: row.barcodeType,
    );
  }

  ProductsCompanion _modelToCompanion(ProductItemModel p) {
    final now = DateTime.now();
    final effectiveMilli = p.effectiveStockMilli;
    final effectiveThresholdMilli = p.effectiveLowStockThresholdMilli;
    final cleanShelf = p.shelfLocation?.trim() ?? '';
    return ProductsCompanion(
      id: drift.Value(p.id),
      name: drift.Value(p.name),
      priceMinor: drift.Value(Money.fromMajor(p.price).minorUnits),
      mrpMinor: drift.Value(
        p.mrp != null ? Money.fromMajor(p.mrp!).minorUnits : null,
      ),
      costPriceMinor: drift.Value(
        p.costPrice != null ? Money.fromMajor(p.costPrice!).minorUnits : null,
      ),
      unit: drift.Value(p.unit),
      stockQuantity: drift.Value(
        QuantityFormatter.toLegacyInt(
          effectiveMilli,
          minimumOneIfPositive: true,
        ),
      ),
      stockMilli: drift.Value(effectiveMilli),
      category: drift.Value(p.category),
      subCategory: drift.Value(p.subCategory),
      gstRate: drift.Value(p.gstRate),
      itemCode: drift.Value(p.itemCode),
      hsnSac: drift.Value(p.hsnSac),
      isService: drift.Value(p.isService),
      durationMinutes: drift.Value(p.durationMinutes),
      specialist: drift.Value(p.specialist),
      lowStockThreshold: drift.Value(
        QuantityFormatter.toLegacyInt(effectiveThresholdMilli),
      ),
      lowStockThresholdMilli: drift.Value(effectiveThresholdMilli),
      maxStockLevel: drift.Value(p.maxStockLevel),
      shelfLocation: drift.Value(cleanShelf.isEmpty ? null : cleanShelf),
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
    // Merchant-scoped SQLite rows belong exclusively to this store. When a
    // screen passes the store's onboarding businessType + businessCategory
    // (e.g. 'Grocery & Supermarket' or 'Cosmetics & Beauty Store'), filter by
    // product vs service mode rather than hiding Excel-imported items whose
    // spreadsheet Category column holds aisle names like 'Snacks' or 'Skincare'.
    if (businessType == BusinessType.services) {
      return p.isService;
    }
    if (businessType == BusinessType.vendor) {
      return !p.isService;
    }
    if (category == null || category.trim().isEmpty || category.trim() == 'All') {
      return true;
    }
    final catKey = category.toLowerCase().trim();
    if (p.category.toLowerCase().trim() == catKey) return true;
    if ((p.subCategory?.toLowerCase().trim() ?? '') == catKey) return true;
    return false;
  }

  @override
  Future<List<ProductItemModel>> getProducts({
    BusinessType? businessType,
    String? category,
  }) async {
    final rows = await database.getAllProducts();
    final allBatches = await database.getAllProductBatches();
    final batchesByProduct = <String, List<ProductBatchEntry>>{};
    for (final batch in allBatches) {
      batchesByProduct.putIfAbsent(batch.productId, () => []).add(batch);
    }
    final models = rows
        .map(
          (row) => _rowToModel(
            row,
            batches: batchesByProduct[row.id] ?? const [],
          ),
        )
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
    var alertDays = 15;
    if (sharedPreferences != null) {
      try {
        final prefs =
            await PreferencesLocalDataSourceImpl(sharedPreferences!).getPreferences();
        alertDays = prefs.effectiveInventoryCapabilities.expiryAlertDays;
      } catch (_) {}
    }
    final summary = ProductsSummary.fromProducts(
      items,
      expiryAlertDays: alertDays,
    );
    return ProductsSummaryModel(
      totalStockValue: summary.totalStockValue,
      totalCostValue: summary.totalCostValue,
      costedProductsCount: summary.costedProductsCount,
      totalProductsCount: summary.totalProductsCount,
      expiringSoonCount: summary.expiringSoonCount,
      expiredCount: summary.expiredCount,
      categoryCounts: summary.categoryCounts,
    );
  }

  @override
  Future<void> addProduct(
    ProductItemModel product, {
    String? initialBatchNumber,
    DateTime? initialExpiryDate,
    DateTime? initialManufacturedDate,
  }) async {
    await database.transaction(() async {
      await _ensureNoActiveDuplicateBarcode(product);
      await database.insertProduct(_modelToCompanion(product));
      final cleanBatchNo = initialBatchNumber?.trim() ?? '';
      if (!product.isService &&
          product.effectiveStockMilli > 0 &&
          (cleanBatchNo.isNotEmpty || initialExpiryDate != null)) {
        final now = DateTime.now();
        await database.insertProductBatch(
          ProductBatchesCompanion(
            id: drift.Value(UuidGenerator.newUuidV4()),
            uuid: drift.Value(UuidGenerator.newUuidV4()),
            productId: drift.Value(product.id),
            batchNumber: drift.Value(
              cleanBatchNo.isNotEmpty ? cleanBatchNo : 'OPENING',
            ),
            expiryDate: drift.Value(initialExpiryDate),
            manufacturedDate: drift.Value(initialManufacturedDate),
            quantityMilli: drift.Value(product.effectiveStockMilli),
            costPriceMinor: drift.Value(
              product.costPrice != null
                  ? Money.fromMajor(product.costPrice!).minorUnits
                  : null,
            ),
            createdAt: drift.Value(now),
            updatedAt: drift.Value(now),
          ),
        );
      }
    });
  }

  @override
  Future<void> updateProduct(ProductItemModel product) async {
    await database.transaction(() async {
      await _ensureNoActiveDuplicateBarcode(product);
      final existing = await database.getProductById(product.id);
      await database.insertProduct(_modelToCompanion(product));
      if (existing != null && !product.isService) {
        final prevMilli = AppDatabase.resolveProductStockMilli(existing);
        final nextMilli = product.effectiveStockMilli;
        if (prevMilli != nextMilli) {
          final now = DateTime.now();
          final diffMilli = nextMilli - prevMilli;
          await database.into(database.stockMovements).insert(
                StockMovementsCompanion(
                  id: drift.Value(UuidGenerator.newUuidV4()),
                  productId: drift.Value(product.id),
                  invoiceId: const drift.Value(null),
                  delta: drift.Value(QuantityFormatter.toLegacyInt(diffMilli)),
                  deltaMilli: drift.Value(diffMilli),
                  reason: const drift.Value('Catalog edit'),
                  reasonCode: const drift.Value('CATALOG_EDIT'),
                  balanceAfter: drift.Value(
                    QuantityFormatter.toLegacyInt(
                      nextMilli,
                      minimumOneIfPositive: true,
                    ),
                  ),
                  balanceAfterMilli: drift.Value(nextMilli),
                  uuid: drift.Value(UuidGenerator.newUuidV4()),
                  createdAt: drift.Value(now),
                  updatedAt: drift.Value(now),
                ),
              );
        }
      }
    });
  }

  @override
  Future<ProductItemModel> adjustStock({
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
  }) async {
    final updatedRow = await database.adjustStockTransaction(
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
      unitCostMinor:
          unitCost != null ? Money.fromMajor(unitCost).minorUnits : null,
    );
    final batches = await database.getBatchesForProduct(productId);
    return _rowToModel(updatedRow, batches: batches);
  }

  @override
  Future<List<StockMovementItem>> getStockMovements(String productId) async {
    final details = await database.getStockMovementDetailsForProduct(productId);
    return details
        .map(
          (d) => StockMovementItem(
            id: d.movement.id,
            productId: d.movement.productId,
            invoiceId: d.movement.invoiceId,
            invoiceNumber: d.invoiceNumber,
            delta: d.movement.delta,
            deltaMilli: d.movement.deltaMilli,
            reason: d.movement.reason,
            reasonCode: d.movement.reasonCode,
            balanceAfter: d.movement.balanceAfter,
            balanceAfterMilli: d.movement.balanceAfterMilli,
            batchId: d.movement.batchId,
            batchNumber: d.batchNumber,
            unitCost: d.movement.unitCostMinor != null
                ? Money.fromMinor(d.movement.unitCostMinor!).majorUnits
                : null,
            createdAt: d.movement.createdAt,
          ),
        )
        .toList(growable: false);
  }

  @override
  Future<List<ProductBatchItem>> getBatchesForProduct(String productId) async {
    final rows = await database.getBatchesForProduct(productId);
    return rows.map(_batchRowToEntity).toList(growable: false);
  }

  @override
  Future<void> deleteProductBatch(String batchId) async {
    await database.deleteBatchById(batchId);
  }

  @override
  Future<int> commitCycleCount(List<CycleCountItemInput> items) {
    return database.commitCycleCountTransaction(items);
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
