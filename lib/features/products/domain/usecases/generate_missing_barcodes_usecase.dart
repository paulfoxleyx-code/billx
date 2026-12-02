import '../../../account/domain/entities/barcode_settings.dart';
import '../repositories/products_repository.dart';
import '../services/barcode_validator.dart';

/// Batch-generates missing barcodes for existing active non-service products
/// atomically in one database transaction.
class GenerateMissingBarcodesUseCase {
  final ProductsRepository repository;

  const GenerateMissingBarcodesUseCase(this.repository);

  Future<BulkBarcodeGenerationResult> call({
    required BarcodeSettings settings,
    Set<String>? targetProductIds,
  }) {
    return repository.generateMissingBarcodes(
      settings: settings,
      targetProductIds: targetProductIds,
    );
  }
}
