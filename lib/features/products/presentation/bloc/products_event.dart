import 'package:equatable/equatable.dart';
import '../../../../core/database/app_database_models.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/product_item.dart';

abstract class ProductsEvent extends Equatable {
  const ProductsEvent();

  @override
  List<Object?> get props => [];
}

class LoadProductsEvent extends ProductsEvent {
  final BusinessType? businessType;
  final String? category;

  const LoadProductsEvent({
    this.businessType,
    this.category,
  });

  @override
  List<Object?> get props => [businessType, category];
}

class SearchProductsEvent extends ProductsEvent {
  final String query;

  const SearchProductsEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class FilterCategoryEvent extends ProductsEvent {
  final String category;

  const FilterCategoryEvent(this.category);

  @override
  List<Object?> get props => [category];
}

class FilterSubCategoryEvent extends ProductsEvent {
  final String subCategory;

  const FilterSubCategoryEvent(this.subCategory);

  @override
  List<Object?> get props => [subCategory];
}

class FilterLowStockEvent extends ProductsEvent {
  final bool onlyLowStock;

  const FilterLowStockEvent(this.onlyLowStock);

  @override
  List<Object?> get props => [onlyLowStock];
}

class FilterExpiringSoonEvent extends ProductsEvent {
  final bool onlyExpiringSoon;

  const FilterExpiringSoonEvent(this.onlyExpiringSoon);

  @override
  List<Object?> get props => [onlyExpiringSoon];
}

class AdjustStockEvent extends ProductsEvent {
  final String productId;
  final int delta;
  final int? deltaMilli;
  final String reason;
  final String? reasonCode;
  final String? note;
  final String? batchId;
  final String? batchNumber;
  final DateTime? expiryDate;
  final DateTime? manufacturedDate;
  final double? unitCost;

  const AdjustStockEvent({
    required this.productId,
    required this.delta,
    this.deltaMilli,
    required this.reason,
    this.reasonCode,
    this.note,
    this.batchId,
    this.batchNumber,
    this.expiryDate,
    this.manufacturedDate,
    this.unitCost,
  });

  @override
  List<Object?> get props => [
        productId,
        delta,
        deltaMilli,
        reason,
        reasonCode,
        note,
        batchId,
        batchNumber,
        expiryDate,
        manufacturedDate,
        unitCost,
      ];
}

class CommitCycleCountEvent extends ProductsEvent {
  final List<CycleCountItemInput> items;

  const CommitCycleCountEvent(this.items);

  @override
  List<Object?> get props => [items];
}

class DeleteProductBatchEvent extends ProductsEvent {
  final String batchId;
  final String productId;

  const DeleteProductBatchEvent({
    required this.batchId,
    required this.productId,
  });

  @override
  List<Object?> get props => [batchId, productId];
}

class DeleteProductEvent extends ProductsEvent {
  final String productId;

  const DeleteProductEvent(this.productId);

  @override
  List<Object?> get props => [productId];
}

class AddProductEvent extends ProductsEvent {
  final ProductItem product;
  final String? initialBatchNumber;
  final DateTime? initialExpiryDate;
  final DateTime? initialManufacturedDate;

  const AddProductEvent(
    this.product, {
    this.initialBatchNumber,
    this.initialExpiryDate,
    this.initialManufacturedDate,
  });

  @override
  List<Object?> get props => [
        product,
        initialBatchNumber,
        initialExpiryDate,
        initialManufacturedDate,
      ];
}

class UpdateProductEvent extends ProductsEvent {
  final ProductItem product;

  const UpdateProductEvent(this.product);

  @override
  List<Object?> get props => [product];
}

/// Allocates a unique in-house barcode and optionally saves it to [productId].
class GenerateProductBarcodeEvent extends ProductsEvent {
  final String? productId;
  final BarcodeSettings settings;
  final BarcodeType? typeOverride;
  final bool updateProduct;

  const GenerateProductBarcodeEvent({
    this.productId,
    required this.settings,
    this.typeOverride,
    this.updateProduct = false,
  });

  @override
  List<Object?> get props => [
        productId,
        settings,
        typeOverride,
        updateProduct,
      ];
}

