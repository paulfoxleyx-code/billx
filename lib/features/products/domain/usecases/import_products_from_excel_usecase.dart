import 'dart:typed_data';

import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/utils/uuid_generator.dart';
import '../../data/datasources/product_import_history_store.dart';
import '../../data/models/product_item_model.dart';
import '../entities/product_excel_import.dart';
import '../entities/product_item.dart';
import '../repositories/products_repository.dart';

/// Persists validated spreadsheet rows into [ProductsRepository] and stores
/// the uploaded Excel file alongside an undoable [ProductImportBatch] in
/// [ProductImportHistoryStore].
class ImportProductsFromExcelUseCase {
  final ProductsRepository repository;
  final ProductImportHistoryStore historyStore;

  const ImportProductsFromExcelUseCase({
    required this.repository,
    required this.historyStore,
  });

  Future<ProductImportResult> call({
    required String fileName,
    required String sheetName,
    required List<ParsedProductImportRow> rows,
    required bool isService,
    Uint8List? fileBytes,
  }) async {
    final createdIds = <String>[];
    final updatedSnapshots = <ProductImportRollbackSnapshot>[];
    final importedCategories = <String>[];
    final seenCatsLower = <String>{};
    var skippedDuplicates = 0;
    var skippedInvalid = 0;

    void recordCategory(String rawCategory) {
      final clean = rawCategory.trim();
      if (clean.isEmpty) return;
      final key = clean.toLowerCase();
      if (seenCatsLower.add(key)) {
        importedCategories.add(clean);
      }
    }

    for (final row in rows) {
      switch (row.action) {
        case ProductImportRowAction.invalid:
          skippedInvalid++;
          break;
        case ProductImportRowAction.skipDuplicate:
          skippedDuplicates++;
          break;
        case ProductImportRowAction.add:
          final newId = 'prod_${UuidGenerator.newUuidV4()}';
          final stockInt = isService
              ? 0
              : QuantityFormatter.toLegacyInt(
                  row.stockMilli,
                  minimumOneIfPositive: true,
                );
          final product = ProductItem(
            id: newId,
            name: row.name,
            price: row.price!,
            costPrice: row.costPrice,
            unit: row.unit,
            stockQuantity: stockInt,
            stockMilli: isService ? 0 : row.stockMilli,
            category: row.category,
            gstRate: row.gstRate,
            isService: isService,
            subCategory: row.subCategory,
            mrp: row.mrp,
            description: row.description,
            itemCode: row.itemCode,
            hsnSac: row.hsnSac,
            lowStockThreshold: row.lowStockThreshold,
            shelfLocation: row.shelfLocation,
            barcode: row.barcode,
            barcodeType: row.barcodeType,
          );
          await repository.addProduct(product);
          createdIds.add(newId);
          recordCategory(product.category);
          break;
        case ProductImportRowAction.update:
          final existing = row.matchedExisting;
          if (existing == null) {
            skippedInvalid++;
            break;
          }
          updatedSnapshots.add(
            ProductImportRollbackSnapshot(
              previousProduct: ProductItemModel.fromEntity(existing),
            ),
          );
          final updated = existing.copyWith(
            name: row.name,
            price: row.price!,
            costPrice: row.costPrice ?? existing.costPrice,
            unit: row.unit,
            stockQuantity: isService
                ? existing.stockQuantity
                : QuantityFormatter.toLegacyInt(
                    row.stockMilli,
                    minimumOneIfPositive: true,
                  ),
            stockMilli: isService ? existing.stockMilli : row.stockMilli,
            category: row.category,
            subCategory: row.subCategory ?? existing.subCategory,
            gstRate: row.gstRate,
            mrp: row.mrp ?? existing.mrp,
            description: row.description ?? existing.description,
            itemCode: row.itemCode ?? existing.itemCode,
            hsnSac: row.hsnSac ?? existing.hsnSac,
            lowStockThreshold: row.lowStockThreshold,
            shelfLocation: row.shelfLocation ?? existing.shelfLocation,
            barcode: row.barcode ?? existing.barcode,
            barcodeType: row.barcodeType ?? existing.barcodeType,
          );
          await repository.updateProduct(updated);
          recordCategory(updated.category);
          break;
      }
    }

    ProductImportBatch? batch;
    if (createdIds.isNotEmpty || updatedSnapshots.isNotEmpty) {
      batch = ProductImportBatch(
        batchId: UuidGenerator.newUuidV4(),
        fileName: fileName,
        sheetName: sheetName,
        importedAtUtc: DateTime.now().toUtc(),
        createdProductIds: List.unmodifiable(createdIds),
        updatedSnapshots: List.unmodifiable(updatedSnapshots),
        skippedCount: skippedDuplicates,
        categories: List.unmodifiable(importedCategories),
        fileSizeBytes: fileBytes?.length ?? 0,
        hasStoredFile: fileBytes != null && fileBytes.isNotEmpty,
        isService: isService,
      );
      await historyStore.addBatch(batch, fileBytes: fileBytes);
    }

    return ProductImportResult(
      batch: batch,
      addedCount: createdIds.length,
      updatedCount: updatedSnapshots.length,
      skippedDuplicateCount: skippedDuplicates,
      skippedInvalidCount: skippedInvalid,
    );
  }
}
