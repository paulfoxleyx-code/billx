import '../../../account/domain/entities/barcode_settings.dart';
import '../repositories/products_repository.dart';
import '../services/barcode_validator.dart';

/// Allocates the next unused in-house barcode from the persistent `barcode`
/// document series inside a single database transaction.
class GenerateBarcodeUseCase {
  final ProductsRepository repository;

  const GenerateBarcodeUseCase(this.repository);

  Future<GeneratedBarcode> call({
    required BarcodeSettings settings,
    BarcodeType? typeOverride,
    String? excludeProductId,
  }) {
    return repository.generateBarcode(
      settings: settings,
      typeOverride: typeOverride,
      excludeProductId: excludeProductId,
    );
  }
}
