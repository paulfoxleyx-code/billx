import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/cosmetics/domain/entities/cosmetics_metadata.dart';
import 'package:billx/features/cosmetics/domain/services/cosmetics_demo_seed_service.dart';
import 'package:billx/features/cosmetics/presentation/pages/cosmetics_manager_page.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:billx/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:billx/features/parties/domain/entities/party_item.dart';
import 'package:billx/features/parties/presentation/bloc/parties_bloc.dart';
import 'package:billx/features/parties/presentation/pages/add_party_page.dart';
import 'package:billx/features/parties/presentation/pages/party_details_page.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/bloc/products_event.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:billx/features/products/presentation/pages/empty_products_page.dart';
import 'package:billx/features/products/presentation/pages/product_details_page.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_event.dart';
import 'package:billx/features/quick_bill/presentation/pages/quick_counter_bill_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Advances FakeAsync timer ticks so sequential Future.delayed(50ms) mock
/// datasource chains resolve deterministically inside widget tests.
Future<void> _flushTimers(WidgetTester tester, {int ticks = 25}) async {
  for (var i = 0; i < ticks; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
  await tester.pumpAndSettle();
}

Future<AccountBloc> _createAccountBlocWithCategory(
  WidgetTester tester, {
  required BusinessType businessType,
  required String category,
  InventoryCapabilities? caps,
}) async {
  final accountBloc = InjectionContainer.createAccountBloc();
  accountBloc.add(const LoadAccountEvent());
  await _flushTimers(tester, ticks: 5);
  final prefs = OnboardingPreferences(
    businessType: businessType,
    businessCategory: category,
    isOnboardingCompleted: true,
    expiryAlertsEnabled: true,
    inventoryCapabilities: caps ??
        InventoryCapabilities.defaultsFor(
          businessType: businessType,
          category: category,
        ),
    inventoryCapabilitiesCustomized: caps != null,
  );
  accountBloc.add(SavePreferencesEvent(prefs));
  await _flushTimers(tester, ticks: 5);
  return accountBloc;
}

Widget _wrapWithBlocs({
  required AccountBloc accountBloc,
  ProductsBloc? productsBloc,
  PartiesBloc? partiesBloc,
  DashboardBloc? dashboardBloc,
  QuickBillBloc? quickBillBloc,
  required Widget child,
}) {
  return MultiBlocProvider(
    providers: [
      BlocProvider<AccountBloc>.value(value: accountBloc),
      BlocProvider<ProductsBloc>.value(
        value: productsBloc ?? InjectionContainer.createProductsBloc(),
      ),
      BlocProvider<PartiesBloc>.value(
        value: partiesBloc ?? InjectionContainer.createPartiesBloc(),
      ),
      BlocProvider<DashboardBloc>.value(
        value: dashboardBloc ?? InjectionContainer.createDashboardBloc(),
      ),
      BlocProvider<QuickBillBloc>.value(
        value: quickBillBloc ?? InjectionContainer.createQuickBillBloc(),
      ),
    ],
    child: MaterialApp(home: child),
  );
}

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    ProductsMockDataSource.enableDemoProducts = false;
    InjectionContainer.init();
  });

  tearDown(() {
    ProductsMockDataSource.enableDemoProducts = false;
  });

  group('Cosmetics feature gating & capabilities', () {
    test('CosmeticsFeatureGate activates only for Cosmetics vendor/both', () {
      expect(
        CosmeticsFeatureGate.isCosmeticsBusiness(
          businessType: BusinessType.vendor,
          category: 'Cosmetics & Beauty Store',
        ),
        isTrue,
      );
      expect(
        CosmeticsFeatureGate.isCosmeticsBusiness(
          businessType: BusinessType.both,
          category: 'Cosmetics & Beauty Store',
        ),
        isTrue,
      );
      expect(
        CosmeticsFeatureGate.isCosmeticsBusiness(
          businessType: BusinessType.services,
          category: 'Beauty Salon & Makeup',
        ),
        isFalse,
      );
      expect(
        CosmeticsFeatureGate.isCosmeticsBusiness(
          businessType: BusinessType.services,
          category: 'Cosmetics & Beauty Store',
        ),
        isFalse,
      );
      expect(
        CosmeticsFeatureGate.isCosmeticsBusiness(
          businessType: BusinessType.vendor,
          category: 'Grocery & Supermarket',
        ),
        isFalse,
      );
    });

    test('InventoryCapabilities.defaultsFor returns 60d expiry & full cosmetics stack', () {
      final caps = InventoryCapabilities.defaultsFor(
        businessType: BusinessType.vendor,
        category: 'Cosmetics & Beauty Store',
      );
      expect(caps.trackInventory, isTrue);
      expect(caps.trackCostAndMargin, isTrue);
      expect(caps.trackExpiryAndBatches, isTrue);
      expect(caps.expiryAlertDays, 60);
      expect(caps.allowFractionalQuantities, isFalse);
      expect(caps.structuredShrinkageReasons, isTrue);
      expect(caps.enableCycleCountAndShelfLocation, isTrue);
    });

    testWidgets(
      'SelectBusinessTypePage places Cosmetics & Beauty Store under Vendor only',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final accountBloc = InjectionContainer.createAccountBloc()
          ..add(const LoadAccountEvent());
        await tester.pumpWidget(
          BlocProvider<AccountBloc>.value(
            value: accountBloc,
            child: const MaterialApp(home: SelectBusinessTypePage()),
          ),
        );
        await _flushTimers(tester, ticks: 5);

        expect(find.text('Cosmetics & Beauty Store'), findsOneWidget);

        await tester.tap(find.text('Services'));
        await tester.pumpAndSettle();
        expect(find.text('Cosmetics & Beauty Store'), findsNothing);
      },
    );
  });

  group('Cosmetics demo seed & empty products onboarding', () {
    test('CosmeticsDemoSeedService seeds 8 SKUs, batches, customers, testers & advisor tags', () async {
      final first = await CosmeticsDemoSeedService.seedDemoData(
        productsRepository: InjectionContainer.productsRepository,
        partiesRepository: InjectionContainer.partiesRepository,
        metadataStore: InjectionContainer.cosmeticsMetadataStore,
        dashboardRepository: InjectionContainer.dashboardRepository,
      );
      expect(first.productsAdded, 8);
      expect(first.partiesAdded, 2);
      expect(first.tagsAdded, 3);

      final products = await InjectionContainer.getProductsUseCase();
      expect(products.length, 8);
      final metas =
          await InjectionContainer.cosmeticsMetadataStore.getAllProductMetas();
      expect(metas['cos_demo_1']?.brand, 'Lakmé');
      expect(metas['cos_demo_2']?.shadeName, 'Natural Beige 220');

      final batches =
          await InjectionContainer.getProductBatchesUseCase('cos_demo_1');
      expect(batches, isNotEmpty);

      final second = await CosmeticsDemoSeedService.seedDemoData(
        productsRepository: InjectionContainer.productsRepository,
        partiesRepository: InjectionContainer.partiesRepository,
        metadataStore: InjectionContainer.cosmeticsMetadataStore,
      );
      expect(second.productsAdded, 0);
      expect(second.partiesAdded, 0);
    });

    testWidgets(
      'EmptyProductsPage shows Load Cosmetics Demo Data only for Cosmetics stores',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final cosmeticsAcc = await _createAccountBlocWithCategory(
          tester,
          businessType: BusinessType.vendor,
          category: 'Cosmetics & Beauty Store',
        );
        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: cosmeticsAcc,
            child: const EmptyProductsPage(),
          ),
        );
        await _flushTimers(tester, ticks: 10);

        expect(
          find.byKey(const ValueKey('empty_products_load_cosmetics_demo_btn')),
          findsOneWidget,
        );

        await tester.tap(
          find.byKey(const ValueKey('empty_products_load_cosmetics_demo_btn')),
        );
        await _flushTimers(tester, ticks: 65);

        final products = await tester.runAsync(
          () => InjectionContainer.getProductsUseCase(),
        );
        expect(products?.length, 8);

        final groceryAcc = await _createAccountBlocWithCategory(
          tester,
          businessType: BusinessType.vendor,
          category: 'Grocery & Supermarket',
        );
        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: groceryAcc,
            child: const EmptyProductsPage(),
          ),
        );
        await _flushTimers(tester, ticks: 10);

        expect(
          find.byKey(const ValueKey('empty_products_load_cosmetics_demo_btn')),
          findsNothing,
        );
      },
    );
  });

  group('Cosmetics strict UI gating across forms, catalog & testers', () {
    testWidgets(
      'AddProductPage renders cosmetics SKU fields only for Cosmetics business',
      (tester) async {
        tester.view.physicalSize = const Size(840, 1200);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final groceryAcc = await _createAccountBlocWithCategory(
          tester,
          businessType: BusinessType.vendor,
          category: 'Grocery & Supermarket',
        );
        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: groceryAcc,
            child: const AddProductPage(
              businessType: BusinessType.vendor,
              category: 'Grocery & Supermarket',
            ),
          ),
        );
        await _flushTimers(tester, ticks: 8);
        expect(
          find.byKey(const ValueKey('cosmetics_product_fields_section')),
          findsNothing,
        );

        final cosmeticsAcc = await _createAccountBlocWithCategory(
          tester,
          businessType: BusinessType.vendor,
          category: 'Cosmetics & Beauty Store',
        );
        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: cosmeticsAcc,
            child: const AddProductPage(
              businessType: BusinessType.vendor,
              category: 'Cosmetics & Beauty Store',
            ),
          ),
        );
        await _flushTimers(tester, ticks: 8);
        expect(
          find.byKey(const ValueKey('cosmetics_product_fields_section')),
          findsOneWidget,
        );
        expect(find.byKey(const ValueKey('cosmetics_brand_field')), findsOneWidget);
        expect(find.byKey(const ValueKey('cosmetics_shade_field')), findsOneWidget);
        expect(
          find.byKey(const ValueKey('cosmetics_pack_size_field')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ProductsPage displays brand/shade badges & filters by brand when Cosmetics is active',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.runAsync(
          () => CosmeticsDemoSeedService.seedDemoData(
            productsRepository: InjectionContainer.productsRepository,
            partiesRepository: InjectionContainer.partiesRepository,
            metadataStore: InjectionContainer.cosmeticsMetadataStore,
          ),
        );

        final cosmeticsAcc = await _createAccountBlocWithCategory(
          tester,
          businessType: BusinessType.vendor,
          category: 'Cosmetics & Beauty Store',
        );
        final productsBloc = InjectionContainer.createProductsBloc()
          ..add(const LoadProductsEvent());
        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: cosmeticsAcc,
            productsBloc: productsBloc,
            child: const ProductsPage(),
          ),
        );
        await _flushTimers(tester, ticks: 12);

        expect(
          find.byKey(const ValueKey('products_cosmetics_manager_btn')),
          findsOneWidget,
        );
        expect(find.textContaining('Natural Beige 220'), findsOneWidget);

        productsBloc.add(const SearchProductsEvent('Natural Beige'));
        await _flushTimers(tester, ticks: 5);
        expect(
          find.text('Maybelline Fit Me Matte Foundation'),
          findsOneWidget,
        );
        expect(find.text('Plum Green Tea Renewed Clarity Gel'), findsNothing);
      },
    );

    testWidgets(
      'ProductDetailsPage issues 1 Unit as Counter Tester, reduces stock & logs audit entry',
      (tester) async {
        tester.view.physicalSize = const Size(412, 1000);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.runAsync(
          () => CosmeticsDemoSeedService.seedDemoData(
            productsRepository: InjectionContainer.productsRepository,
            partiesRepository: InjectionContainer.partiesRepository,
            metadataStore: InjectionContainer.cosmeticsMetadataStore,
          ),
        );

        final allProducts = await tester.runAsync(
          () => InjectionContainer.getProductsUseCase(),
        );
        final lipstick = allProducts!.firstWhere((p) => p.id == 'cos_demo_1');
        final initialStock = lipstick.stockQuantity;

        final cosmeticsAcc = await _createAccountBlocWithCategory(
          tester,
          businessType: BusinessType.vendor,
          category: 'Cosmetics & Beauty Store',
        );
        final productsBloc = InjectionContainer.createProductsBloc()
          ..add(const LoadProductsEvent());

        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: cosmeticsAcc,
            productsBloc: productsBloc,
            child: ProductDetailsPage(product: lipstick),
          ),
        );
        await _flushTimers(tester, ticks: 12);

        expect(
          find.byKey(const ValueKey('product_cosmetics_meta_card')),
          findsOneWidget,
        );
        final btnFinder = find.byKey(const ValueKey('issue_counter_tester_btn'));
        await tester.ensureVisible(btnFinder);
        await tester.tap(btnFinder);
        await _flushTimers(tester, ticks: 12);

        final updatedProducts = await tester.runAsync(
          () => InjectionContainer.getProductsUseCase(),
        );
        final updatedLipstick = updatedProducts!.firstWhere(
          (p) => p.id == 'cos_demo_1',
        );
        expect(updatedLipstick.stockQuantity, initialStock - 1);

        final meta = await tester.runAsync(
          () => InjectionContainer.cosmeticsMetadataStore.getProductMeta(
            'cos_demo_1',
          ),
        );
        expect(meta?.testerUnits, 3);
      },
    );
  });

  group('CosmeticsManagerPage, Dashboard, Billing & Party CRM', () {
    testWidgets(
      'CosmeticsManagerPage renders KPIs, advisors, and applies 20% clearance discount',
      (tester) async {
        tester.view.physicalSize = const Size(1100, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.runAsync(
          () => CosmeticsDemoSeedService.seedDemoData(
            productsRepository: InjectionContainer.productsRepository,
            partiesRepository: InjectionContainer.partiesRepository,
            metadataStore: InjectionContainer.cosmeticsMetadataStore,
          ),
        );

        final cosmeticsAcc = await _createAccountBlocWithCategory(
          tester,
          businessType: BusinessType.vendor,
          category: 'Cosmetics & Beauty Store',
        );

        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: cosmeticsAcc,
            child: const CosmeticsManagerPage(),
          ),
        );
        await _flushTimers(tester, ticks: 20);

        expect(
          find.byKey(const ValueKey('cosmetics_manager_kpi_grid')),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('cosmetics_manager_brand_section')),
          findsOneWidget,
        );
        expect(find.text('Ananya Sharma'), findsOneWidget);
        expect(find.text('Riya Verma'), findsOneWidget);

        final clearanceBtn = find.byKey(
          const ValueKey('cosmetics_clearance_btn_cos_demo_1'),
        );
        await tester.ensureVisible(clearanceBtn);
        await tester.tap(clearanceBtn);
        await _flushTimers(tester, ticks: 20);

        final refreshed = await tester.runAsync(
          () => InjectionContainer.getProductsUseCase(),
        );
        final cos1 = refreshed!.firstWhere((p) => p.id == 'cos_demo_1');
        expect(cos1.price, 399);
      },
    );

    testWidgets(
      'Dashboard, QuickCounterBill & Party screens gate Cosmetics modules strictly',
      (tester) async {
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final groceryAcc = await _createAccountBlocWithCategory(
          tester,
          businessType: BusinessType.vendor,
          category: 'Grocery & Supermarket',
        );
        final dashboardBloc = InjectionContainer.createDashboardBloc()
          ..add(const LoadDashboardDataEvent());
        final quickBillBloc = InjectionContainer.createQuickBillBloc()
          ..add(const LoadQuickBillEvent());

        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: groceryAcc,
            dashboardBloc: dashboardBloc,
            quickBillBloc: quickBillBloc,
            child: const DashboardPage(),
          ),
        );
        await _flushTimers(tester, ticks: 8);
        expect(
          find.byKey(const ValueKey('dashboard_cosmetics_manager_card')),
          findsNothing,
        );

        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: groceryAcc,
            quickBillBloc: quickBillBloc,
            child: const QuickCounterBillPage(),
          ),
        );
        await _flushTimers(tester, ticks: 8);
        expect(
          find.byKey(const ValueKey('quick_bill_cosmetics_advisor_card')),
          findsNothing,
        );

        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: groceryAcc,
            child: const AddPartyPage(),
          ),
        );
        await _flushTimers(tester, ticks: 5);
        expect(
          find.byKey(const ValueKey('party_cosmetics_profile_section')),
          findsNothing,
        );

        final cosmeticsAcc = await _createAccountBlocWithCategory(
          tester,
          businessType: BusinessType.vendor,
          category: 'Cosmetics & Beauty Store',
        );

        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: cosmeticsAcc,
            dashboardBloc: dashboardBloc,
            child: const DashboardPage(),
          ),
        );
        await _flushTimers(tester, ticks: 8);
        expect(
          find.byKey(const ValueKey('dashboard_cosmetics_manager_card')),
          findsOneWidget,
        );

        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: cosmeticsAcc,
            quickBillBloc: quickBillBloc,
            child: const QuickCounterBillPage(),
          ),
        );
        await _flushTimers(tester, ticks: 8);
        expect(
          find.byKey(const ValueKey('quick_bill_cosmetics_advisor_card')),
          findsOneWidget,
        );
        expect(find.text('Ananya Sharma'), findsOneWidget);

        await tester.pumpWidget(
          _wrapWithBlocs(
            accountBloc: cosmeticsAcc,
            child: const PartyDetailsPage(
              party: PartyItem(
                id: 'cos_cust_check',
                name: 'Anjali Rao',
                phoneNumber: '+91 90000 12345',
                initials: 'AR',
                balance: 0,
                status: PartyStatus.settled,
              ),
            ),
          ),
        );
        await _flushTimers(tester, ticks: 5);
        expect(
          find.byKey(const ValueKey('party_details_cosmetics_card')),
          findsOneWidget,
        );
      },
    );
  });
}
