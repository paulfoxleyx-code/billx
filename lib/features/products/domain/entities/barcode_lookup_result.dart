import 'package:equatable/equatable.dart';

import '../../../account/domain/entities/onboarding_preferences.dart';
import '../entities/product_item.dart';

/// Raw value and symbology captured from a live camera scan, gallery image,
/// USB/Bluetooth HID scanner, or manual scanner entry.
class ScannedBarcodeData extends Equatable {
  final String code;
  final BarcodeType type;
  final String? rawDisplayValue;

  const ScannedBarcodeData({
    required this.code,
    required this.type,
    this.rawDisplayValue,
  });

  @override
  List<Object?> get props => [code, type, rawDisplayValue];
}

/// Origin of a barcode lookup resolution during product setup or search.
enum BarcodeLookupSource {
  localInventory,
  learnedHistory,
  externalCatalog,
  structuredPayload,
  notFound,
}

/// Resolved product details associated with a scanned barcode or QR payload.
class BarcodeLookupResult extends Equatable {
  final String barcode;
  final BarcodeType barcodeType;
  final BarcodeLookupSource source;
  final ProductItem? existingProduct;
  final String? suggestedName;
  final String? suggestedUnit;
  final double? suggestedPrice;
  final double? suggestedMrp;
  final double? suggestedGstRate;
  final String? suggestedHsnSac;
  final String? suggestedSubCategory;
  final String? suggestedBrand;

  const BarcodeLookupResult({
    required this.barcode,
    required this.barcodeType,
    required this.source,
    this.existingProduct,
    this.suggestedName,
    this.suggestedUnit,
    this.suggestedPrice,
    this.suggestedMrp,
    this.suggestedGstRate,
    this.suggestedHsnSac,
    this.suggestedSubCategory,
    this.suggestedBrand,
  });

  bool get hasSuggestions =>
      (suggestedName != null && suggestedName!.trim().isNotEmpty) ||
      (suggestedUnit != null && suggestedUnit!.trim().isNotEmpty);

  @override
  List<Object?> get props => [
        barcode,
        barcodeType,
        source,
        existingProduct,
        suggestedName,
        suggestedUnit,
        suggestedPrice,
        suggestedMrp,
        suggestedGstRate,
        suggestedHsnSac,
        suggestedSubCategory,
        suggestedBrand,
      ];
}
