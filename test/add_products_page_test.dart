import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/account/presentation/pages/account_page.dart';
import 'package:billx/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      productsDataSourceParam: ProductsMockDataSource(
        initialProducts: [
          ...testStationeryProducts,
          testGroceryProducts.first,
        ],
      ),
    );
  });

  tearDown(() {});

  Widget buildPage() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<QuickBillBloc>(
          create: (_) => InjectionContainer.createQuickBillBloc(),
        ),
        BlocProvider<ProductsBloc>(
          create: (_) => InjectionContainer.createProductsBloc(),
        ),
      ],
      child: const MaterialApp(home: AddProductsPage()),
    );
  }

  Future<void> pumpPage(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(buildPage());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  testWidgets('renders Add Products on Mobile 390x844', (tester) async {
    await pumpPage(tester, const Size(390, 844));

    expect(find.text('Add Products'), findsOneWidget);
    expect(find.text('Search product name or barcode'), findsOneWidget);
    expect(find.text('Voice'), findsNothing);
    expect(find.text('Add Product'), findsOneWidget);
    expect(find.text('Scan'), findsNothing);
    expect(find.text('Selected items'), findsOneWidget);
  });

  testWidgets('renders Add Products on Tablet 820x1180', (tester) async {
    await pumpPage(tester, const Size(820, 1180));

    expect(find.text('Add Products'), findsOneWidget);
    expect(find.text('Voice'), findsNothing);
    expect(find.text('Add Product'), findsOneWidget);
    expect(find.text('Scan'), findsNothing);
    expect(find.text('Selected items'), findsOneWidget);
  });

  testWidgets('search filters catalogue and stepper updates selected count',
      (tester) async {
    await pumpPage(tester, const Size(390, 844));

    await tester.enterText(
      find.byType(TextField),
      'pen',
    );
    await tester.pumpAndSettle();

    expect(find.text('Ballpoint Pens'), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsNothing);

    await tester.enterText(find.byType(TextField), '');
    await tester.pumpAndSettle();
    expect(find.text('Selected items'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byTooltip('Increase Hardbound Notebook'),
      500.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Increase Hardbound Notebook'));
    await tester.pumpAndSettle();

    expect(find.text('1 items'), findsOneWidget);
    expect(find.byTooltip('Decrease Hardbound Notebook'), findsOneWidget);
  });

  testWidgets('decrement at zero is disabled', (tester) async {
    await pumpPage(tester, const Size(390, 844));

    expect(find.text('0 items'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.byTooltip('Decrease Hardbound Notebook'),
      500.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Decrease Hardbound Notebook'));
    await tester.pumpAndSettle();
    expect(find.text('0 items'), findsOneWidget);
  });

  testWidgets('opens Add Products from navigation and navigates to Quick Counter Bill and back', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap '+' center action button in bottom dock
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    // First screen is Add Products!
    expect(find.text('Add Products'), findsOneWidget);

    // Add an item to enable View Bill
    await tester.scrollUntilVisible(
      find.byTooltip('Increase Daawat Basmati Rice'),
      500.0,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byTooltip('Increase Daawat Basmati Rice'));
    await tester.pumpAndSettle();

    // Tap View Bill in the bottom bar
    await tester.tap(find.text('View Bill'));
    await tester.pumpAndSettle();

    // Quick Counter Bill screen is shown with the item
    expect(find.text('Quick Counter Bill'), findsOneWidget);
    expect(find.text('Daawat Basmati Rice'), findsOneWidget);

    // Tapping back returns to Add Products
    await tester.tap(find.byIcon(Icons.arrow_back_ios_new));
    await tester.pumpAndSettle();
    expect(find.text('Add Products'), findsOneWidget);
  });

  testWidgets('tapping profile avatar in Add Products navigates to AccountPage', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap '+' center action button in bottom dock (Create Bill)
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    expect(find.text('Add Products'), findsOneWidget);

    // Tap profile avatar
    await tester.tap(find.text('YS'));
    await tester.pumpAndSettle();

    expect(find.byType(AccountPage), findsOneWidget);
  });
}
