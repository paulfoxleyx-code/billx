import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/utils/quantity_formatter.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/products/data/models/product_item_model.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';
import 'package:billx/features/products/presentation/widgets/product_list_tile.dart';
import 'package:billx/features/products/presentation/widgets/quick_add_stock_dialog.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase(NativeDatabase.memory());
    InjectionContainer.initProduction(
      isAuthenticated: true,
      sharedPreferences: prefs,
      db: db,
    );
  });

  tearDown(() async {
    await InjectionContainer.closeDatabase();
  });

  Widget buildProductsTestApp() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AccountBloc>(
          create: (_) => InjectionContainer.createAccountBloc()
            ..add(const LoadAccountEvent()),
        ),
        BlocProvider<ProductsBloc>(
          create: (_) => InjectionContainer.createProductsBloc(),
        ),
      ],
      child: const MaterialApp(
        home: ProductsPage(),
      ),
    );
  }

  group('Catalogue Add Stock option & QuickAddStockDialog', () {
    testWidgets(
      'Tablet Catalogue shows Add Stock, suggests counts, and persists preset & custom quantities to SQLite',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1024, 768));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await InjectionContainer.productsRepository.addProduct(
          const ProductItem(
            id: 'prod_zero_stock',
            name: 'Ruby Matte Lipstick',
            price: 1000,
            unit: 'piece',
            stockQuantity: 0,
            category: 'Cosmetics & Beauty Store',
          ),
        );
        await InjectionContainer.productsRepository.addProduct(
          const ProductItem(
            id: 'prod_existing_stock',
            name: 'Silk Hair Serum',
            price: 500,
            unit: 'Meter',
            stockQuantity: 10,
            category: 'Cosmetics & Beauty Store',
          ),
        );

        await tester.pumpWidget(buildProductsTestApp());
        await tester.pumpAndSettle();

        // Both Catalogue items expose the Add Stock action button.
        final addZeroBtn = find.byKey(
          const ValueKey('product_add_stock_prod_zero_stock'),
        );
        final addExistingBtn = find.byKey(
          const ValueKey('product_add_stock_prod_existing_stock'),
        );
        expect(addZeroBtn, findsOneWidget);
        expect(addExistingBtn, findsOneWidget);
        expect(find.textContaining('0 pieces in stock'), findsOneWidget);
        expect(find.text('₹5,000'), findsOneWidget);

        // 1. Open Add Stock on out-of-stock item and pick suggested preset +10.
        await tester.ensureVisible(addZeroBtn);
        await tester.tap(addZeroBtn);
        await tester.pumpAndSettle();

        expect(find.byType(QuickAddStockDialog), findsOneWidget);
        expect(find.text('+1'), findsOneWidget);
        expect(find.text('+5'), findsOneWidget);
        expect(find.text('+10'), findsOneWidget);
        expect(find.text('+25'), findsOneWidget);
        expect(find.text('+50'), findsOneWidget);
        expect(find.text('+100'), findsOneWidget);
        expect(find.text('Custom'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('quick_add_stock_preset_10')));
        await tester.pumpAndSettle();
        expect(find.text('10 pieces'), findsOneWidget);
        expect(find.text('Add +10'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('quick_add_stock_confirm_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(QuickAddStockDialog), findsNothing);
        expect(find.textContaining('10 pieces in stock'), findsOneWidget);
        expect(find.text('₹15,000'), findsOneWidget);

        // 2. Open Add Stock on second item, choose Custom, validate invalid input, then enter 27.
        await tester.ensureVisible(addExistingBtn);
        await tester.tap(addExistingBtn);
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('quick_add_stock_custom_option')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('quick_add_stock_custom_field')),
          findsOneWidget,
        );

        // Empty confirm shows validation error and keeps dialog open.
        await tester.tap(find.byKey(const ValueKey('quick_add_stock_confirm_btn')));
        await tester.pumpAndSettle();
        expect(
          find.text('Enter a valid quantity greater than 0.'),
          findsOneWidget,
        );

        await tester.enterText(
          find.byKey(const ValueKey('quick_add_stock_custom_field')),
          '27',
        );
        await tester.pumpAndSettle();
        expect(find.text('37 Meters'), findsOneWidget);
        expect(find.text('Add +27'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('quick_add_stock_confirm_btn')));
        await tester.pumpAndSettle();

        expect(find.textContaining('37 Meters in stock'), findsOneWidget);

        // Verify persisted balances and audit ledger in SQLite.
        final all = await InjectionContainer.productsRepository.getProducts();
        final reloadedZero =
            all.firstWhere((p) => p.id == 'prod_zero_stock');
        final reloadedExisting =
            all.firstWhere((p) => p.id == 'prod_existing_stock');
        expect(reloadedZero.stockQuantity, 10);
        expect(reloadedExisting.stockQuantity, 37);

        final zeroMovements = await InjectionContainer.getStockMovementsUseCase(
          'prod_zero_stock',
        );
        expect(zeroMovements.any((m) => m.delta == 10), isTrue);

        final customMovements =
            await InjectionContainer.getStockMovementsUseCase(
          'prod_existing_stock',
        );
        expect(customMovements.any((m) => m.delta == 27), isTrue);
      },
    );

    testWidgets(
      'Mobile Catalogue supports fractional custom stock and hides Add Stock for service items',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await InjectionContainer.saveOnboardingPreferencesUseCase(
          const OnboardingPreferences(
            businessType: BusinessType.both,
            businessCategory: 'Grocery & Supermarket',
          ),
        );
        await InjectionContainer.productsRepository.addProduct(
          const ProductItem(
            id: 'prod_loose_rice',
            name: 'Basmati Rice',
            price: 120,
            unit: 'kg',
            stockQuantity: 4,
            category: 'Grocery & Supermarket',
          ),
        );
        await InjectionContainer.productsRepository.addProduct(
          const ProductItem(
            id: 'svc_delivery',
            name: 'Home Delivery Fee',
            price: 50,
            unit: 'visit',
            stockQuantity: 0,
            isService: true,
            category: 'Grocery & Supermarket',
          ),
        );

        await tester.pumpWidget(buildProductsTestApp());
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('product_add_stock_prod_loose_rice')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('product_add_stock_svc_delivery')),
          findsNothing,
        );

        await tester.tap(
          find.byKey(const ValueKey('product_add_stock_prod_loose_rice')),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('quick_add_stock_custom_option')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('quick_add_stock_custom_field')),
          '2.5',
        );
        await tester.pumpAndSettle();
        expect(find.text('6.5 kgs'), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('quick_add_stock_confirm_btn')));
        await tester.pumpAndSettle();

        final loaded = await InjectionContainer.productsRepository.getProducts();
        final rice = loaded.firstWhere((p) => p.id == 'prod_loose_rice');
        expect(rice.effectiveStockMilli, 6500);
        expect(rice.formattedStockQuantity, '6.5');
      },
    );

    testWidgets('ProductListTile shows Add Stock only when non-service and wired',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Column(
              children: [
                ProductListTile(
                  product: ProductItemModel(
                    id: 'p1',
                    name: 'Cream',
                    price: 200,
                    unit: 'piece',
                    stockQuantity: 3,
                    category: 'Cosmetics',
                  ),
                  onAddStock: () {},
                ),
                ProductListTile(
                  product: ProductItemModel(
                    id: 's1',
                    name: 'Bridal Package',
                    price: 5000,
                    unit: 'session',
                    stockQuantity: 0,
                    isService: true,
                    category: 'Salon & Spa',
                  ),
                  onAddStock: () {},
                ),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('product_add_stock_p1')), findsOneWidget);
      expect(find.byKey(const ValueKey('product_add_stock_s1')), findsNothing);
      expect(QuantityFormatter.scale, 1000);
    });
  });
}
