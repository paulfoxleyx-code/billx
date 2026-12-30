import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/main.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/bloc/products_state.dart';
import 'package:billx/features/products/presentation/pages/edit_product_page.dart';
import 'package:billx/features/products/presentation/pages/item_details_page.dart';
import 'package:billx/features/products/presentation/pages/product_details_page.dart';
import 'package:billx/features/products/presentation/pages/delete_product_page.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  const sampleProduct = ProductItem(
    id: 'prod_1',
    name: 'A4 Copier Paper',
    price: 400.0,
    unit: 'pack',
    stockQuantity: 42,
    category: 'Paper',
    gstRate: 18.0,
  );

  setUp(() {
    InjectionContainer.init(
      productsDataSourceParam: ProductsMockDataSource(
        initialProducts: testStationeryProducts,
      ),
    );
  });

  tearDown(() {});

  testWidgets('EditProductPage renders properly on Mobile (390 x 844) matching Figma', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<ProductsBloc>(
        create: (_) => InjectionContainer.createProductsBloc(),
        child: const MaterialApp(
          home: EditProductPage(product: sampleProduct),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // 1. Header assertions
    expect(find.text('Edit Product'), findsOneWidget);
    expect(find.text('Update your catalogue'), findsOneWidget);
    expect(find.text('AV'), findsNothing);

    // 2. Hero Price
    expect(find.text('₹400'), findsOneWidget);

    // 3. Field labels
    expect(find.text('Product name'), findsOneWidget);
    expect(find.text('Selling price (before GST)'), findsOneWidget);
    expect(find.text('Unit'), findsOneWidget);
    expect(find.text('Stock quantity'), findsOneWidget);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('GST rate'), findsOneWidget);

    // 4. Initial values in TextFields
    expect(find.text('A4 Copier Paper'), findsWidgets);
    expect(find.text('400.00'), findsWidgets);
    expect(find.text('Pack'), findsWidgets);
    expect(find.text('42'), findsWidgets);
    expect(find.text('Paper'), findsWidgets);
    expect(find.text('18'), findsWidgets);

    // 5. Action buttons
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Save Product'), findsOneWidget);
  });

  testWidgets('Live hero price updates dynamically when selling price is edited', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<ProductsBloc>(
        create: (_) => InjectionContainer.createProductsBloc(),
        child: const MaterialApp(
          home: EditProductPage(product: sampleProduct),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('₹400'), findsOneWidget);

    // Change selling price to 550
    final priceFinder = find.widgetWithText(TextField, '400.00');
    await tester.enterText(priceFinder, '550');
    await tester.pumpAndSettle();

    // Hero price should now display ₹550
    expect(find.text('₹550'), findsOneWidget);
  });

  testWidgets('Submitting form with valid data updates product and reflects in ProductsBloc', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final productsBloc = InjectionContainer.createProductsBloc();

    await tester.pumpWidget(
      BlocProvider<ProductsBloc>.value(
        value: productsBloc,
        child: const MaterialApp(
          home: EditProductPage(product: sampleProduct),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Clear name -> trigger validation error
    final nameFinder = find.byType(TextField).first;
    await tester.enterText(nameFinder, '');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Product'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter product name'), findsOneWidget);

    // Enter new name and price
    await tester.enterText(nameFinder, 'A4 Deluxe Paper');
    await tester.pumpAndSettle();

    final priceFinder = find.widgetWithText(TextField, '400.00');
    await tester.enterText(priceFinder, '480.00');
    await tester.pumpAndSettle();

    // Tap Save Product
    await tester.tap(find.text('Save Product'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify state in bloc has updated product
    expect(productsBloc.state, isA<ProductsLoadedState>());
    final state = productsBloc.state as ProductsLoadedState;
    final updated = state.allProducts.firstWhere((p) => p.id == 'prod_1');
    expect(updated.name, 'A4 Deluxe Paper');
    expect(updated.price, 480.0);
  });

  testWidgets('EditProductPage renders properly on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<ProductsBloc>(
        create: (_) => InjectionContainer.createProductsBloc(),
        child: const MaterialApp(
          home: EditProductPage(product: sampleProduct),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Edit Product'), findsOneWidget);
    expect(find.text('Update your catalogue'), findsOneWidget);
    expect(find.text('₹400'), findsOneWidget);
    expect(find.text('Product name'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Save Product'), findsOneWidget);
  });

  testWidgets('ItemDetailsPage renders quantity and tax details', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const MaterialApp(home: ItemDetailsPage(product: sampleProduct, initialQuantity: '5')));
    await tester.pumpAndSettle();

    expect(find.text('Item Details'), findsOneWidget);
    expect(find.text('Quantity, price & taxes'), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('42 packs in stock'), findsOneWidget);
    expect(find.text('Quantity'), findsOneWidget);
    expect(find.text('Rate per pack'), findsOneWidget);
    expect(find.text('Item discount'), findsOneWidget);
    expect(find.text('GST rate'), findsOneWidget);
    expect(find.text('Taxable amount'), findsOneWidget);
    expect(find.text('₹2,000.00'), findsOneWidget);
    expect(find.text('GST'), findsOneWidget);
    expect(find.text('₹360.00'), findsOneWidget);
    expect(find.text('Save Item'), findsOneWidget);
  });

  testWidgets('ProductDetailsPage renders real stock activity and AdjustStock flow', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final productsBloc = InjectionContainer.createProductsBloc();
    addTearDown(productsBloc.close);

    await tester.pumpWidget(
      BlocProvider<ProductsBloc>.value(
        value: productsBloc,
        child: const MaterialApp(
          home: ProductDetailsPage(product: sampleProduct),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Product Details'), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsNWidgets(2));
    expect(find.text('₹400'), findsOneWidget);
    expect(find.text('Selling price / pack · Before GST'), findsOneWidget);
    expect(find.text('Category'), findsOneWidget);
    expect(find.text('Available stock'), findsOneWidget);
    expect(find.text('42 packs'), findsOneWidget);
    expect(find.text('Low-stock threshold'), findsOneWidget);
    expect(find.text('5 packs'), findsOneWidget);
    expect(find.text('GST rate'), findsOneWidget);
    expect(find.text('Stock activity'), findsOneWidget);
    expect(find.text('No stock activity recorded yet.'), findsOneWidget);
    expect(find.text('Adjust Stock'), findsOneWidget);
    expect(find.text('Edit Product'), findsOneWidget);

    await tester.tap(find.text('Adjust Stock'));
    await tester.pumpAndSettle();

    expect(find.text('Adjust Stock'), findsOneWidget);
    expect(find.text('Packs currently in stock'), findsOneWidget);
    expect(find.text('Adjustment type'), findsOneWidget);
    expect(find.text('Add stock'), findsOneWidget);
    expect(find.text('Quantity'), findsOneWidget);
    expect(find.text('Reason'), findsOneWidget);
    expect(find.text('Reference / note'), findsOneWidget);
    await tester.enterText(find.byType(TextField).at(1), '10');
    await tester.enterText(find.byType(TextField).at(2), 'Purchase replenishment');
    await tester.pumpAndSettle();
    expect(find.text('Stock after adjustment'), findsOneWidget);
    expect(find.text('52 packs'), findsOneWidget);
    expect(find.text('Save Stock'), findsOneWidget);

    await tester.tap(find.text('Save Stock'));
    await tester.pumpAndSettle();

    expect(find.text('Stock Updated'), findsOneWidget);
    expect(find.text('52'), findsOneWidget);
    expect(find.text('10 packs'), findsOneWidget);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('52 packs'), findsOneWidget);
    expect(find.text('Purchase replenishment'), findsOneWidget);
    expect(find.text('+10'), findsOneWidget);
  });

  testWidgets('DeleteProductPage confirms catalogue removal', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const MaterialApp(home: DeleteProductPage(product: sampleProduct)));
    await tester.pumpAndSettle();

    expect(find.text('Delete Product'), findsNWidgets(2));
    expect(find.text('Confirm catalogue change'), findsOneWidget);
    expect(find.text('Delete A4 Copier Paper?'), findsOneWidget);
    expect(find.text('This product will no longer appear when adding new bill items. Existing invoices keep their original item details.'), findsOneWidget);
    expect(find.text('Current stock'), findsOneWidget);
    expect(find.text('42 packs'), findsOneWidget);
    expect(find.text('Keep Product'), findsOneWidget);
  });

  testWidgets('Navigating from ProductsPage to EditProductPage and canceling works', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Navigate to Products tab (index 3)
    await tester.tap(find.byIcon(Icons.inventory_2_outlined));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.textContaining('Stock value'), findsOneWidget);

    // Find and tap edit button for A4 Copier Paper
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Now on EditProductPage
    expect(find.text('Edit Product'), findsOneWidget);
    expect(find.text('Update your catalogue'), findsOneWidget);
    expect(find.text('₹400'), findsOneWidget);

    // Tap Cancel
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Returned to ProductsPage
    expect(find.textContaining('Stock value'), findsOneWidget);
  });
}
