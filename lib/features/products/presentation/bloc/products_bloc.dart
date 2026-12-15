import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/entities/products_summary.dart';
import '../../domain/services/barcode_validator.dart';
import '../../domain/usecases/add_product_usecase.dart';
import '../../domain/usecases/delete_product_usecase.dart';
import '../../domain/usecases/generate_barcode_usecase.dart';
import '../../domain/usecases/get_products_summary_usecase.dart';
import '../../domain/usecases/get_products_usecase.dart';
import '../../domain/usecases/update_product_usecase.dart';
import 'products_event.dart';
import 'products_state.dart';

class ProductsBloc extends Bloc<ProductsEvent, ProductsState> {
  final GetProductsUseCase getProductsUseCase;
  final GetProductsSummaryUseCase getProductsSummaryUseCase;
  final DeleteProductUseCase deleteProductUseCase;
  final UpdateProductUseCase? updateProductUseCase;
  final AddProductUseCase? addProductUseCase;
  final GenerateBarcodeUseCase? generateBarcodeUseCase;

  ProductsBloc({
    required this.getProductsUseCase,
    required this.getProductsSummaryUseCase,
    required this.deleteProductUseCase,
    this.updateProductUseCase,
    this.addProductUseCase,
    this.generateBarcodeUseCase,
  }) : super(const ProductsInitialState()) {
    on<LoadProductsEvent>(_onLoadProducts);
    on<SearchProductsEvent>(_onSearchProducts);
    on<FilterCategoryEvent>(_onFilterCategory);
    on<FilterSubCategoryEvent>(_onFilterSubCategory);
    on<DeleteProductEvent>(_onDeleteProduct);
    on<AddProductEvent>(_onAddProduct);
    on<UpdateProductEvent>(_onUpdateProduct);
    on<GenerateProductBarcodeEvent>(_onGenerateProductBarcode);
  }

  Future<void> _onLoadProducts(
    LoadProductsEvent event,
    Emitter<ProductsState> emit,
  ) async {
    emit(const ProductsLoadingState());
    try {
      final products = await getProductsUseCase(
        businessType: event.businessType,
        category: event.category,
      );
      final summary = await getProductsSummaryUseCase(
        businessType: event.businessType,
        category: event.category,
      );

      emit(ProductsLoadedState(
        allProducts: products,
        filteredProducts: products,
        summary: summary,
      ));
    } catch (e) {
      emit(ProductsErrorState(e.toString()));
    }
  }

  void _onSearchProducts(
    SearchProductsEvent event,
    Emitter<ProductsState> emit,
  ) {
    if (state is ProductsLoadedState) {
      final current = state as ProductsLoadedState;
      final query = event.query.toLowerCase().trim();
      final filtered = _applyFilters(
        allProducts: current.allProducts,
        category: current.selectedCategory,
        subCategory: current.selectedSubCategory,
        query: query,
      );

      emit(current.copyWith(
        searchQuery: event.query,
        filteredProducts: filtered,
      ));
    }
  }

  void _onFilterCategory(
    FilterCategoryEvent event,
    Emitter<ProductsState> emit,
  ) {
    if (state is ProductsLoadedState) {
      final current = state as ProductsLoadedState;
      final filtered = _applyFilters(
        allProducts: current.allProducts,
        category: event.category,
        subCategory: 'All',
        query: current.searchQuery.toLowerCase().trim(),
      );

      emit(current.copyWith(
        selectedCategory: event.category,
        selectedSubCategory: 'All',
        filteredProducts: filtered,
      ));
    }
  }

  void _onFilterSubCategory(
    FilterSubCategoryEvent event,
    Emitter<ProductsState> emit,
  ) {
    if (state is ProductsLoadedState) {
      final current = state as ProductsLoadedState;
      final filtered = _applyFilters(
        allProducts: current.allProducts,
        category: current.selectedCategory,
        subCategory: event.subCategory,
        query: current.searchQuery.toLowerCase().trim(),
      );

      emit(current.copyWith(
        selectedSubCategory: event.subCategory,
        filteredProducts: filtered,
      ));
    }
  }

