import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/category_products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/quick_counter_bill_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    ProductsMockDataSource.enableDemoProducts = true;
    InjectionContainer.init();
  });

  tearDown(() {
    ProductsMockDataSource.enableDemoProducts = false;
  });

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

  Future<void> pumpPage(WidgetTester tester, {Size size = const Size(390, 844)}) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(buildPage());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  testWidgets('renders 4-column quick bill category sections on AddProductsPage',
      (tester) async {
    await pumpPage(tester);

    // Section Headers
    expect(find.text('Shop by Store'), findsOneWidget);
    expect(find.text('Fresh items'), findsOneWidget);
    expect(find.text('Grocery & Kitchen'), findsOneWidget);
    expect(find.text('Snacks & drinks'), findsOneWidget);

    // 4-column Category Tiles in Fresh items
    expect(find.text('Fresh Vegetables'), findsOneWidget);
    expect(find.text('Fresh Fruits'), findsOneWidget);
    expect(find.text('Dairy, Bread & Eggs'), findsOneWidget);
    expect(find.text('Meat and Seafood'), findsOneWidget);

    // 4-column Category Tiles in Grocery & Kitchen
    expect(find.text('Atta, Rice and Dal'), findsOneWidget);
    expect(find.text('Masalas & Spices'), findsOneWidget);
    expect(find.text('Oils and Ghee'), findsOneWidget);
    expect(find.text('Cereals & Breakfast'), findsOneWidget);

    // 4-column Category Tiles in Snacks & drinks
    expect(find.text('Biscuits & Cookies'), findsOneWidget);
    expect(find.text('Tea & Coffee'), findsOneWidget);
    expect(find.text('Cold Drinks & Juices'), findsOneWidget);
    expect(find.text('Namkeen & Chips'), findsOneWidget);
  });

  testWidgets('tapping Fresh Vegetables navigates to CategoryProductsPage',
      (tester) async {
    await pumpPage(tester);

    // Tap Fresh Vegetables in the 4-column grid
    await tester.tap(find.text('Fresh Vegetables'));
    await tester.pumpAndSettle();

    // Verify CategoryProductsPage opens
    expect(find.byType(CategoryProductsPage), findsOneWidget);
    expect(find.text('Fresh Vegetables'), findsWidgets);

    // Filter Chips Row removed as requested
    expect(find.text('Veg'), findsNothing);
    expect(find.text('Instant POS Ready'), findsNothing);

    // Left Subcategory Navigation Rail
    expect(find.text('Leafy and Seasonings'), findsOneWidget);
    expect(find.text('Exotic Vegetables'), findsOneWidget);
    expect(find.text('Roots & Daily'), findsOneWidget);

    // Right 2-Column Product Grid
    expect(find.text('Cowpea Beans (Vallipayar Neelan)'), findsOneWidget);
    expect(find.text('Indian Tomato (Nadan Thakali)'), findsOneWidget);
    expect(find.text('Onion (Savala)'), findsOneWidget);
    expect(find.text('Ooty Carrot'), findsOneWidget);

    // Prices and Discounts
    expect(find.text('₹24'), findsOneWidget);
    expect(find.text('20% OFF'), findsWidgets);

    // Tap ADD button on first product
    await tester.tap(find.text('ADD').first);
    await tester.pumpAndSettle();

    // Verify quantity stepper appears
    expect(find.byIcon(Icons.remove), findsOneWidget);
    expect(find.text('1'), findsWidgets);

    // Verify floating Cart bar appears
    expect(find.text('CART'), findsOneWidget);
    expect(find.text('1 ITEM'), findsOneWidget);
    expect(find.text('View Bill'), findsOneWidget);

    // Tapping Back arrow returns to AddProductsPage
    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();

    expect(find.byType(AddProductsPage), findsOneWidget);
  });

  testWidgets('tapping floating cart bar navigates to QuickCounterBillPage',
      (tester) async {
    await pumpPage(tester);

    // Open category and add item
    await tester.tap(find.text('Fresh Vegetables'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('ADD').first);
    await tester.pumpAndSettle();

    // Tap on View Bill / Cart bar
    await tester.tap(find.text('View Bill'));
    await tester.pumpAndSettle();

    // Navigates to Quick Counter Bill with selected item
    expect(find.byType(QuickCounterBillPage), findsOneWidget);
    expect(find.text('Cowpea Beans (Vallipayar Neelan)'), findsOneWidget);
  });

  testWidgets(
      'CategoryProductsPage and AddProductsPage adapt smoothly in Tablet Landscape (1180x820)',
      (tester) async {
    await pumpPage(tester, size: const Size(1180, 820));

    // Landscape 2-column layout renders properly
    expect(find.text('Shop by Store'), findsOneWidget);
    expect(find.text('Frequently Billed Items'), findsOneWidget);
    expect(find.text('Selected items'), findsOneWidget);

    // Tap Fresh Vegetables to open CategoryProductsPage in landscape
    await tester.tap(find.text('Fresh Vegetables'));
    await tester.pumpAndSettle();

    expect(find.byType(CategoryProductsPage), findsOneWidget);
    expect(find.text('Fresh Vegetables'), findsWidgets);
    expect(find.text('Cowpea Beans (Vallipayar Neelan)'), findsOneWidget);
    expect(find.text('Indian Tomato (Nadan Thakali)'), findsOneWidget);

    // Add product in landscape view
    await tester.tap(find.text('ADD').first);
    await tester.pumpAndSettle();

    // Floating cart bar is visible and formatted
    expect(find.text('CART'), findsOneWidget);
    expect(find.text('1 ITEM'), findsOneWidget);
  });
}
