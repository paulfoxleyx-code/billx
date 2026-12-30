import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/category_products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/quick_counter_bill_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      productsDataSourceParam: ProductsMockDataSource(
        initialProducts: testQuickBillVegProducts,
      ),
    );
  });

  tearDown(() {});

  Widget buildPage({
    BusinessType? businessType,
    String? category,
  }) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<QuickBillBloc>(
          create: (_) => InjectionContainer.createQuickBillBloc(),
        ),
        BlocProvider<ProductsBloc>(
          create: (_) => InjectionContainer.createProductsBloc(),
        ),
      ],
      child: MaterialApp(
        home: AddProductsPage(
          initialBusinessType: businessType,
          initialCategory: category,
        ),
      ),
    );
  }

  Future<void> pumpPage(
    WidgetTester tester, {
    Size size = const Size(390, 844),
    BusinessType? businessType,
    String? category,
  }) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(
      buildPage(businessType: businessType, category: category),
    );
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

  testWidgets(
      'renders IT services dynamic categories and banners for Services model',
      (tester) async {
    await pumpPage(
      tester,
      businessType: BusinessType.services,
      category: 'IT, Creative, Freelance & Web',
    );

    // Dynamic headers for Services model
    expect(find.text('Featured Services'), findsOneWidget);
    expect(find.text('Web & Software Development'), findsOneWidget);
    expect(find.text('Design & Marketing Services'), findsOneWidget);

    // IT Categories
    expect(find.text('Web Development'), findsOneWidget);
    expect(find.text('Mobile App Dev'), findsOneWidget);
    expect(find.text('UI/UX Design'), findsOneWidget);
    expect(find.text('Digital Marketing'), findsOneWidget);

    // Does NOT render Salon/Spa hardcoded items
    expect(find.text('Hair & Scalp Specialist'), findsNothing);
    expect(find.text('Glow & Bridal Facials'), findsNothing);
    expect(find.text("Men's Styling"), findsNothing);
    expect(find.text('Glow Facials'), findsNothing);
  });

  testWidgets(
      'tapping category badge opens category picker sheet and switches category',
      (tester) async {
    await pumpPage(
      tester,
      businessType: BusinessType.services,
      category: 'IT, Creative, Freelance & Web',
    );

    // Initial IT category
    expect(find.text('Web & Software Development'), findsOneWidget);

    // Tap the category badge
    await tester.tap(find.text('IT, Creative, Freelance & Web'));
    await tester.pumpAndSettle();

    // Verify modal bottom sheet opened
    expect(find.text('Select Service Category'), findsOneWidget);
    expect(find.text('Salon & Spa Services'), findsOneWidget);
    expect(find.text('Repair & Maintenance (Auto/Home)'), findsOneWidget);

    // Select Salon & Spa Services
    await tester.tap(find.text('Salon & Spa Services'));
    await tester.pumpAndSettle();

    // Verify category switched to Salon & Spa
    expect(find.text('Hair Styling & Treatments'), findsOneWidget);
    expect(find.text('Facial, Skin & Wellness'), findsOneWidget);
    expect(find.text("Men's Styling"), findsOneWidget);
    expect(find.text('Glow Facials'), findsOneWidget);

    // IT items should no longer be present
    expect(find.text('Web & Software Development'), findsNothing);
  });
}
