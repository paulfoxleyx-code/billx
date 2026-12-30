import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/database/app_database_models.dart';
import '../../../../core/services/notifications/app_notification_manager.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/domain/usecases/get_onboarding_preferences_usecase.dart';
import '../../../cosmetics/data/datasources/cosmetics_metadata_store.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/entities/products_summary.dart';
import '../../domain/services/barcode_validator.dart';
import '../../domain/usecases/add_product_usecase.dart';
import '../../domain/usecases/adjust_stock_usecase.dart';
import '../../domain/usecases/commit_cycle_count_usecase.dart';
import '../../domain/usecases/delete_product_batch_usecase.dart';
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
  final AdjustStockUseCase? adjustStockUseCase;
  final CommitCycleCountUseCase? commitCycleCountUseCase;
  final DeleteProductBatchUseCase? deleteProductBatchUseCase;
  final GetOnboardingPreferencesUseCase? getOnboardingPreferencesUseCase;
  final AppNotificationManager? notificationManager;
  final CosmeticsMetadataStore? cosmeticsMetadataStore;
  final Map<String, CosmeticsProductMeta> _cosmeticsMetas = {};

  ProductsBloc({
    required this.getProductsUseCase,
    required this.getProductsSummaryUseCase,
    required this.deleteProductUseCase,
    this.updateProductUseCase,
    this.addProductUseCase,
    this.generateBarcodeUseCase,
    this.adjustStockUseCase,
    this.commitCycleCountUseCase,
    this.deleteProductBatchUseCase,
    this.getOnboardingPreferencesUseCase,
    this.notificationManager,
    this.cosmeticsMetadataStore,
  }) : super(const ProductsInitialState()) {
    on<LoadProductsEvent>(_onLoadProducts);
    on<SearchProductsEvent>(_onSearchProducts);
    on<FilterCategoryEvent>(_onFilterCategory);
    on<FilterSubCategoryEvent>(_onFilterSubCategory);
    on<FilterLowStockEvent>(_onFilterLowStock);
    on<FilterExpiringSoonEvent>(_onFilterExpiringSoon);
    on<DeleteProductEvent>(_onDeleteProduct);
    on<AddProductEvent>(_onAddProduct);
    on<UpdateProductEvent>(_onUpdateProduct);
    on<AdjustStockEvent>(_onAdjustStock);
    on<CommitCycleCountEvent>(_onCommitCycleCount);
    on<DeleteProductBatchEvent>(_onDeleteProductBatch);
    on<GenerateProductBarcodeEvent>(_onGenerateProductBarcode);
  }

  Future<OnboardingPreferences?> _loadPrefs() async {
    if (getOnboardingPreferencesUseCase == null) return null;
    try {
      return await getOnboardingPreferencesUseCase!();
    } catch (_) {
      return null;
    }
  }

  Future<void> _onLoadProducts(
    LoadProductsEvent event,
    Emitter<ProductsState> emit,
  ) async {
    emit(const ProductsLoadingState());
    try {
      final prefs = await _loadPrefs();
      final alertDays =
          prefs?.effectiveInventoryCapabilities.expiryAlertDays ?? 15;
      final products = await getProductsUseCase(
        businessType: event.businessType,
        category: event.category,
      );
      await _refreshCosmeticsMetas();
      final summary = await getProductsSummaryUseCase(
        businessType: event.businessType,
        category: event.category,
      );

      emit(ProductsLoadedState(
        allProducts: products,
        filteredProducts: products,
        summary: summary,
        expiryAlertDays: alertDays,
      ));
    } catch (e) {
      emit(ProductsErrorState(e.toString()));
    }
  }

  Future<void> _refreshCosmeticsMetas() async {
    try {
      final store =
          cosmeticsMetadataStore ?? InjectionContainer.cosmeticsMetadataStore;
      final metas = await store.getAllProductMetas();
      _cosmeticsMetas
        ..clear()
        ..addAll(metas);
    } catch (_) {}
  }

  Future<void> _onSearchProducts(
    SearchProductsEvent event,
    Emitter<ProductsState> emit,
  ) async {
    if (state is ProductsLoadedState) {
      final current = state as ProductsLoadedState;
      final query = event.query.toLowerCase().trim();
      if (query.isNotEmpty && _cosmeticsMetas.isEmpty) {
        await _refreshCosmeticsMetas();
      }
      final filtered = _applyFilters(
        allProducts: current.allProducts,
        category: current.selectedCategory,
        subCategory: current.selectedSubCategory,
        query: query,
        onlyLowStock: current.onlyLowStock,
        onlyExpiringSoon: current.onlyExpiringSoon,
        expiryAlertDays: current.expiryAlertDays,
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
        onlyLowStock: false,
        onlyExpiringSoon: false,
        expiryAlertDays: current.expiryAlertDays,
      );

      emit(current.copyWith(
        selectedCategory: event.category,
        selectedSubCategory: 'All',
        onlyLowStock: false,
        onlyExpiringSoon: false,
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
        onlyLowStock: current.onlyLowStock,
        onlyExpiringSoon: current.onlyExpiringSoon,
        expiryAlertDays: current.expiryAlertDays,
      );

      emit(current.copyWith(
        selectedSubCategory: event.subCategory,
        filteredProducts: filtered,
      ));
    }
  }

  void _onFilterLowStock(
    FilterLowStockEvent event,
    Emitter<ProductsState> emit,
  ) {
    if (state is ProductsLoadedState) {
      final current = state as ProductsLoadedState;
      final filtered = _applyFilters(
        allProducts: current.allProducts,
        category: event.onlyLowStock ? 'All' : current.selectedCategory,
        subCategory: event.onlyLowStock ? 'All' : current.selectedSubCategory,
        query: current.searchQuery.toLowerCase().trim(),
        onlyLowStock: event.onlyLowStock,
        onlyExpiringSoon:
            event.onlyLowStock ? false : current.onlyExpiringSoon,
        expiryAlertDays: current.expiryAlertDays,
      );

      emit(current.copyWith(
        selectedCategory: event.onlyLowStock ? 'All' : current.selectedCategory,
        selectedSubCategory:
            event.onlyLowStock ? 'All' : current.selectedSubCategory,
        onlyLowStock: event.onlyLowStock,
        onlyExpiringSoon:
            event.onlyLowStock ? false : current.onlyExpiringSoon,
        filteredProducts: filtered,
      ));
    }
  }

  void _onFilterExpiringSoon(
    FilterExpiringSoonEvent event,
    Emitter<ProductsState> emit,
  ) {
    if (state is ProductsLoadedState) {
      final current = state as ProductsLoadedState;
      final filtered = _applyFilters(
        allProducts: current.allProducts,
        category: event.onlyExpiringSoon ? 'All' : current.selectedCategory,
        subCategory:
            event.onlyExpiringSoon ? 'All' : current.selectedSubCategory,
        query: current.searchQuery.toLowerCase().trim(),
        onlyLowStock: event.onlyExpiringSoon ? false : current.onlyLowStock,
        onlyExpiringSoon: event.onlyExpiringSoon,
        expiryAlertDays: current.expiryAlertDays,
      );

      emit(current.copyWith(
        selectedCategory:
            event.onlyExpiringSoon ? 'All' : current.selectedCategory,
        selectedSubCategory:
            event.onlyExpiringSoon ? 'All' : current.selectedSubCategory,
        onlyLowStock: event.onlyExpiringSoon ? false : current.onlyLowStock,
        onlyExpiringSoon: event.onlyExpiringSoon,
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
        try {
          final store =
              cosmeticsMetadataStore ?? InjectionContainer.cosmeticsMetadataStore;
          await store.deleteProductMeta(event.productId);
          _cosmeticsMetas.remove(event.productId);
        } catch (_) {}
        final updatedAll = current.allProducts
            .where((p) => p.id != event.productId)
            .toList();

        final updatedFiltered = _applyFilters(
          allProducts: updatedAll,
          category: current.selectedCategory,
          subCategory: current.selectedSubCategory,
          query: current.searchQuery.toLowerCase().trim(),
          onlyLowStock: current.onlyLowStock,
          onlyExpiringSoon: current.onlyExpiringSoon,
          expiryAlertDays: current.expiryAlertDays,
        );

        final updatedSummary = ProductsSummary.fromProducts(
          updatedAll,
          expiryAlertDays: current.expiryAlertDays,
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
        final prefs = await _loadPrefs();
        final alertDays =
            prefs?.effectiveInventoryCapabilities.expiryAlertDays ?? 15;
        if (addProductUseCase != null) {
          await addProductUseCase!(
            event.product,
            initialBatchNumber: event.initialBatchNumber,
            initialExpiryDate: event.initialExpiryDate,
            initialManufacturedDate: event.initialManufacturedDate,
          );
        }
        final products = await getProductsUseCase();
        final summary = await getProductsSummaryUseCase();
        emit(ProductsLoadedState(
          allProducts: products,
          filteredProducts: products,
          summary: summary,
          expiryAlertDays: alertDays,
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
        await addProductUseCase!(
          event.product,
          initialBatchNumber: event.initialBatchNumber,
          initialExpiryDate: event.initialExpiryDate,
          initialManufacturedDate: event.initialManufacturedDate,
        );
      }
      var addedItem = event.product;
      final hasInitialBatch = !addedItem.isService &&
          addedItem.effectiveStockMilli > 0 &&
          ((event.initialBatchNumber?.trim().isNotEmpty ?? false) ||
              event.initialExpiryDate != null);
      if (hasInitialBatch) {
        final exp = event.initialExpiryDate;
        final isExp = exp != null &&
            DateTime(exp.year, exp.month, exp.day).isBefore(
              DateTime(
                DateTime.now().year,
                DateTime.now().month,
                DateTime.now().day,
              ),
            );
        addedItem = addedItem.copyWith(
          nearestExpiryDate: exp ?? addedItem.nearestExpiryDate,
          activeBatchCount:
              addedItem.activeBatchCount > 0 ? addedItem.activeBatchCount : 1,
          hasExpiredBatch: addedItem.hasExpiredBatch || isExp,
        );
      }

      await _refreshCosmeticsMetas();
      final updatedAll = [addedItem, ...current.allProducts];
      final updatedFiltered = _applyFilters(
        allProducts: updatedAll,
        category: current.selectedCategory,
        subCategory: current.selectedSubCategory,
        query: current.searchQuery.toLowerCase().trim(),
        onlyLowStock: current.onlyLowStock,
        onlyExpiringSoon: current.onlyExpiringSoon,
        expiryAlertDays: current.expiryAlertDays,
      );

      final updatedSummary = ProductsSummary.fromProducts(
        updatedAll,
        expiryAlertDays: current.expiryAlertDays,
      );

      if (hasInitialBatch) {
        await _maybeNotifyNearExpiry(
          addedItem,
          batchNumber: event.initialBatchNumber,
        );
      }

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
        final prefs = await _loadPrefs();
        final alertDays =
            prefs?.effectiveInventoryCapabilities.expiryAlertDays ?? 15;
        if (updateProductUseCase != null) {
          await updateProductUseCase!(event.product);
        }
        final products = await getProductsUseCase();
        final summary = await getProductsSummaryUseCase();
        emit(ProductsLoadedState(
          allProducts: products,
          filteredProducts: products,
          summary: summary,
          expiryAlertDays: alertDays,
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
      final previous = current.allProducts
          .where((p) => p.id == event.product.id)
          .firstOrNull;
      if (updateProductUseCase != null) {
        await updateProductUseCase!(event.product);
      }
      await _refreshCosmeticsMetas();
      final updatedAll = current.allProducts.map((p) {
        return p.id == event.product.id ? event.product : p;
      }).toList();

      final updatedFiltered = _applyFilters(
        allProducts: updatedAll,
        category: current.selectedCategory,
        subCategory: current.selectedSubCategory,
        query: current.searchQuery.toLowerCase().trim(),
        onlyLowStock: current.onlyLowStock,
        onlyExpiringSoon: current.onlyExpiringSoon,
        expiryAlertDays: current.expiryAlertDays,
      );

      final updatedSummary = ProductsSummary.fromProducts(
        updatedAll,
        expiryAlertDays: current.expiryAlertDays,
      );

      if (previous == null ||
          event.product.effectiveStockMilli < previous.effectiveStockMilli) {
        await _maybeNotifyLowStock(event.product);
      }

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

  Future<void> _onAdjustStock(
    AdjustStockEvent event,
    Emitter<ProductsState> emit,
  ) async {
    final effectiveDeltaMilli =
        event.deltaMilli ?? (event.delta * QuantityFormatter.scale);
    if (state is! ProductsLoadedState) {
      try {
        final prefs = await _loadPrefs();
        final alertDays =
            prefs?.effectiveInventoryCapabilities.expiryAlertDays ?? 15;
        ProductItem? adjusted;
        if (adjustStockUseCase != null) {
          adjusted = await adjustStockUseCase!(
            productId: event.productId,
            delta: event.delta,
            deltaMilli: effectiveDeltaMilli,
            reason: event.reason,
            reasonCode: event.reasonCode,
            note: event.note,
            batchId: event.batchId,
            batchNumber: event.batchNumber,
            expiryDate: event.expiryDate,
            manufacturedDate: event.manufacturedDate,
            unitCost: event.unitCost,
          );
        }
        final products = await getProductsUseCase();
        final summary = await getProductsSummaryUseCase();
        if (adjusted != null && effectiveDeltaMilli < 0) {
          await _maybeNotifyLowStock(adjusted);
        }
        if (adjusted != null && event.expiryDate != null) {
          await _maybeNotifyNearExpiry(adjusted, batchNumber: event.batchNumber);
        }
        emit(ProductsLoadedState(
          allProducts: products,
          filteredProducts: products,
          summary: summary,
          expiryAlertDays: alertDays,
          stockAdjustmentNonce: 1,
          userMessage: 'Stock updated successfully',
        ));
      } on InsufficientStockException catch (e) {
        emit(ProductsErrorState(e.message));
      } catch (e) {
        emit(ProductsErrorState('Failed to adjust stock: $e'));
      }
      return;
    }

    final current = state as ProductsLoadedState;
    try {
      ProductItem updatedProduct;
      if (adjustStockUseCase != null) {
        updatedProduct = await adjustStockUseCase!(
          productId: event.productId,
          delta: event.delta,
          deltaMilli: effectiveDeltaMilli,
          reason: event.reason,
          reasonCode: event.reasonCode,
          note: event.note,
          batchId: event.batchId,
          batchNumber: event.batchNumber,
          expiryDate: event.expiryDate,
          manufacturedDate: event.manufacturedDate,
          unitCost: event.unitCost,
        );
      } else {
        final existing =
            current.allProducts.firstWhere((p) => p.id == event.productId);
        final prevMilli = existing.effectiveStockMilli;
        final nextMilli = prevMilli + effectiveDeltaMilli;
        if (!existing.isService && nextMilli < 0) {
          throw InsufficientStockException(
            productId: existing.id,
            productName: existing.name,
            availableStock: existing.stockQuantity,
            requestedQuantity: QuantityFormatter.toLegacyInt(
              -effectiveDeltaMilli,
              minimumOneIfPositive: true,
            ),
            availableStockMilli: prevMilli,
            requestedQuantityMilli: -effectiveDeltaMilli,
          );
        }
        updatedProduct = existing.copyWith(
          stockQuantity: QuantityFormatter.toLegacyInt(
            nextMilli,
            minimumOneIfPositive: true,
          ),
          stockMilli: nextMilli,
          costPrice: effectiveDeltaMilli > 0 && event.unitCost != null
              ? event.unitCost
              : existing.costPrice,
        );
        if (updateProductUseCase != null) {
          await updateProductUseCase!(updatedProduct);
        }
      }

      await _refreshCosmeticsMetas();
      final updatedAll = current.allProducts.map((p) {
        return p.id == updatedProduct.id ? updatedProduct : p;
      }).toList();

      final updatedFiltered = _applyFilters(
        allProducts: updatedAll,
        category: current.selectedCategory,
        subCategory: current.selectedSubCategory,
        query: current.searchQuery.toLowerCase().trim(),
        onlyLowStock: current.onlyLowStock,
        onlyExpiringSoon: current.onlyExpiringSoon,
        expiryAlertDays: current.expiryAlertDays,
      );

      final updatedSummary = ProductsSummary.fromProducts(
        updatedAll,
        expiryAlertDays: current.expiryAlertDays,
      );

      if (effectiveDeltaMilli < 0 || updatedProduct.needsRestock) {
        await _maybeNotifyLowStock(updatedProduct);
      }
      if (event.expiryDate != null) {
        await _maybeNotifyNearExpiry(
          updatedProduct,
          batchNumber: event.batchNumber,
        );
      }

      emit(current.copyWith(
        allProducts: updatedAll,
        filteredProducts: updatedFiltered,
        summary: updatedSummary,
        stockAdjustmentNonce: current.stockAdjustmentNonce + 1,
        userMessage: 'Stock updated for "${updatedProduct.name}"',
      ));
    } on InsufficientStockException catch (e) {
      emit(current.copyWith(userMessage: e.message));
    } catch (e) {
      emit(current.copyWith(userMessage: 'Failed to adjust stock: $e'));
    }
  }

  Future<void> _onCommitCycleCount(
    CommitCycleCountEvent event,
    Emitter<ProductsState> emit,
  ) async {
    if (state is! ProductsLoadedState) return;
    final current = state as ProductsLoadedState;
    try {
      final adjustedCount = commitCycleCountUseCase != null
          ? await commitCycleCountUseCase!(event.items)
          : 0;
      final products = await getProductsUseCase();
      final summary = await getProductsSummaryUseCase();
      final filtered = _applyFilters(
        allProducts: products,
        category: current.selectedCategory,
        subCategory: current.selectedSubCategory,
        query: current.searchQuery.toLowerCase().trim(),
        onlyLowStock: current.onlyLowStock,
        onlyExpiringSoon: current.onlyExpiringSoon,
        expiryAlertDays: current.expiryAlertDays,
      );
      for (final item in event.items) {
        final matched = products.where((p) => p.id == item.productId).firstOrNull;
        if (matched != null && matched.needsRestock) {
          await _maybeNotifyLowStock(matched);
        }
      }
      emit(current.copyWith(
        allProducts: products,
        filteredProducts: filtered,
        summary: summary,
        stockAdjustmentNonce: current.stockAdjustmentNonce + 1,
        cycleCountNonce: current.cycleCountNonce + 1,
        userMessage: adjustedCount == 0
            ? 'Stocktake saved — no variances found'
            : 'Stocktake applied to $adjustedCount ${adjustedCount == 1 ? 'item' : 'items'}',
      ));
    } catch (e) {
      emit(current.copyWith(userMessage: 'Failed to commit stocktake: $e'));
    }
  }

  Future<void> _onDeleteProductBatch(
    DeleteProductBatchEvent event,
    Emitter<ProductsState> emit,
  ) async {
    if (state is! ProductsLoadedState) return;
    final current = state as ProductsLoadedState;
    try {
      if (deleteProductBatchUseCase != null) {
        await deleteProductBatchUseCase!(event.batchId);
      }
      final products = await getProductsUseCase();
      final summary = await getProductsSummaryUseCase();
      final filtered = _applyFilters(
        allProducts: products,
        category: current.selectedCategory,
        subCategory: current.selectedSubCategory,
        query: current.searchQuery.toLowerCase().trim(),
        onlyLowStock: current.onlyLowStock,
        onlyExpiringSoon: current.onlyExpiringSoon,
        expiryAlertDays: current.expiryAlertDays,
      );
      emit(current.copyWith(
        allProducts: products,
        filteredProducts: filtered,
        summary: summary,
        stockAdjustmentNonce: current.stockAdjustmentNonce + 1,
        userMessage: 'Batch deleted',
      ));
    } catch (e) {
      emit(current.copyWith(userMessage: 'Failed to delete batch: $e'));
    }
  }

  Future<void> _maybeNotifyLowStock(ProductItem product) async {
    if (notificationManager == null || !product.needsRestock) return;
    var alertsEnabled = true;
    final prefs = await _loadPrefs();
    if (prefs != null) {
      if (!prefs.effectiveInventoryCapabilities.trackInventory) return;
      alertsEnabled = prefs.lowStockAlertsEnabled;
    }
    if (!alertsEnabled) return;
    await notificationManager!.notifyLowStock(
      productName: product.name,
      remainingStock: product.stockQuantity,
      productId: product.id.hashCode,
    );
  }

  Future<void> _maybeNotifyNearExpiry(
    ProductItem product, {
    String? batchNumber,
  }) async {
    if (notificationManager == null || product.nearestExpiryDate == null) return;
    final prefs = await _loadPrefs();
    final caps = prefs?.effectiveInventoryCapabilities;
    if (prefs != null &&
        (!prefs.expiryAlertsEnabled ||
            !(caps?.trackExpiryAndBatches ?? false))) {
      return;
    }
    final alertDays = caps?.expiryAlertDays ?? 15;
    if (!product.isExpiredNearestAt() &&
        !product.isExpiringWithinDays(alertDays)) {
      return;
    }
    final exp = product.nearestExpiryDate!;
    final now = DateTime.now();
    final days = DateTime(exp.year, exp.month, exp.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
    final cleanBatch = (batchNumber ?? '').trim();
    await notificationManager!.notifyNearExpiry(
      productName: product.name,
      batchNumber: cleanBatch.isNotEmpty ? cleanBatch : 'Opening stock',
      daysRemaining: days,
      batchHashId: product.id.hashCode,
    );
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
            onlyLowStock: current.onlyLowStock,
            onlyExpiringSoon: current.onlyExpiringSoon,
            expiryAlertDays: current.expiryAlertDays,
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
    bool onlyLowStock = false,
    bool onlyExpiringSoon = false,
    int expiryAlertDays = 15,
  }) {
    return allProducts.where((p) {
      final matchesLowStock = !onlyLowStock || p.needsRestock;
      final matchesExpiring = !onlyExpiringSoon ||
          p.isExpiredNearestAt() ||
          p.isExpiringWithinDays(expiryAlertDays);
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
          (p.shelfLocation != null &&
              p.shelfLocation!.toLowerCase().contains(query)) ||
          (p.barcode != null && p.barcode!.toLowerCase().contains(query)) ||
          (p.itemCode != null && p.itemCode!.toLowerCase().contains(query)) ||
          _matchesCosmeticsMeta(p.id, query);
      return matchesLowStock &&
          matchesExpiring &&
          matchesCategory &&
          matchesSubCategory &&
          matchesQuery;
    }).toList();
  }

  bool _matchesCosmeticsMeta(String productId, String query) {
    final meta = _cosmeticsMetas[productId];
    if (meta == null) return false;
    return meta.brand.toLowerCase().contains(query) ||
        meta.shadeName.toLowerCase().contains(query) ||
        meta.packSize.toLowerCase().contains(query) ||
        meta.skinOrHairType.toLowerCase().contains(query) ||
        meta.supplierName.toLowerCase().contains(query);
  }
}
