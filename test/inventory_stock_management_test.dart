import 'dart:io';

import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/backup/excel/excel_backup_importer.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/notifications/app_notification_manager.dart';
import 'package:billx/core/services/notifications/firebase_notification_service.dart';
import 'package:billx/core/services/notifications/local_notification_service.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/account/presentation/bloc/account_state.dart';
import 'package:billx/features/account/presentation/pages/notifications_page.dart';
import 'package:billx/features/products/data/models/product_item_model.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:billx/features/products/presentation/pages/adjust_stock_page.dart';
import 'package:billx/features/products/presentation/pages/edit_product_page.dart';
import 'package:billx/features/products/presentation/pages/product_details_page.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';
import 'package:billx/features/quick_bill/data/models/bill_product_item_model.dart';
import 'package:billx/features/quick_bill/data/models/customer_selection_model.dart';
import 'package:billx/features/quick_bill/data/models/quick_bill_draft_model.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_draft.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/quick_counter_bill_page.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SpyNotificationManager extends AppNotificationManager {
  final List<({String name, int remaining})> lowStockCalls = [];

  _SpyNotificationManager()
      : super(
          localService: LocalNotificationService(),
          firebaseService: FirebaseNotificationService(LocalNotificationService()),
        );

  @override
  Future<void> notifyLowStock({
    required String productName,
    required int remainingStock,
    int? productId,
  }) async {
    lowStockCalls.add((name: productName, remaining: remainingStock));
  }
}

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await InjectionContainer.closeDatabase();
  });

  group('Database StockMovements & Strict Stock Guards', () {
    test('adjustStockTransaction persists additions, removals, and rejects negative stock', () async {
      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('prod_adj'),
          name: drift.Value('Printer Ink'),
          priceMinor: drift.Value(50000),
          unit: drift.Value('bottle'),
          stockQuantity: drift.Value(10),
          lowStockThreshold: drift.Value(3),
        ),
      );

      final added = await db.adjustStockTransaction(
        productId: 'prod_adj',
        delta: 15,
        reason: 'Supplier delivery',
        note: 'PO-101',
      );
      expect(added.stockQuantity, 25);

      final removed = await db.adjustStockTransaction(
        productId: 'prod_adj',
        delta: -5,
        reason: 'Damaged',
      );
      expect(removed.stockQuantity, 20);

      await expectLater(
        () => db.adjustStockTransaction(
          productId: 'prod_adj',
          delta: -25,
          reason: 'Write-off',
        ),
        throwsA(isA<InsufficientStockException>()),
      );

      final afterFailed = (await db.getProductById('prod_adj'))!;
      expect(afterFailed.stockQuantity, 20);

      final details = await db.getStockMovementDetailsForProduct('prod_adj');
      expect(details, hasLength(2));
      expect(details[0].movement.delta, -5);
      expect(details[0].movement.reason, 'Damaged');
      expect(details[0].movement.balanceAfter, 20);
      expect(details[1].movement.delta, 15);
      expect(details[1].movement.reason, 'Supplier delivery · PO-101');
      expect(details[1].movement.balanceAfter, 25);
    });

    test('createBillTransaction strictly blocks overselling physical products and allows services', () async {
      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('prod_limited'),
          name: drift.Value('USB Drive'),
          priceMinor: drift.Value(40000),
          stockQuantity: drift.Value(2),
        ),
      );
      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('svc_zero'),
          name: drift.Value('PC Diagnostics'),
          priceMinor: drift.Value(50000),
          stockQuantity: drift.Value(0),
          isService: drift.Value(true),
        ),
      );

      await expectLater(
        () => db.createBillTransaction(
          CreateBillRequest(
            series: 'INV',
            clientName: 'Buyer',
            invoiceDate: DateTime(2026, 12, 10),
            subtotalMinor: 120000,
            totalMinor: 120000,
            amountPaidMinor: 120000,
            paymentMethod: 'CASH',
            items: const [
              BillLineInput(
                productId: 'prod_limited',
                description: 'USB Drive',
                quantity: 3,
                unitPriceMinor: 40000,
                lineTotalMinor: 120000,
              ),
            ],
          ),
        ),
        throwsA(isA<InsufficientStockException>()),
      );

      // Rolled back cleanly
      expect(await db.getAllInvoices(), isEmpty);
      expect((await db.getProductById('prod_limited'))!.stockQuantity, 2);

      // Valid sale of 2 units + service with 0 stock succeeds and records invoice link
      final inv = await db.createBillTransaction(
        CreateBillRequest(
          series: 'INV',
          clientName: 'Buyer',
          invoiceDate: DateTime(2026, 12, 10),
          subtotalMinor: 130000,
          totalMinor: 130000,
          amountPaidMinor: 130000,
          paymentMethod: 'CASH',
          items: const [
            BillLineInput(
              productId: 'prod_limited',
              description: 'USB Drive',
              quantity: 2,
              unitPriceMinor: 40000,
              lineTotalMinor: 80000,
            ),
            BillLineInput(
              productId: 'svc_zero',
              description: 'PC Diagnostics',
              quantity: 1,
              isService: true,
              unitPriceMinor: 50000,
              lineTotalMinor: 50000,
            ),
          ],
        ),
      );

      expect((await db.getProductById('prod_limited'))!.stockQuantity, 0);
      final details = await db.getStockMovementDetailsForProduct('prod_limited');
      expect(details, hasLength(1));
      expect(details.single.invoiceNumber, inv.invoiceNumber);
      expect(details.single.movement.delta, -2);
    });
  });

  group('Low-Stock Alerts, Preferences & QuickBill Enforcement', () {
    test('QuickBillLocalDataSource blocks overselling and fires low-stock alert respecting toggle', () async {
      final spy = _SpyNotificationManager();
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );
      InjectionContainer.notificationManager = spy;

      await InjectionContainer.productsDataSource.addProduct(
        const ProductItemModel(
          id: 'prod_tea',
          name: 'Assam Tea 1kg',
          price: 300.0,
          unit: 'pack',
          stockQuantity: 6,
          lowStockThreshold: 4,
          category: 'Grocery',
        ),
      );

      // Trying to add 7 to cart throws InsufficientStockException
      await expectLater(
        () => InjectionContainer.quickBillDataSource.updateProductQuantity(
          'prod_tea',
          7,
        ),
        throwsA(isA<InsufficientStockException>()),
      );

      // Selling 3 leaves 3 (<= threshold 4) -> triggers alert when enabled
      final draft = QuickBillDraftModel(
        invoiceNumber: 'INV-1',
        date: DateTime(2026, 12, 10),
        customer: const CustomerSelectionModel(
          id: 'cust_walkin',
          name: 'Walk-in Customer',
          description: 'Cash',
          isWalkIn: true,
        ),
        products: const [
          BillProductItemModel(
            id: 'prod_tea',
            name: 'Assam Tea 1kg',
            quantity: 3,
            unitPrice: 300.0,
          ),
        ],
        paymentMethod: PaymentMethodType.cash,
        gstPercentage: 0.0,
      );

      await InjectionContainer.quickBillDataSource.saveBill(draft);
      expect(spy.lowStockCalls, hasLength(1));
      expect(spy.lowStockCalls.single.name, 'Assam Tea 1kg');
      expect(spy.lowStockCalls.single.remaining, 3);

      // Disable low-stock alerts in preferences and sell 1 more
      await InjectionContainer.preferencesLocalDataSource.savePreferences(
        const OnboardingPreferences(lowStockAlertsEnabled: false),
      );
      spy.lowStockCalls.clear();

      await InjectionContainer.quickBillDataSource.saveBill(
        QuickBillDraftModel(
          invoiceNumber: 'INV-2',
          date: DateTime(2026, 12, 10),
          customer: draft.customer,
          products: const [
            BillProductItemModel(
              id: 'prod_tea',
              name: 'Assam Tea 1kg',
              quantity: 1,
              unitPrice: 300.0,
            ),
          ],
          paymentMethod: PaymentMethodType.cash,
          gstPercentage: 0.0,
        ),
      );
      expect(spy.lowStockCalls, isEmpty);
    });

    test('ExcelBackupExporter and ExcelBackupImporter round-trip lowStockAlertsEnabled', () async {
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );
      await InjectionContainer.preferencesLocalDataSource.savePreferences(
        const OnboardingPreferences(
          lowStockAlertsEnabled: false,
          isOnboardingCompleted: true,
        ),
      );

      final exporter = ExcelBackupExporter(
        getDatabase: () async => db,
        getSharedPreferences: () async => prefs,
        getAppVersion: () => '1.0.0',
        useIsolate: false,
      );
      final exported = await exporter.exportBytes();

      final tempDir = await Directory.systemTemp.createTemp('billx_inv_backup_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final targetPrefs = await SharedPreferences.getInstance();
      await targetPrefs.clear();
      final importer = ExcelBackupImporter(
        getDatabase: () async => db,
        getSharedPreferences: () async => targetPrefs,
        getBackupsDirectory: () async => tempDir,
        getLogosDirectory: () async => tempDir,
        useIsolate: false,
      );
      final result = await importer.restoreBytes(
        exported.bytes,
        savePreRestoreSnapshotIfNeeded: false,
      );
      expect(result.totalRowsRestored, greaterThanOrEqualTo(0));

      final restoredPrefs =
          await PreferencesLocalDataSourceImpl(targetPrefs).getPreferences();
      expect(restoredPrefs.lowStockAlertsEnabled, isFalse);
    });

    testWidgets('NotificationsPage persists lowStockAlertsEnabled via AccountBloc', (tester) async {
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );
      await InjectionContainer.preferencesLocalDataSource.setAuthenticated(true);
      final accountBloc = InjectionContainer.createAccountBloc();
      addTearDown(accountBloc.close);
      accountBloc.add(const LoadAccountEvent());
      await accountBloc.stream.firstWhere((s) => s is AccountLoadedState);

      await tester.pumpWidget(
        BlocProvider<AccountBloc>.value(
          value: accountBloc,
          child: const MaterialApp(home: NotificationsPage()),
        ),
      );
      await tester.pumpAndSettle();

      // Low stock alerts switch is 4th Switch (index 3)
      final lowStockSwitch = find.byType(Switch).at(3);
      await tester.ensureVisible(lowStockSwitch);
      await tester.tap(lowStockSwitch);
      await tester.pumpAndSettle();

      final loaded = accountBloc.state as AccountLoadedState;
      expect(loaded.preferences.lowStockAlertsEnabled, isFalse);
      final persisted =
          await InjectionContainer.preferencesLocalDataSource.getPreferences();
      expect(persisted.lowStockAlertsEnabled, isFalse);
    });
  });

  group('UI Inventory & Quick Bill Integration', () {
    Widget wrapWithProductionBlocs(Widget child) {
      return MultiBlocProvider(
        providers: [
          BlocProvider<AccountBloc>(
            create: (_) => InjectionContainer.createAccountBloc(),
          ),
          BlocProvider<ProductsBloc>(
            create: (_) => InjectionContainer.createProductsBloc(),
          ),
          BlocProvider<QuickBillBloc>(
            create: (_) => InjectionContainer.createQuickBillBloc(),
          ),
        ],
        child: MaterialApp(home: child),
      );
    }

    testWidgets('ProductsPage displays low/out-of-stock badges and Low stock filter works', (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );
      await InjectionContainer.productsDataSource.addProduct(
        const ProductItemModel(
          id: 'p_ok',
          name: 'Healthy Stock Item',
          price: 100,
          unit: 'piece',
          stockQuantity: 25,
          lowStockThreshold: 5,
          category: 'General',
        ),
      );
      await InjectionContainer.productsDataSource.addProduct(
        const ProductItemModel(
          id: 'p_low',
          name: 'Low Alert Item',
          price: 120,
          unit: 'piece',
          stockQuantity: 4,
          lowStockThreshold: 6,
          category: 'General',
        ),
      );
      await InjectionContainer.productsDataSource.addProduct(
        const ProductItemModel(
          id: 'p_out',
          name: 'Zero Stock Item',
          price: 150,
          unit: 'piece',
          stockQuantity: 0,
          lowStockThreshold: 5,
          category: 'General',
        ),
      );

      await tester.pumpWidget(wrapWithProductionBlocs(const ProductsPage()));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('products_low_stock_banner')), findsOneWidget);
      expect(find.text('1 out of stock · 1 low stock'), findsOneWidget);
      expect(find.byKey(const ValueKey('low_stock_filter_chip')), findsOneWidget);
      expect(find.text('Low stock (2)'), findsOneWidget);
      expect(find.text('Out of stock'), findsOneWidget);
      expect(find.text('Low stock'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('low_stock_filter_chip')));
      await tester.pumpAndSettle();

      expect(find.text('Healthy Stock Item'), findsNothing);
      expect(find.text('Low Alert Item'), findsOneWidget);
      expect(find.text('Zero Stock Item'), findsOneWidget);
    });

    testWidgets('AddProductPage & EditProductPage save custom lowStockThreshold', (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );

      await tester.pumpWidget(
        wrapWithProductionBlocs(
          const AddProductPage(
            businessType: BusinessType.vendor,
            category: 'Grocery & Supermarket',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'Custom Threshold Salt');
      await tester.enterText(fields.at(2), '30');

      final thresholdField = find.byKey(
        const ValueKey('add_product_low_stock_threshold'),
      );
      await tester.ensureVisible(thresholdField);
      await tester.enterText(thresholdField, '12');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save & Start Sale'));
      await tester.pumpAndSettle();

      final savedProducts = await InjectionContainer.productsRepository.getProducts();
      expect(savedProducts, hasLength(1));
      expect(savedProducts.single.lowStockThreshold, 12);

      // Edit threshold via EditProductPage
      await tester.pumpWidget(
        wrapWithProductionBlocs(EditProductPage(product: savedProducts.single)),
      );
      await tester.pumpAndSettle();

      final editThresholdField = find.byKey(
        const ValueKey('edit_product_low_stock_threshold'),
      );
      await tester.ensureVisible(editThresholdField);
      await tester.enterText(editThresholdField, '8');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Product'));
      await tester.pumpAndSettle();

      final updated = (await InjectionContainer.productsRepository.getProducts()).single;
      expect(updated.lowStockThreshold, 8);
    });

    testWidgets('ProductDetailsPage displays real sales and removal movements from StockMovements', (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );

      const item = ProductItemModel(
        id: 'p_hist',
        name: 'A4 Rim',
        price: 300,
        unit: 'pack',
        stockQuantity: 10,
        lowStockThreshold: 3,
        category: 'Paper',
      );
      await InjectionContainer.productsDataSource.addProduct(item);

      final inv = await db.createBillTransaction(
        CreateBillRequest(
          series: 'INV',
          clientName: 'Walk-in Customer',
          invoiceDate: DateTime(2026, 12, 12),
          subtotalMinor: 60000,
          totalMinor: 60000,
          amountPaidMinor: 60000,
          paymentMethod: 'CASH',
          items: const [
            BillLineInput(
              productId: 'p_hist',
              description: 'A4 Rim',
              quantity: 2,
              unitPriceMinor: 30000,
              lineTotalMinor: 60000,
            ),
          ],
        ),
      );

      await db.adjustStockTransaction(
        productId: 'p_hist',
        delta: 5,
        reason: 'Restock',
        note: 'Batch 7',
      );

      final live = (await InjectionContainer.productsRepository.getProducts()).single;
      await tester.pumpWidget(
        wrapWithProductionBlocs(ProductDetailsPage(product: live)),
      );
      await tester.pumpAndSettle();

      expect(find.text('13 packs'), findsOneWidget);
      expect(find.text('Restock · Batch 7'), findsOneWidget);
      expect(find.text('+5'), findsOneWidget);
      expect(find.text('Invoice ${inv.invoiceNumber}'), findsOneWidget);
      expect(find.text('-2'), findsOneWidget);
    });

    testWidgets('AdjustStockPage supports Remove stock and blocks removing below zero', (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );
      const item = ProductItem(
        id: 'p_rem',
        name: 'Paper Roll',
        price: 100,
        unit: 'roll',
        stockQuantity: 4,
        category: 'Paper',
      );
      await InjectionContainer.productsRepository.addProduct(item);

      await tester.pumpWidget(
        wrapWithProductionBlocs(const AdjustStockPage(product: item)),
      );
      await tester.pumpAndSettle();

      // Switch Adjustment type to Remove stock
      await tester.tap(find.byType(TextField).at(0));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove stock'));
      await tester.pumpAndSettle();

      // Try removing 6 when only 4 in stock
      await tester.enterText(find.byType(TextField).at(1), '6');
      await tester.tap(find.text('Save Stock'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Cannot remove 6 rolls'), findsOneWidget);

      // Remove 2 validly
      await tester.enterText(find.byType(TextField).at(1), '2');
      await tester.enterText(find.byType(TextField).at(2), 'Damaged');
      await tester.tap(find.text('Save Stock'));
      await tester.pumpAndSettle();

      expect(find.text('Stock Updated'), findsOneWidget);
      expect(find.text('Stock removed'), findsOneWidget);
      expect(find.text('2 rolls'), findsOneWidget);

      final movements = await InjectionContainer.productsRepository.getStockMovements('p_rem');
      expect(movements, hasLength(1));
      expect(movements.single.delta, -2);
      expect(movements.single.reason, 'Damaged');
      expect(movements.single.balanceAfter, 2);
    });

    testWidgets('AddProductsPage & QuickCounterBillPage block out-of-stock and overselling', (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );
      await InjectionContainer.preferencesLocalDataSource.savePreferences(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          isOnboardingCompleted: true,
        ),
      );
      await InjectionContainer.productsRepository.addProduct(
        const ProductItem(
          id: 'p_empty',
          name: 'Empty Sugar',
          price: 50,
          unit: 'kg',
          stockQuantity: 0,
          category: 'Grocery & Supermarket',
        ),
      );
      await InjectionContainer.productsRepository.addProduct(
        const ProductItem(
          id: 'p_one',
          name: 'Last Honey Jar',
          price: 200,
          unit: 'jar',
          stockQuantity: 1,
          category: 'Grocery & Supermarket',
        ),
      );

      await tester.pumpWidget(
        wrapWithProductionBlocs(
          const AddProductsPage(
            initialBusinessType: BusinessType.vendor,
            initialCategory: 'Grocery & Supermarket',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Out of stock'), findsOneWidget);

      // Add Last Honey Jar (qty 1)
      final incHoney = find.byTooltip('Increase Last Honey Jar');
      await tester.ensureVisible(incHoney);
      await tester.tap(incHoney);
      await tester.pumpAndSettle();
      expect(find.text('1 items'), findsOneWidget);

      // Attempt to increment past stock (qty 2 > stock 1) -> blocked with snackbar
      await tester.tap(incHoney);
      await tester.pumpAndSettle();
      expect(find.text('1 items'), findsOneWidget);
      expect(
        find.text('Only 1 jar of Last Honey Jar in stock.'),
        findsOneWidget,
      );

      // Dismiss floating snackbar before tapping bottom cart bar's View Bill
      ScaffoldMessenger.of(
        tester.element(find.byType(AddProductsPage)),
      ).hideCurrentSnackBar();
      await tester.pumpAndSettle();

      // Open QuickCounterBillPage and verify increment & Collect Payment checks
      await tester.tap(find.text('View Bill'));
      await tester.pumpAndSettle();

      expect(find.byType(QuickCounterBillPage), findsOneWidget);
      await tester.tap(find.byTooltip('Increase Last Honey Jar'));
      await tester.pumpAndSettle();
      expect(
        find.text('Only 1 jar of Last Honey Jar in stock.'),
        findsOneWidget,
      );
    });
  });
}