  Future<void> _onDeleteProduct(
    DeleteProductEvent event,
    Emitter<ProductsState> emit,
  ) async {
    if (state is ProductsLoadedState) {
      final current = state as ProductsLoadedState;
      try {
        await deleteProductUseCase(event.productId);
        final updatedAll = current.allProducts
            .where((p) => p.id != event.productId)
            .toList();

        final updatedFiltered = _applyFilters(
          allProducts: updatedAll,
          category: current.selectedCategory,
          subCategory: current.selectedSubCategory,
          query: current.searchQuery.toLowerCase().trim(),
        );

        // Recalculate summary
        final newStockValue = updatedAll.fold<double>(
          0.0,
          (sum, p) => p.isService ? sum : sum + (p.price * p.stockQuantity),
        );

        final updatedSummary = ProductsSummary(
          totalStockValue: newStockValue,
          totalProductsCount: updatedAll.length,
          categoryCounts: current.summary.categoryCounts,
        );

        emit(current.copyWith(
          allProducts: updatedAll,
          filteredProducts: updatedFiltered,
          summary: updatedSummary,
          userMessage: 'Product removed from catalogue',
        ));
      } catch (e) {
        emit(current.copyWith(userMessage: 'Failed to delete product: $e'));
      }
    }
  }

  Future<void> _onAddProduct(
    AddProductEvent event,
    Emitter<ProductsState> emit,
  ) async {
    if (state is! ProductsLoadedState) {
      try {
        if (addProductUseCase != null) {
          await addProductUseCase!(event.product);
        }
        final products = await getProductsUseCase();
        final summary = await getProductsSummaryUseCase();
        emit(ProductsLoadedState(
          allProducts: products,
          filteredProducts: products,
          summary: summary,
          userMessage: 'Product "${event.product.name}" added',
        ));
      } on DuplicateBarcodeException catch (e) {
        emit(ProductsErrorState(e.message));
      } catch (e) {
        emit(ProductsErrorState('Failed to add product: $e'));
      }
      return;
    }

    final current = state as ProductsLoadedState;
    try {
        if (addProductUseCase != null) {
          await addProductUseCase!(event.product);
        }
        final updatedAll = [event.product, ...current.allProducts];
        final updatedFiltered = _applyFilters(
          allProducts: updatedAll,
          category: current.selectedCategory,
          subCategory: current.selectedSubCategory,
          query: current.searchQuery.toLowerCase().trim(),
        );

        final newStockValue = updatedAll.fold<double>(
          0.0,
          (sum, p) => p.isService ? sum : sum + (p.price * p.stockQuantity),
        );

        final updatedCounts = Map<String, int>.from(current.summary.categoryCounts);
        updatedCounts['All'] = updatedAll.length;
        final sub = event.product.subCategory ?? event.product.category;
        if (sub.isNotEmpty) {
          updatedCounts[sub] = (updatedCounts[sub] ?? 0) + 1;
        }

        final updatedSummary = ProductsSummary(
          totalStockValue: newStockValue,
          totalProductsCount: updatedAll.length,
          categoryCounts: updatedCounts,
        );

        emit(current.copyWith(
          allProducts: updatedAll,
          filteredProducts: updatedFiltered,
          summary: updatedSummary,
          userMessage: 'Product "${event.product.name}" added',
        ));
    } on DuplicateBarcodeException catch (e) {
      emit(current.copyWith(userMessage: e.message));
    } catch (e) {
      emit(current.copyWith(userMessage: 'Failed to add product: $e'));
    }
  }

