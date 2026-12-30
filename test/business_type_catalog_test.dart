import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/data/datasources/quick_bill_mock_datasource.dart';
import 'package:billx/features/quick_bill/data/models/bill_product_item_model.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/quick_counter_bill_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      productsDataSourceParam: ProductsMockDataSource(
        initialProducts: [
          ...testSalonServices,
          ...testGroceryProducts,
          ...testElectronicsProducts,
        ],
      ),
    );
  });

  tearDown(() {});

  Widget buildTestApp({
    BusinessType? initialBusinessType,
    String? initialCategory,
  }) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<QuickBillBloc>(
          create: (_) => InjectionContainer.createQuickBillBloc(),
        ),
        BlocProvider<ProductsBloc>(
          create: (_) => InjectionContainer.createProductsBloc(),
        ),
        BlocProvider<AccountBloc>(
          create: (_) => InjectionContainer.createAccountBloc(),
        ),
      ],
      child: MaterialApp(
        home: AddProductsPage(
          initialBusinessType: initialBusinessType,
          initialCategory: initialCategory,
        ),
      ),
    );
  }

  group('Dynamic Catalog by Business Type Tests', () {
    testWidgets(
      'Services catalog displays salon services with distinct formatting and subcategories',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildTestApp(
            initialBusinessType: BusinessType.services,
            initialCategory: 'Salon, Spa & Personal Care',
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // Verify Salon & Spa services are displayed
        expect(find.text("Men's Classic Haircut & Style"), findsOneWidget);
        expect(find.text("Hydra-Glow Deep Cleanse Facial"), findsOneWidget);

        // Verify distinct Service formatting: duration badge, specialist, rate per session
        expect(find.text('30 mins'), findsWidgets);
        expect(find.text('Senior Barber'), findsOneWidget);
        expect(find.text('/ session'), findsWidgets);

        // Verify search filters catalog for services
        await tester.enterText(find.byType(TextField), 'Facial');
        await tester.pumpAndSettle();

        expect(find.text("Hydra-Glow Deep Cleanse Facial"), findsOneWidget);
        expect(find.text("Men's Classic Haircut & Style"), findsNothing);
      },
    );

    testWidgets(
      'Grocery catalog displays supermarket items with MRP strikethrough, savings and units',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        InjectionContainer.init(
          productsDataSourceParam: ProductsMockDataSource(
            initialProducts: testGroceryProducts,
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            initialBusinessType: BusinessType.vendor,
            initialCategory: 'Grocery & Supermarket',
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // Verify Grocery products are displayed
        expect(find.text('Daawat Basmati Rice'), findsOneWidget);
        expect(find.text('Amul Taaza Fresh Milk'), findsOneWidget);

        // Verify distinct Retail formatting: unit, stock, MRP discount badge
        expect(find.textContaining('Unit: 1 kg • Stock: 50'), findsOneWidget);
        expect(find.text('SAVE ₹40'), findsOneWidget);

        // Verify search filters catalog for grocery
        await tester.enterText(find.byType(TextField), 'Milk');
        await tester.pumpAndSettle();

        expect(find.text('Amul Taaza Fresh Milk'), findsOneWidget);
        expect(find.text('Daawat Basmati Rice'), findsNothing);
      },
    );

    testWidgets(
      'Quick Bill interactive selection: + ADD button morphs to stepper and sticky floating bar appears',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildTestApp(
            initialBusinessType: BusinessType.services,
            initialCategory: 'Salon, Spa & Personal Care',
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // Add a service item
        final addHaircutFinder = find.byTooltip("Increase Men's Classic Haircut & Style");
        expect(addHaircutFinder, findsOneWidget);
        await tester.scrollUntilVisible(
          addHaircutFinder,
          500.0,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(addHaircutFinder);
        await tester.pumpAndSettle();

        // Verify Quick Bill sticky bottom bar is now visible
        expect(find.text('View Bill'), findsOneWidget);
        expect(find.textContaining('SERVICES'), findsOneWidget);
        expect(find.textContaining("Men's Classic Haircut"), findsWidgets);

        // Decrement button should now be active
        final decHaircutFinder = find.byTooltip("Decrease Men's Classic Haircut & Style");
        expect(decHaircutFinder, findsOneWidget);
      },
    );

    testWidgets(
      'AddProductsPage displays single selected business type without switcher pills',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        // When opened with Salon/Services business type
        await tester.pumpWidget(
          buildTestApp(
            initialBusinessType: BusinessType.services,
            initialCategory: 'Salon, Spa & Personal Care',
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // Shows Salon & Spa services
        expect(find.text("Men's Classic Haircut & Style"), findsOneWidget);
        expect(find.text('Salon & Spa Services'), findsOneWidget);

        // No grocery items or filter chips
        expect(find.text('Daawat Basmati Rice'), findsNothing);
        expect(find.widgetWithText(FilterChip, 'Grains & Staples'), findsNothing);
      },
    );

    testWidgets(
      'QuickCounterBillPage displays service durations in ProductsSectionCard',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final mockDataSource =
            InjectionContainer.quickBillDataSource as QuickBillMockDataSource;
        mockDataSource.resetDraft(
          products: const [
            BillProductItemModel(
              id: 'srv_1',
              name: "Men's Classic Haircut & Style",
              quantity: 1,
              unitPrice: 350.0,
              isService: true,
              durationMinutes: 30,
            ),
          ],
        );

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<QuickBillBloc>(
                create: (_) => InjectionContainer.createQuickBillBloc(),
              ),
              BlocProvider<ProductsBloc>(
                create: (_) => InjectionContainer.createProductsBloc(),
              ),
              BlocProvider<AccountBloc>(
                create: (_) => InjectionContainer.createAccountBloc(),
              ),
            ],
            child: const MaterialApp(
              home: QuickCounterBillPage(showBackButton: true),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // Verify service item and duration formatting
        expect(find.text('Add / Change'), findsOneWidget);
        expect(find.text("Men's Classic Haircut & Style"), findsOneWidget);
        expect(find.textContaining('30 mins'), findsOneWidget);
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();
      },
    );

    testWidgets(
      'AddProductsPage displays Mobile, Electronics & Computers category badge and products',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        InjectionContainer.init(
          productsDataSourceParam: ProductsMockDataSource(
            initialProducts: testElectronicsProducts,
          ),
        );

        await tester.pumpWidget(
          buildTestApp(
            initialBusinessType: BusinessType.vendor,
            initialCategory: 'Mobile, Electronics & Computers',
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // Category badge displays exact selected name and mobile emoji
        expect(find.text('Mobile, Electronics & Computers'), findsOneWidget);
        expect(find.text('📱'), findsWidgets);

        // Electronics items are displayed
        expect(find.text('Samsung 25W USB-C Fast Charger'), findsOneWidget);
        expect(find.text('Boat Rockerz Bluetooth Earbuds'), findsOneWidget);
        expect(find.text('Logitech B170 Wireless Mouse'), findsOneWidget);

        // Grocery products are NOT displayed
        expect(find.text('Daawat Basmati Rice'), findsNothing);
      },
    );

    testWidgets(
      'AddProductsPage displays Mobile, Electronics & Computers in tablet landscape top bar',
      (tester) async {
        tester.view.physicalSize = const Size(1180, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildTestApp(
            initialBusinessType: BusinessType.vendor,
            initialCategory: 'Mobile, Electronics & Computers',
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // In tablet landscape, badge is positioned beside the search bar
        expect(find.text('Mobile, Electronics & Computers'), findsOneWidget);
        expect(find.text('Search product name or barcode'), findsOneWidget);
        expect(find.text('Mobile Hub &\nFlagships'), findsOneWidget);
        expect(find.text('Mobiles & Accessories'), findsOneWidget);
        expect(find.text('Computers & Peripherals'), findsOneWidget);
      },
    );

    testWidgets(
      'AddProductsPage automatically reads selected business category from AccountBloc preferences',
      (tester) async {
        tester.view.physicalSize = const Size(1180, 820);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final accountBloc = InjectionContainer.createAccountBloc();
        InjectionContainer.init(
          productsDataSourceParam: ProductsMockDataSource(
            initialProducts: testElectronicsProducts,
          ),
        );
        accountBloc.add(
          const SavePreferencesEvent(
            OnboardingPreferences(
              businessType: BusinessType.vendor,
              businessCategory: 'Mobile, Electronics & Computers',
              isOnboardingCompleted: true,
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 100));

        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<QuickBillBloc>(
                create: (_) => InjectionContainer.createQuickBillBloc(),
              ),
              BlocProvider<ProductsBloc>(
                create: (_) => InjectionContainer.createProductsBloc(),
              ),
              BlocProvider<AccountBloc>.value(
                value: accountBloc,
              ),
            ],
            // Open AddProductsPage without initialCategory to verify AccountBloc preferences
            child: const MaterialApp(
              home: AddProductsPage(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // Verify badge dynamically loaded from AccountBloc
        expect(find.text('Mobile, Electronics & Computers'), findsOneWidget);
        expect(find.text('Samsung 25W USB-C Fast Charger'), findsOneWidget);
      },
    );
  });
}
