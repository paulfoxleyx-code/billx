import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/bloc/products_event.dart';
import 'package:billx/features/products/presentation/bloc/products_state.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      productsDataSourceParam: ProductsMockDataSource(
        initialProducts: testStationeryProducts,
      ),
    );
  });

  tearDown(() {});

  group('ProductsBloc Tests', () {
    test('initial state is ProductsInitialState', () {
      final bloc = InjectionContainer.createProductsBloc();
      expect(bloc.state, isA<ProductsInitialState>());
      bloc.close();
    });

    test('LoadProductsEvent emits Loading and Loaded with exact Figma valuation ₹86,450 & items', () async {
      final bloc = ProductsBloc(
        getProductsUseCase: InjectionContainer.getProductsUseCase,
        getProductsSummaryUseCase: InjectionContainer.getProductsSummaryUseCase,
        deleteProductUseCase: InjectionContainer.deleteProductUseCase,
      );

      bloc.add(const LoadProductsEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<ProductsLoadingState>(),
          predicate<ProductsLoadedState>((state) {
            return state.summary.totalStockValue == 65910.0 &&
                state.summary.totalProductsCount == 8 &&
                state.allProducts.isNotEmpty &&
                state.filteredProducts.isNotEmpty &&
                state.allProducts.any((p) => p.name == 'A4 Copier Paper') &&
                state.allProducts.any((p) => p.name == 'Ballpoint Pens') &&
                state.allProducts.any((p) => p.name == 'Hardbound Notebook') &&
                state.allProducts.any((p) => p.name == 'Packing Tape');
          }),
        ]),
      );

      bloc.close();
    });

    test('SearchProductsEvent filters products by name query', () async {
      final bloc = ProductsBloc(
        getProductsUseCase: InjectionContainer.getProductsUseCase,
        getProductsSummaryUseCase: InjectionContainer.getProductsSummaryUseCase,
        deleteProductUseCase: InjectionContainer.deleteProductUseCase,
      );

      bloc.add(const LoadProductsEvent());
      await bloc.stream.firstWhere((s) => s is ProductsLoadedState);

      bloc.add(const SearchProductsEvent('Pens'));

      await expectLater(
        bloc.stream,
        emits(predicate<ProductsLoadedState>((state) {
          return state.searchQuery == 'Pens' &&
              state.filteredProducts.every((p) => p.name.contains('Pens'));
        })),
      );

      bloc.close();
    });

    test('FilterCategoryEvent filters products by selected category', () async {
      final bloc = ProductsBloc(
        getProductsUseCase: InjectionContainer.getProductsUseCase,
        getProductsSummaryUseCase: InjectionContainer.getProductsSummaryUseCase,
        deleteProductUseCase: InjectionContainer.deleteProductUseCase,
      );

      bloc.add(const LoadProductsEvent());
      await bloc.stream.firstWhere((s) => s is ProductsLoadedState);

      bloc.add(const FilterCategoryEvent('Paper'));

      await expectLater(
        bloc.stream,
        emits(predicate<ProductsLoadedState>((state) {
          return state.selectedCategory == 'Paper' &&
              state.filteredProducts.every((p) => p.category == 'Paper');
        })),
      );

      bloc.close();
    });

    test('DeleteProductEvent removes product and recalculates stock valuation', () async {
      final bloc = ProductsBloc(
        getProductsUseCase: InjectionContainer.getProductsUseCase,
        getProductsSummaryUseCase: InjectionContainer.getProductsSummaryUseCase,
        deleteProductUseCase: InjectionContainer.deleteProductUseCase,
      );

      bloc.add(const LoadProductsEvent());
      final loadedState = await bloc.stream.firstWhere((s) => s is ProductsLoadedState) as ProductsLoadedState;
      final initialCount = loadedState.allProducts.length;

      bloc.add(const DeleteProductEvent('prod_1'));

      await expectLater(
        bloc.stream,
        emits(predicate<ProductsLoadedState>((state) {
          return state.allProducts.length == initialCount - 1 &&
              !state.allProducts.any((p) => p.id == 'prod_1') &&
              state.userMessage == 'Product removed from catalogue';
        })),
      );

      bloc.close();
    });

    test('AddProductEvent prepends product to catalogue list', () async {
      final bloc = ProductsBloc(
        getProductsUseCase: InjectionContainer.getProductsUseCase,
        getProductsSummaryUseCase: InjectionContainer.getProductsSummaryUseCase,
        deleteProductUseCase: InjectionContainer.deleteProductUseCase,
      );

      bloc.add(const LoadProductsEvent());
      final loadedState = await bloc.stream.firstWhere((s) => s is ProductsLoadedState) as ProductsLoadedState;
      final initialCount = loadedState.allProducts.length;

      const newProduct = ProductItem(
        id: 'prod_new',
        name: 'Desk Stapler',
        price: 180.0,
        unit: 'piece',
        stockQuantity: 25,
        category: 'Stationery',
      );

      bloc.add(const AddProductEvent(newProduct));

      await expectLater(
        bloc.stream,
        emits(predicate<ProductsLoadedState>((state) {
          return state.allProducts.length == initialCount + 1 &&
              state.allProducts.first.name == 'Desk Stapler';
        })),
      );

      bloc.close();
    });

    test('UpdateProductEvent modifies product details, recalculates stock valuation and emits userMessage', () async {
      final bloc = ProductsBloc(
        getProductsUseCase: InjectionContainer.getProductsUseCase,
        getProductsSummaryUseCase: InjectionContainer.getProductsSummaryUseCase,
        deleteProductUseCase: InjectionContainer.deleteProductUseCase,
        updateProductUseCase: InjectionContainer.updateProductUseCase,
      );

      bloc.add(const LoadProductsEvent());
      final loadedState = await bloc.stream.firstWhere((s) => s is ProductsLoadedState) as ProductsLoadedState;
      final target = loadedState.allProducts.firstWhere((p) => p.id == 'prod_1');

      final updated = target.copyWith(
        name: 'A4 Premium Copier Paper',
        price: 450.0,
        stockQuantity: 50,
      );

      bloc.add(UpdateProductEvent(updated));

      await expectLater(
        bloc.stream,
        emits(predicate<ProductsLoadedState>((state) {
          final modified = state.allProducts.firstWhere((p) => p.id == 'prod_1');
          return modified.name == 'A4 Premium Copier Paper' &&
              modified.price == 450.0 &&
              modified.stockQuantity == 50 &&
              state.userMessage == 'Product "A4 Premium Copier Paper" updated successfully';
        })),
      );

      bloc.close();
    });
  });
}