  Future<void> _onUpdateProduct(
    UpdateProductEvent event,
    Emitter<ProductsState> emit,
  ) async {
    if (state is! ProductsLoadedState) {
      try {
        if (updateProductUseCase != null) {
          await updateProductUseCase!(event.product);
        }
        final products = await getProductsUseCase();
        final summary = await getProductsSummaryUseCase();
        emit(ProductsLoadedState(
          allProducts: products,
          filteredProducts: products,
          summary: summary,
          userMessage: 'Product "${event.product.name}" updated successfully',
        ));
      } on DuplicateBarcodeException catch (e) {
        emit(ProductsErrorState(e.message));
      } catch (e) {
        emit(ProductsErrorState('Failed to update product: $e'));
      }
      return;
    }

    final current = state as ProductsLoadedState;
    try {
        if (updateProductUseCase != null) {
          await updateProductUseCase!(event.product);
        }
        final updatedAll = current.allProducts.map((p) {
          return p.id == event.product.id ? event.product : p;
        }).toList();

        final updatedFiltered = _applyFilters(
          allProducts: updatedAll,
          category: current.selectedCategory,
          subCategory: current.selectedSubCategory,
          query: current.searchQuery.toLowerCase().trim(),
        );

        // Recalculate summary stock valuation
        final newStockValue = updatedAll.fold<double>(
          0.0,
          (sum, p) => p.isService ? sum : sum + (p.price * p.stockQuantity),
        );

        final updatedSummary = ProductsSummary(
          totalStockValue: newStockValue,
          totalProductsCount: updatedAll.length,
          categoryCounts: current.summary.categoryCounts,
        );

        emit(current.copyWith(
          allProducts: updatedAll,
          filteredProducts: updatedFiltered,
          summary: updatedSummary,
          userMessage: 'Product "${event.product.name}" updated successfully',
        ));
    } on DuplicateBarcodeException catch (e) {
      emit(current.copyWith(userMessage: e.message));
    } catch (e) {
      emit(current.copyWith(userMessage: 'Failed to update product: $e'));
    }
  }

  Future<void> _onGenerateProductBarcode(
    GenerateProductBarcodeEvent event,
    Emitter<ProductsState> emit,
  ) async {
    if (state is! ProductsLoadedState) return;
    final current = state as ProductsLoadedState;
    if (generateBarcodeUseCase == null) {
      emit(current.copyWith(userMessage: 'Barcode generator is unavailable'));
      return;
    }
    try {
      final generated = await generateBarcodeUseCase!(
        settings: event.settings,
        typeOverride: event.typeOverride,
        excludeProductId: event.productId,
      );

      var updatedAll = current.allProducts;
      var updatedFiltered = current.filteredProducts;

      if (event.updateProduct &&
          event.productId != null &&
          event.productId!.trim().isNotEmpty) {
        final targetIdx =
            updatedAll.indexWhere((p) => p.id == event.productId!.trim());
        if (targetIdx != -1) {
          final updatedProduct = updatedAll[targetIdx].copyWith(
            barcode: generated.value,
            barcodeType: generated.type.storageKey,
          );
          if (updateProductUseCase != null) {
            await updateProductUseCase!(updatedProduct);
          }
          updatedAll = updatedAll
              .map((p) => p.id == updatedProduct.id ? updatedProduct : p)
              .toList();
          updatedFiltered = _applyFilters(
            allProducts: updatedAll,
            category: current.selectedCategory,
            subCategory: current.selectedSubCategory,
            query: current.searchQuery.toLowerCase().trim(),
          );
        }
      }

      emit(current.copyWith(
        allProducts: updatedAll,
        filteredProducts: updatedFiltered,
        generatedBarcodeValue: generated.value,
        generatedBarcodeType: generated.type,
        barcodeGenerationNonce: current.barcodeGenerationNonce + 1,
        userMessage: event.updateProduct ? 'Barcode generated' : null,
      ));
    } catch (e) {
      emit(current.copyWith(userMessage: 'Failed to generate barcode: $e'));
    }
  }

  List<ProductItem> _applyFilters({
    required List<ProductItem> allProducts,
    required String category,
    required String subCategory,
    required String query,
  }) {
    return allProducts.where((p) {
      final matchesCategory =
          category == 'All' || p.category.toLowerCase() == category.toLowerCase();
      final matchesSubCategory = subCategory == 'All' ||
          (p.subCategory != null &&
              p.subCategory!.toLowerCase() == subCategory.toLowerCase());
      final matchesQuery = query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          p.category.toLowerCase().contains(query) ||
          (p.subCategory != null &&
              p.subCategory!.toLowerCase().contains(query)) ||
          (p.description != null &&
              p.description!.toLowerCase().contains(query)) ||
          (p.barcode != null && p.barcode!.toLowerCase().contains(query)) ||
          (p.itemCode != null && p.itemCode!.toLowerCase().contains(query));
      return matchesCategory && matchesSubCategory && matchesQuery;
    }).toList();
  }
}
