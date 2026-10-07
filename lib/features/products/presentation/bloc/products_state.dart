import 'package:equatable/equatable.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/entities/products_summary.dart';

abstract class ProductsState extends Equatable {
  const ProductsState();

  @override
  List<Object?> get props => [];
}

class ProductsInitialState extends ProductsState {
  const ProductsInitialState();
}

class ProductsLoadingState extends ProductsState {
  const ProductsLoadingState();
}

class ProductsLoadedState extends ProductsState {
  final List<ProductItem> allProducts;
  final List<ProductItem> filteredProducts;
  final ProductsSummary summary;
  final String selectedCategory;
  final String selectedSubCategory;
  final String searchQuery;
  final bool isActionLoading;
  final String? userMessage;

  const ProductsLoadedState({
    required this.allProducts,
    required this.filteredProducts,
    required this.summary,
    this.selectedCategory = 'All',
    this.selectedSubCategory = 'All',
    this.searchQuery = '',
    this.isActionLoading = false,
    this.userMessage,
  });

  ProductsLoadedState copyWith({
    List<ProductItem>? allProducts,
    List<ProductItem>? filteredProducts,
    ProductsSummary? summary,
    String? selectedCategory,
    String? selectedSubCategory,
    String? searchQuery,
    bool? isActionLoading,
    String? userMessage,
  }) {
    return ProductsLoadedState(
      allProducts: allProducts ?? this.allProducts,
      filteredProducts: filteredProducts ?? this.filteredProducts,
      summary: summary ?? this.summary,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      selectedSubCategory: selectedSubCategory ?? this.selectedSubCategory,
      searchQuery: searchQuery ?? this.searchQuery,
      isActionLoading: isActionLoading ?? this.isActionLoading,
      userMessage: userMessage,
    );
  }

  @override
  List<Object?> get props => [
        allProducts,
        filteredProducts,
        summary,
        selectedCategory,
        selectedSubCategory,
        searchQuery,
        isActionLoading,
        userMessage,
      ];
}

class ProductsErrorState extends ProductsState {
  final String message;

  const ProductsErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
