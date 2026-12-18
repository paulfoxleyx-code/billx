import '../../data/datasources/product_import_history_store.dart';
import '../entities/product_excel_import.dart';
import '../repositories/products_repository.dart';
import '../services/barcode_validator.dart';

/// Reverts a previously committed [ProductImportBatch] (e.g. when the user
/// uploaded the wrong Excel file): removes newly created items and restores any
/// updated items back to their pre-import state.
class UndoProductExcelImportUseCase {
  final ProductsRepository repository;
  final ProductImportHistoryStore historyStore;

  const UndoProductExcelImportUseCase({
    required this.repository,
    required this.historyStore,
  });

  Future<({int deletedCount, int restoredCount})> call(
    ProductImportBatch batch,
  ) async {
    var deletedCount = 0;
    for (final productId in batch.createdProductIds) {
      await repository.deleteProduct(productId);
      deletedCount++;
    }

    var restoredCount = 0;
    for (final snapshot in batch.updatedSnapshots) {
      try {
        await repository.updateProduct(snapshot.previousProduct);
      } on DuplicateBarcodeException {
        await repository.updateProduct(
          snapshot.previousProduct.copyWith(clearBarcode: true),
        );
      }
      restoredCount++;
    }

    await historyStore.removeBatch(batch.batchId);
    return (deletedCount: deletedCount, restoredCount: restoredCount);
  }
}
