import 'package:equatable/equatable.dart';

import '../../../account/domain/entities/onboarding_preferences.dart';
import '../services/barcode_validator.dart';
import 'product_item.dart';

/// Represents a single product entry selected for barcode label printing/PDF export.
class BarcodeLabelItem extends Equatable {
  final String productId;
  final String productName;
  final double price;
  final String barcodeValue;
  final BarcodeType barcodeType;
  final int copies;

  const BarcodeLabelItem({
    required this.productId,
    required this.productName,
    required this.price,
    required this.barcodeValue,
    required this.barcodeType,
    this.copies = 1,
  });

  factory BarcodeLabelItem.fromProduct(
    ProductItem product, {
    int copies = 1,
  }) {
    final rawCode = (product.barcode ?? '').trim();
    final storedType = product.barcodeType;
    final BarcodeType resolvedType = storedType != null && storedType.isNotEmpty
        ? BarcodeType.fromStorage(storedType)
        : BarcodeValidator.detectType(rawCode);

    return BarcodeLabelItem(
      productId: product.id,
      productName: product.name,
      price: product.price,
      barcodeValue: rawCode,
      barcodeType: resolvedType,
      copies: copies.clamp(1, 99),
    );
  }

  BarcodeLabelItem copyWith({
    String? productId,
    String? productName,
    double? price,
    String? barcodeValue,
    BarcodeType? barcodeType,
    int? copies,
  }) {
    return BarcodeLabelItem(
      productId: productId ?? this.productId,
      productName: productName ?? this.productName,
      price: price ?? this.price,
      barcodeValue: barcodeValue ?? this.barcodeValue,
      barcodeType: barcodeType ?? this.barcodeType,
      copies: copies != null ? copies.clamp(1, 99) : this.copies,
    );
  }

  @override
  List<Object?> get props => [
        productId,
        productName,
        price,
        barcodeValue,
        barcodeType,
        copies,
      ];
}
