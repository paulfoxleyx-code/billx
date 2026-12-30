import '../../../../core/database/app_database_models.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/product_batch_item.dart';
import '../../domain/entities/products_summary.dart';
import '../../domain/entities/stock_movement_item.dart';
import '../../domain/services/barcode_validator.dart';
import '../models/product_item_model.dart';
import '../models/products_summary_model.dart';
import 'catalog_json_loader.dart';

abstract class ProductsDataSource {
  Future<List<ProductItemModel>> getProducts({
    BusinessType? businessType,
    String? category,
  });
  Future<ProductsSummaryModel> getProductsSummary({
    BusinessType? businessType,
    String? category,
  });
  Future<void> deleteProduct(String productId);
  Future<void> addProduct(
    ProductItemModel product, {
    String? initialBatchNumber,
    DateTime? initialExpiryDate,
    DateTime? initialManufacturedDate,
  });
  Future<void> updateProduct(ProductItemModel product);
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
  });
  Future<List<StockMovementItem>> getStockMovements(String productId);
  Future<List<ProductBatchItem>> getBatchesForProduct(String productId);
  Future<void> deleteProductBatch(String batchId);
  Future<int> commitCycleCount(List<CycleCountItemInput> items);
  Future<ProductItemModel?> findActiveByBarcode(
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

class ProductsMockDataSource implements ProductsDataSource {
  final List<ProductItemModel> _products;
  final Map<String, List<ProductItemModel>> _categoryProductsMap = {};
  final List<StockMovementItem> _stockMovements = [];
  int _barcodeCounter = 0;
  int _movementCounter = 0;

  ProductsMockDataSource({List<ProductItemModel>? initialProducts})
      : _products = List<ProductItemModel>.from(initialProducts ?? const []);

  @override
  Future<List<ProductItemModel>> getProducts({
    BusinessType? businessType,
    String? category,
  }) async {
    await Future.delayed(const Duration(milliseconds: 50));
    final catKey = category?.trim() ??
        (businessType == BusinessType.services
            ? 'Salon, Spa & Personal Care'
            : 'All');

    if (catKey == 'All') {
      if (!_categoryProductsMap.containsKey('All')) {
        _categoryProductsMap['All'] = List<ProductItemModel>.from(_products);
      }
      return List.unmodifiable(
        _categoryProductsMap['All']!.map(_hydrateProduct),
      );
    }

    if (!_categoryProductsMap.containsKey(catKey)) {
      final loaded = await CatalogJsonLoader.getProducts(
        businessType: businessType,
        category: category,
      );
      _categoryProductsMap[catKey] = List<ProductItemModel>.from(loaded);
    }

    final matchingUserProducts = _products.where((p) {
      if (businessType == BusinessType.services) {
        return p.isService;
      }
      if (businessType == BusinessType.vendor) {
        return !p.isService;
      }
      return p.category.toLowerCase().trim() == catKey.toLowerCase().trim() ||
          (p.subCategory?.toLowerCase().trim() == catKey.toLowerCase().trim());
    }).toList();
    for (final up in matchingUserProducts) {
      if (!_categoryProductsMap[catKey]!.any((p) => p.id == up.id)) {
        _categoryProductsMap[catKey]!.insert(0, up);
      }
    }

    return List.unmodifiable(
      _categoryProductsMap[catKey]!.map(_hydrateProduct),
    );
  }

  @override
  Future<ProductsSummaryModel> getProductsSummary({
    BusinessType? businessType,
    String? category,
  }) async {
    await Future.delayed(const Duration(milliseconds: 50));
    final items = await getProducts(businessType: businessType, category: category);
    final summary = ProductsSummary.fromProducts(items);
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
  Future<void> deleteProduct(String productId) async {
    await Future.delayed(const Duration(milliseconds: 50));
    for (final list in _categoryProductsMap.values) {
      list.removeWhere((p) => p.id == productId);
    }
    _products.removeWhere((p) => p.id == productId);
    _batchesByProduct.remove(productId);
  }

  @override
  Future<void> addProduct(
    ProductItemModel product, {
    String? initialBatchNumber,
    DateTime? initialExpiryDate,
    DateTime? initialManufacturedDate,
  }) async {
    await Future.delayed(const Duration(milliseconds: 50));
    await _ensureNoActiveDuplicateBarcode(product);
    final catKey = product.category.trim();
    if (_categoryProductsMap.containsKey(catKey)) {
      _categoryProductsMap[catKey]!.insert(0, product);
    } else {
      _categoryProductsMap[catKey] = [product];
    }
    if (_categoryProductsMap.containsKey('All') && catKey != 'All') {
      _categoryProductsMap['All']!.insert(0, product);
    }
    _products.insert(0, product);
    final cleanBatchNo = initialBatchNumber?.trim() ?? '';
    if (!product.isService &&
        product.effectiveStockMilli > 0 &&
        (cleanBatchNo.isNotEmpty || initialExpiryDate != null)) {
      _batchCounter++;
      _batchesByProduct.putIfAbsent(product.id, () => []).add(
        ProductBatchItem(
          id: 'batch_$_batchCounter',
          productId: product.id,
          batchNumber: cleanBatchNo.isNotEmpty
              ? cleanBatchNo
              : 'BATCH-${_batchCounter.toString().padLeft(3, '0')}',
          expiryDate: initialExpiryDate,
          manufacturedDate: initialManufacturedDate,
          quantityMilli: product.effectiveStockMilli,
          costPrice: product.costPrice,
          createdAt: DateTime.now(),
        ),
      );
    }
  }

  @override
  Future<void> updateProduct(ProductItemModel product) async {
    await Future.delayed(const Duration(milliseconds: 50));
    await _ensureNoActiveDuplicateBarcode(product);
    final previous = _activeProductsById()[product.id];
    for (final list in _categoryProductsMap.values) {
      final index = list.indexWhere((p) => p.id == product.id);
      if (index != -1) {
        list[index] = product;
      }
    }
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      _products[index] = product;
    }
    if (previous != null &&
        !product.isService &&
        previous.effectiveStockMilli != product.effectiveStockMilli) {
      _movementCounter++;
      final diffMilli =
          product.effectiveStockMilli - previous.effectiveStockMilli;
      _stockMovements.insert(
        0,
        StockMovementItem(
          id: 'mov_$_movementCounter',
          productId: product.id,
          delta: QuantityFormatter.toLegacyInt(diffMilli),
          deltaMilli: diffMilli,
          reason: 'Catalog edit',
          reasonCode: 'CATALOG_EDIT',
          balanceAfter: product.stockQuantity,
          balanceAfterMilli: product.effectiveStockMilli,
          createdAt: DateTime.now(),
        ),
      );
    }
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
    await Future.delayed(const Duration(milliseconds: 50));
    final existing = _activeProductsById()[productId];
    if (existing == null) {
      throw StateError('Product not found: $productId');
    }
    final effectiveDeltaMilli =
        deltaMilli ?? (delta * QuantityFormatter.scale);
    if (effectiveDeltaMilli == 0) {
      return _hydrateProduct(existing);
    }
    final prevMilli = existing.effectiveStockMilli;
    final nextMilli = prevMilli + effectiveDeltaMilli;
    if (!existing.isService && nextMilli < 0) {
      throw InsufficientStockException(
        productId: existing.id,
        productName: existing.name,
        availableStock: existing.stockQuantity,
        requestedQuantity: QuantityFormatter.toLegacyInt(
          -effectiveDeltaMilli,
          minimumOneIfPositive: true,
        ),
        availableStockMilli: prevMilli,
        requestedQuantityMilli: -effectiveDeltaMilli,
      );
    }

    String? affectedBatchId = batchId;
    String? affectedBatchNumber = batchNumber;
    final batches = _batchesByProduct.putIfAbsent(productId, () => []);
    if (!existing.isService) {
      if (effectiveDeltaMilli > 0 &&
          ((batchNumber?.trim().isNotEmpty ?? false) ||
              expiryDate != null ||
              batchId != null)) {
        if (batchId != null) {
          final bIdx = batches.indexWhere((b) => b.id == batchId);
          if (bIdx != -1) {
            final b = batches[bIdx];
            batches[bIdx] = ProductBatchItem(
              id: b.id,
              productId: b.productId,
              batchNumber: b.batchNumber,
              expiryDate: expiryDate ?? b.expiryDate,
              manufacturedDate: manufacturedDate ?? b.manufacturedDate,
              quantityMilli: b.quantityMilli + effectiveDeltaMilli,
              costPrice: unitCost ?? b.costPrice,
              notes: b.notes,
              createdAt: b.createdAt,
            );
            affectedBatchNumber = b.batchNumber;
          }
        } else {
          _batchCounter++;
          final resolvedBatchNo = (batchNumber?.trim().isNotEmpty ?? false)
              ? batchNumber!.trim()
              : 'BATCH-${_batchCounter.toString().padLeft(3, '0')}';
          affectedBatchId = 'batch_$_batchCounter';
          affectedBatchNumber = resolvedBatchNo;
          batches.add(
            ProductBatchItem(
              id: affectedBatchId,
              productId: productId,
              batchNumber: resolvedBatchNo,
              expiryDate: expiryDate,
              manufacturedDate: manufacturedDate,
              quantityMilli: effectiveDeltaMilli,
              costPrice: unitCost ?? existing.costPrice,
              createdAt: DateTime.now(),
            ),
          );
        }
      } else if (effectiveDeltaMilli < 0 && batches.isNotEmpty) {
        var remaining = -effectiveDeltaMilli;
        if (batchId != null) {
          final bIdx = batches.indexWhere((b) => b.id == batchId);
          if (bIdx != -1) {
            final b = batches[bIdx];
            final take = b.quantityMilli < remaining
                ? b.quantityMilli
                : remaining;
            batches[bIdx] = ProductBatchItem(
              id: b.id,
              productId: b.productId,
              batchNumber: b.batchNumber,
              expiryDate: b.expiryDate,
              manufacturedDate: b.manufacturedDate,
              quantityMilli: b.quantityMilli - take,
              costPrice: b.costPrice,
              notes: b.notes,
              createdAt: b.createdAt,
            );
            affectedBatchId = b.id;
            affectedBatchNumber = b.batchNumber;
            remaining -= take;
          }
        }
        if (remaining > 0) {
          batches.sort((a, b) {
            if (a.expiryDate == null && b.expiryDate == null) return 0;
            if (a.expiryDate == null) return 1;
            if (b.expiryDate == null) return -1;
            return a.expiryDate!.compareTo(b.expiryDate!);
          });
          for (var i = 0; i < batches.length && remaining > 0; i++) {
            final b = batches[i];
            if (b.quantityMilli <= 0) continue;
            final take = b.quantityMilli < remaining
                ? b.quantityMilli
                : remaining;
            batches[i] = ProductBatchItem(
              id: b.id,
              productId: b.productId,
              batchNumber: b.batchNumber,
              expiryDate: b.expiryDate,
              manufacturedDate: b.manufacturedDate,
              quantityMilli: b.quantityMilli - take,
              costPrice: b.costPrice,
              notes: b.notes,
              createdAt: b.createdAt,
            );
            affectedBatchId ??= b.id;
            affectedBatchNumber ??= b.batchNumber;
            remaining -= take;
          }
        }
      }
    }

    final nextInt = QuantityFormatter.toLegacyInt(
      nextMilli,
      minimumOneIfPositive: true,
    );
    final updated = _hydrateProduct(
      ProductItemModel.fromEntity(
        existing.copyWith(
          stockQuantity: nextInt,
          stockMilli: nextMilli,
          costPrice: effectiveDeltaMilli > 0 && unitCost != null
              ? unitCost
              : existing.costPrice,
        ),
      ),
    );
    for (final list in _categoryProductsMap.values) {
      final idx = list.indexWhere((p) => p.id == productId);
      if (idx != -1) {
        list[idx] = updated;
      }
    }
    final idx = _products.indexWhere((p) => p.id == productId);
    if (idx != -1) {
      _products[idx] = updated;
    } else {
      _products.insert(0, updated);
    }

    final cleanReason = reason.trim().isEmpty
        ? (effectiveDeltaMilli >= 0 ? 'Stock added' : 'Stock removed')
        : reason.trim();
    final cleanNote = note?.trim() ?? '';
    final combinedReason =
        cleanNote.isEmpty ? cleanReason : '$cleanReason · $cleanNote';

    _movementCounter++;
    _stockMovements.insert(
      0,
      StockMovementItem(
        id: 'mov_$_movementCounter',
        productId: productId,
        delta: QuantityFormatter.toLegacyInt(effectiveDeltaMilli),
        deltaMilli: effectiveDeltaMilli,
        reason: combinedReason,
        reasonCode: reasonCode ??
            (effectiveDeltaMilli >= 0 ? 'PURCHASE_RESTOCK' : 'OTHER'),
        balanceAfter: nextInt,
        balanceAfterMilli: nextMilli,
        batchId: affectedBatchId,
        batchNumber: affectedBatchNumber,
        unitCost: unitCost ?? existing.costPrice,
        createdAt: DateTime.now(),
      ),
    );
    return updated;
  }

  @override
  Future<List<StockMovementItem>> getStockMovements(String productId) async {
    await Future.delayed(const Duration(milliseconds: 20));
    return List.unmodifiable(
      _stockMovements.where((m) => m.productId == productId),
    );
  }

  @override
  Future<List<ProductBatchItem>> getBatchesForProduct(String productId) async {
    await Future.delayed(const Duration(milliseconds: 20));
    final list = _batchesByProduct[productId] ?? const [];
    final copy = List<ProductBatchItem>.from(list)
      ..sort((a, b) {
        if (a.expiryDate == null && b.expiryDate == null) {
          return b.createdAt.compareTo(a.createdAt);
        }
        if (a.expiryDate == null) return 1;
        if (b.expiryDate == null) return -1;
        return a.expiryDate!.compareTo(b.expiryDate!);
      });
    return List.unmodifiable(copy);
  }

  @override
  Future<void> deleteProductBatch(String batchId) async {
    await Future.delayed(const Duration(milliseconds: 20));
    for (final list in _batchesByProduct.values) {
      list.removeWhere((b) => b.id == batchId);
    }
  }

  @override
  Future<int> commitCycleCount(List<CycleCountItemInput> items) async {
    var adjusted = 0;
    for (final item in items) {
      final existing = _activeProductsById()[item.productId];
      if (existing == null || existing.isService) continue;
      final diffMilli = item.countedMilli - existing.effectiveStockMilli;
      if (diffMilli == 0) continue;
      await adjustStock(
        productId: item.productId,
        delta: QuantityFormatter.toLegacyInt(diffMilli),
        deltaMilli: diffMilli,
        reason: 'Physical cycle count',
        reasonCode: 'CYCLE_COUNT',
        note: item.note,
      );
      adjusted++;
    }
    return adjusted;
  }

  final Map<String, List<ProductBatchItem>> _batchesByProduct = {};
  int _batchCounter = 0;

  ProductItemModel _hydrateProduct(ProductItemModel p) {
    final batches = (_batchesByProduct[p.id] ?? const [])
        .where((b) => b.quantityMilli > 0)
        .toList();
    if (batches.isEmpty) {
      return ProductItemModel.fromEntity(
        p.copyWith(
          clearNearestExpiryDate: true,
          activeBatchCount: 0,
          hasExpiredBatch: false,
        ),
      );
    }
    DateTime? nearest;
    var hasExpired = false;
    final now = DateTime.now();
    for (final b in batches) {
      if (b.expiryDate != null) {
        if (nearest == null || b.expiryDate!.isBefore(nearest)) {
          nearest = b.expiryDate;
        }
        if (b.isExpiredAt(now)) {
          hasExpired = true;
        }
      }
    }
    return ProductItemModel.fromEntity(
      p.copyWith(
        nearestExpiryDate: nearest,
        clearNearestExpiryDate: nearest == null,
        activeBatchCount: batches.length,
        hasExpiredBatch: hasExpired,
      ),
    );
  }

  Future<void> _ensureNoActiveDuplicateBarcode(ProductItemModel product) async {
    final code = product.barcode?.trim() ?? '';
    if (code.isEmpty) return;
    final conflict = await findActiveByBarcode(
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

  Map<String, ProductItemModel> _activeProductsById() {
    final byId = <String, ProductItemModel>{};
    for (final p in _products) {
      if (p.archivedAt == null) byId[p.id] = p;
    }
    for (final list in _categoryProductsMap.values) {
      for (final p in list) {
        if (p.archivedAt == null) byId.putIfAbsent(p.id, () => p);
      }
    }
    return byId;
  }

  @override
  Future<ProductItemModel?> findActiveByBarcode(
    String barcode, {
    String? excludeProductId,
  }) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return null;
    for (final p in _activeProductsById().values) {
      if (excludeProductId != null && p.id == excludeProductId) continue;
      if (p.barcode?.trim() == trimmed) {
        return p;
      }
    }
    return null;
  }

  @override
  Future<GeneratedBarcode> generateBarcode({
    required BarcodeSettings settings,
    BarcodeType? typeOverride,
    String? excludeProductId,
  }) async {
    final resolvedType = BarcodeValidator.resolveGeneratableType(
      typeOverride ?? settings.defaultType,
    );
    while (true) {
      _barcodeCounter++;
      final candidate = BarcodeValidator.buildGeneratedCode(
        type: resolvedType,
        code128Prefix: settings.code128Prefix,
        sequence: _barcodeCounter,
      );
      final conflict = await findActiveByBarcode(
        candidate,
        excludeProductId: excludeProductId,
      );
      if (conflict == null) {
        return GeneratedBarcode(value: candidate, type: resolvedType);
      }
    }
  }

  @override
  Future<BulkBarcodeGenerationResult> generateMissingBarcodes({
    required BarcodeSettings settings,
    Set<String>? targetProductIds,
  }) async {
    final active = _activeProductsById().values.toList();
    final updated = <ProductItemModel>[];
    for (final p in active) {
      if (p.isService) continue;
      if (p.barcode != null && p.barcode!.trim().isNotEmpty) continue;
      if (targetProductIds != null && !targetProductIds.contains(p.id)) {
        continue;
      }
      final generated = await generateBarcode(settings: settings);
      final updatedModel = ProductItemModel.fromEntity(
        p.copyWith(
          barcode: generated.value,
          barcodeType: generated.type.storageKey,
        ),
      );
      for (final list in _categoryProductsMap.values) {
        final idx = list.indexWhere((item) => item.id == p.id);
        if (idx != -1) list[idx] = updatedModel;
      }
      final idx = _products.indexWhere((item) => item.id == p.id);
      if (idx != -1) _products[idx] = updatedModel;
      updated.add(updatedModel);
    }
    return BulkBarcodeGenerationResult(
      updatedCount: updated.length,
      updatedProducts: updated,
    );
  }
}
