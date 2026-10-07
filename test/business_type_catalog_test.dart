import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/data/datasources/quick_bill_mock_datasource.dart';
import 'package:billx/features/quick_bill/data/models/bill_product_item_model.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/quick_counter_bill_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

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
      },
    );
  });
}
