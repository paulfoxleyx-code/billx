import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../data/datasources/barcode_catalog_datasource.dart';
import '../entities/barcode_lookup_result.dart';
import '../repositories/products_repository.dart';
import '../services/barcode_payload_parser.dart';
import '../services/barcode_validator.dart';

/// Looks up a scanned barcode/QR string across:
/// 1. Local active products inventory ([ProductsRepository.findActiveByBarcode])
/// 2. Structured QR / label payload ([BarcodePayloadParser])
/// 3. Learned history + bundled external JSON + remote GS1 catalog
///    ([BarcodeCatalogDataSource]).
class LookupBarcodeProductUseCase {
  final ProductsRepository repository;
  final BarcodeCatalogDataSource catalogDataSource;

  const LookupBarcodeProductUseCase({
    required this.repository,
    required this.catalogDataSource,
  });

  Future<BarcodeLookupResult> call(
    String rawScannedValue, {
    BarcodeType? preferredType,
    List<String> availableUnits = const [],
  }) async {
    final parsed = BarcodePayloadParser.parseRaw(
      rawScannedValue,
      hintedType: preferredType,
    );
    final code = parsed.barcode.trim();
    if (code.isEmpty) {
      return BarcodeLookupResult(
        barcode: '',
        barcodeType: preferredType ?? BarcodeType.code128,
        source: BarcodeLookupSource.notFound,
      );
    }

    // 1. Check merchant's active SQLite / mock inventory first
    final existing = await repository.findActiveByBarcode(code);
    if (existing != null) {
      final existingType =
          (existing.barcodeType != null && existing.barcodeType!.isNotEmpty)
              ? BarcodeType.fromStorage(existing.barcodeType)
              : BarcodeValidator.detectType(code);
      return BarcodeLookupResult(
        barcode: code,
        barcodeType: existingType,
        source: BarcodeLookupSource.localInventory,
        existingProduct: existing,
        suggestedName: existing.name,
        suggestedUnit: BarcodePayloadParser.normalizeUnit(
              existing.unit,
              availableUnits: availableUnits,
            ) ??
            existing.unit,
        suggestedPrice: existing.price,
        suggestedMrp: existing.mrp,
        suggestedGstRate: existing.gstRate,
        suggestedHsnSac: existing.hsnSac,
        suggestedSubCategory: existing.subCategory,
      );
    }

    // 2. If structured QR/label carried explicit product metadata, use it directly
    if (parsed.isStructured) {
      return BarcodeLookupResult(
        barcode: code,
        barcodeType: parsed.barcodeType,
        source: BarcodeLookupSource.structuredPayload,
        suggestedName: parsed.name,
        suggestedUnit: BarcodePayloadParser.normalizeUnit(
              parsed.unit,
              availableUnits: availableUnits,
            ) ??
            parsed.unit,
        suggestedPrice: parsed.price,
        suggestedMrp: parsed.mrp,
        suggestedGstRate: parsed.gstRate,
        suggestedHsnSac: parsed.hsnSac,
        suggestedSubCategory: parsed.subCategory,
        suggestedBrand: parsed.brand,
      );
    }

    // 3. Check learned device history -> external JSON -> remote Open Food Facts
    final resolved = await catalogDataSource.lookupBarcode(code);
    if (resolved != null) {
      final entry = resolved.entry;
      return BarcodeLookupResult(
        barcode: code,
        barcodeType: parsed.barcodeType,
        source: resolved.source,
        suggestedName: entry.productName,
        suggestedUnit: BarcodePayloadParser.normalizeUnit(
              entry.unit,
              availableUnits: availableUnits,
            ) ??
            entry.unit,
        suggestedPrice: entry.price,
        suggestedMrp: entry.mrp,
        suggestedGstRate: entry.gstRate,
        suggestedHsnSac: entry.hsnSac,
        suggestedSubCategory: entry.subCategory,
        suggestedBrand: entry.brand,
      );
    }

    // 4. Valid new barcode with no preset catalog match yet
    return BarcodeLookupResult(
      barcode: code,
      barcodeType: parsed.barcodeType,
      source: BarcodeLookupSource.notFound,
    );
  }
}
