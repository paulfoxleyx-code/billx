import 'package:equatable/equatable.dart';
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

class DeleteProductEvent extends ProductsEvent {
  final String productId;

  const DeleteProductEvent(this.productId);

  @override
  List<Object?> get props => [productId];
}

class AddProductEvent extends ProductsEvent {
  final ProductItem product;

  const AddProductEvent(this.product);

  @override
  List<Object?> get props => [product];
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

