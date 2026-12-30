import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/main.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';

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

  testWidgets('ProductsPage renders properly on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap the 'Products' tab in the bottom dock (index 3)
    await tester.tap(find.byIcon(Icons.inventory_2_outlined));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // 1. Header assertions
    expect(find.text('Products'), findsAtLeast(1));
    expect(find.text('Your catalogue, always handy'), findsOneWidget);
    expect(find.text('YS'), findsOneWidget);

    // 2. Hero stock valuation
    expect(find.text('₹65,910'), findsOneWidget);
    expect(find.text('Stock value · 8 products'), findsOneWidget);

    // 3. Add Product CTA Button
    expect(find.text('Add Product'), findsOneWidget);

    // 4. Search Bar
    expect(find.text('Search your products'), findsOneWidget);

    // 5. Category filter chips
    expect(find.text('All 8'), findsOneWidget);
    expect(find.text('Stationery'), findsOneWidget);
    expect(find.text('Paper'), findsOneWidget);
    expect(find.text('Other'), findsOneWidget);

    // 6. Product items from screenshot
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('Ballpoint Pens'), findsOneWidget);
    expect(find.text('Hardbound Notebook'), findsOneWidget);
    expect(find.text('Packing Tape'), findsOneWidget);

    // 7. Unit and stock labels
    expect(find.textContaining('42 packs in stock'), findsOneWidget);
    expect(find.textContaining('120 boxes in stock'), findsOneWidget);
    expect(find.textContaining('68 pieces in stock'), findsOneWidget);
    expect(find.textContaining('24 rolls in stock'), findsOneWidget);
  });

  testWidgets('Tapping category filter chip filters products', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<ProductsBloc>(
        create: (_) => InjectionContainer.createProductsBloc(),
        child: const MaterialApp(
          home: ProductsPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify initial products
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('Ballpoint Pens'), findsOneWidget);

    // Tap 'Stationery' filter chip
    await tester.tap(find.text('Stationery'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Only Stationery products should be visible
    expect(find.text('Ballpoint Pens'), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsNothing);

    // Tap 'All 8' chip to reset filter
    await tester.tap(find.text('All 8'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('Ballpoint Pens'), findsOneWidget);
  });

  testWidgets('ProductsPage renders properly on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<ProductsBloc>(
        create: (_) => InjectionContainer.createProductsBloc(),
        child: const MaterialApp(
          home: ProductsPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify Tablet 2-column layout
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('₹65,910'), findsOneWidget);
    expect(find.text('Add Product'), findsOneWidget);
    expect(find.text('Search your products'), findsOneWidget);
    expect(find.textContaining('Catalogue ('), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsOneWidget);
  });
}
