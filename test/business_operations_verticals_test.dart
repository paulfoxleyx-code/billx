import 'dart:io';

import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/thermal_printer_service.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/business_operations/data/datasources/business_operations_store.dart';
import 'package:billx/features/business_operations/domain/entities/business_domain_models.dart';
import 'package:billx/features/business_operations/domain/entities/business_vertical_catalog.dart';
import 'package:billx/features/business_operations/presentation/pages/business_operations_hub_page.dart';
import 'package:billx/features/business_operations/presentation/pages/business_operations_settings_page.dart';
import 'package:billx/features/cosmetics/data/datasources/cosmetics_metadata_store.dart';
import 'package:billx/features/cosmetics/domain/entities/cosmetics_metadata.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:billx/features/products/data/models/product_item_model.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/product_details_page.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_event.dart';
import 'package:billx/features/quick_bill/presentation/pages/quick_counter_bill_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _flushTimers(
  WidgetTester tester, {
  int ticks = 25,
  bool settle = true,
}) async {
  for (var i = 0; i < ticks; i++) {
    await tester.pump(const Duration(milliseconds: 60));
  }
  if (settle) {
    await tester.pumpAndSettle();
  }
}

Future<AccountBloc> _createLoadedAccountBloc(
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

void main() {
  setUp(() {
    TestWidgetsFlutterBinding.ensureInitialized();
    SharedPreferences.setMockInitialValues({});
    ThermalPrinterService.debugPlatformOverride = TargetPlatform.linux;
    ThermalPrinterService.debugPermissionStatusOverride = () async => false;
    ThermalPrinterService.debugBluetoothEnabledOverride = () async => false;
    ThermalPrinterService.debugConnectionStatusOverride = () async => false;
  });

  tearDown(() {
    ThermalPrinterService.instance.stopAutoReconnectWatcher();
    ThermalPrinterService.resetTestOverrides();
  });

  group('BusinessVerticalCatalog & Zero Dummy Data Checks', () {
    test(
        'Resolves dedicated senior-manager specs for all 18 curated categories + custom',
        () {
      final resolvedKeys = <String>{};

      for (final cat in SelectBusinessTypePage.vendorCategories) {
        final spec = BusinessVerticalCatalog.resolve(
          businessType: BusinessType.vendor,
          category: cat,
        );
        resolvedKeys.add(spec.key);
        expect(spec.hubTitle, isNotEmpty);
        expect(spec.hubSubtitle, isNotEmpty);
        expect(spec.managerHighlights, isNotEmpty);
        if (!spec.usesSpecializedCosmeticsModule) {
          expect(spec.itemFields, isNotEmpty, reason: '$cat missing itemFields');
          expect(spec.billFields, isNotEmpty, reason: '$cat missing billFields');
          expect(spec.partyFields, isNotEmpty, reason: '$cat missing partyFields');
        }
      }

      for (final cat in SelectBusinessTypePage.serviceCategories) {
        final spec = BusinessVerticalCatalog.resolve(
          businessType: BusinessType.services,
          category: cat,
        );
        resolvedKeys.add(spec.key);
        expect(spec.isServiceVertical, isTrue);
        expect(spec.hubTitle, isNotEmpty);
        expect(spec.itemFields, isNotEmpty, reason: '$cat missing itemFields');
        expect(spec.billFields, isNotEmpty, reason: '$cat missing billFields');
        expect(spec.partyFields, isNotEmpty, reason: '$cat missing partyFields');
      }

      expect(resolvedKeys.length, equals(18));

      final customSpec = BusinessVerticalCatalog.resolve(
        businessType: BusinessType.both,
        category: 'Pet Clinic & Supplies',
        isCustomCategory: true,
      );
      expect(customSpec.key, 'custom');
      expect(customSpec.displayName, 'Pet Clinic & Supplies');
      expect(customSpec.itemFields, isNotEmpty);
      expect(customSpec.billFields, isNotEmpty);
    });

    test(
        'InMemoryBusinessOperationsStore starts cleanly empty with zero dummy records',
        () async {
      final store = InMemoryBusinessOperationsStore();
      expect(await store.getTeamMembers(), isEmpty);
      expect(await store.getBillTags(), isEmpty);
      expect(await store.getAllProductSpecs(), isEmpty);
    });
  });

  group('SQLite Persistence Across Database Reopen (AppDatabase v5)', () {
    test(
        'PreferencesLocalDataSourceImpl persists OnboardingPreferences & payment details in SQLite',
        () async {
      final dir = Directory.systemTemp.createTempSync('billx_sql_prefs_');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final dbFile = File('${dir.path}/prefs_store.sqlite');

      var db = AppDatabase(NativeDatabase(dbFile));
      var prefDs = PreferencesLocalDataSourceImpl(null, db);

      const saved = OnboardingPreferences(
        billingType: BillingType.invoice,
        businessType: BusinessType.both,
        businessCategory: 'Repair & Maintenance (Auto/Home)',
        isCustomCategory: false,
        isOnboardingCompleted: true,
        customTaxRate: 18.0,
        lowStockAlertsEnabled: false,
        barcodeSettings: BarcodeSettings(
          enabled: true,
          code128Prefix: 'SVC',
          defaultCopies: 2,
        ),
        inventoryCapabilities: InventoryCapabilities(
          trackInventory: true,
          trackCostAndMargin: true,
          trackExpiryAndBatches: false,
          allowFractionalQuantities: false,
          enableCycleCountAndShelfLocation: true,
          expiryAlertDays: 30,
        ),
        inventoryCapabilitiesCustomized: true,
      );

      await prefDs.savePreferences(saved);
      await prefDs.saveBankDetails({'account': '9988776655', 'ifsc': 'HDFC0001'});
      await prefDs.saveAcceptedPayments(const {
        'upi': true,
        'bank': true,
        'cash': false,
        'card': true,
      });
      await db.close();

      db = AppDatabase(NativeDatabase(dbFile));
      prefDs = PreferencesLocalDataSourceImpl(null, db);
      final reloaded = await prefDs.getPreferences();
      final reloadedBank = await prefDs.getBankDetails();
      final reloadedPay = await prefDs.getAcceptedPayments();
      await db.close();

      expect(reloaded.businessType, BusinessType.both);
      expect(reloaded.businessCategory, 'Repair & Maintenance (Auto/Home)');
      expect(reloaded.billingType, BillingType.invoice);
      expect(reloaded.isOnboardingCompleted, isTrue);
      expect(reloaded.customTaxRate, 18.0);
      expect(reloaded.lowStockAlertsEnabled, isFalse);
      expect(reloaded.barcodeSettings.enabled, isTrue);
      expect(reloaded.barcodeSettings.code128Prefix, 'SVC');
      expect(reloaded.effectiveInventoryCapabilities.trackCostAndMargin, isTrue);
      expect(reloadedBank['ifsc'], 'HDFC0001');
      expect(reloadedPay['card'], isTrue);
      expect(reloadedPay['cash'], isFalse);
    });

    test(
        'DriftBusinessOperationsStore & DriftCosmeticsMetadataStore persist all domain records across reopen',
        () async {
      final dir = Directory.systemTemp.createTempSync('billx_sql_domain_');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final dbFile = File('${dir.path}/domain_store.sqlite');

      var db = AppDatabase(NativeDatabase(dbFile));
      var opsStore = DriftBusinessOperationsStore(database: db);
      var cosmeticsStore = DriftCosmeticsMetadataStore(database: db);

      const pharmacySpec = BusinessVerticalCatalog.pharmacy;
      final token1 = await opsStore.allocateNextToken(pharmacySpec);
      final token2 = await opsStore.allocateNextToken(pharmacySpec);
      expect(token1, 1);
      expect(token2, 2);

      await opsStore.saveProductSpecs(
        VerticalProductSpecs(
          productId: 'med_1',
          verticalKey: 'pharmacy',
          attributes: const {
            'salt_composition': 'Amoxicillin 500mg',
            'rx_schedule': 'Schedule H',
          },
          updatedAt: DateTime.utc(2026, 12, 31),
        ),
      );
      await opsStore.saveTeamMember(
        const VerticalTeamMember(
          id: 'tm_1',
          verticalKey: 'pharmacy',
          name: 'Dr. Kavya',
          roleLabel: 'Pharmacist',
          commissionPercent: 2.0,
        ),
      );
      await opsStore.saveBillTag(
        VerticalBillTag(
          id: 'bt_1',
          verticalKey: 'pharmacy',
          invoiceNumber: 'INV-101',
          partyId: 'party_1',
          customerName: 'Arjun',
          teamMemberName: 'Dr. Kavya',
          commissionPercent: 2.0,
          totalAmount: 1000,
          contextFields: const {'prescription_ref': 'Dr. Menon · Rx 99'},
          createdAt: DateTime.utc(2026, 12, 31),
        ),
      );
      await opsStore.savePartyProfile(
        VerticalPartyProfile(
          partyId: 'party_1',
          verticalKey: 'pharmacy',
          attributes: const {'drug_allergies': 'Sulfa drugs'},
          updatedAt: DateTime.utc(2026, 12, 31),
        ),
      );

      await cosmeticsStore.saveProductMeta(
        const CosmeticsProductMeta(
          productId: 'cos_1',
          brand: 'Lakme',
          shadeName: 'Ruby Rush',
          shadeHex: '#B91C1C',
          testerUnits: 1,
        ),
      );

      await db.close();

      db = AppDatabase(NativeDatabase(dbFile));
      opsStore = DriftBusinessOperationsStore(database: db);
      cosmeticsStore = DriftCosmeticsMetadataStore(database: db);

      final reloadedSettings = await opsStore.getSettings(pharmacySpec);
      expect(reloadedSettings.nextTokenNumber, 3);

      final specLoaded = await opsStore.getProductSpecs('med_1');
      expect(specLoaded?.valueFor('rx_schedule'), 'Schedule H');

      final members = await opsStore.getTeamMembers(verticalKey: 'pharmacy');
      expect(members.single.name, 'Dr. Kavya');

      final tags = await opsStore.getBillTags(verticalKey: 'pharmacy');
      expect(tags.single.commissionEarned, closeTo(20.0, 0.01));

      final partyProf = await opsStore.getPartyProfile(
        partyId: 'party_1',
        verticalKey: 'pharmacy',
      );
      expect(partyProf?.attributes['drug_allergies'], 'Sulfa drugs');

      final cosMeta = await cosmeticsStore.getProductMeta('cos_1');
      expect(cosMeta?.shadeName, 'Ruby Rush');
      await db.close();
    });
  });

  group('Vertical Operations UI & Workflow Tests', () {
    testWidgets(
        'Pharmacy vertical blocks Schedule H sale without Rx ref and logs once provided',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      InjectionContainer.init(isAuthenticated: true);
      await tester.runAsync(() async {
        await InjectionContainer.productsRepository.addProduct(
          const ProductItemModel(
            id: 'med_rx_1',
            name: 'Augmentin 625 Duo',
            price: 220,
            unit: 'strip',
            stockQuantity: 10,
            stockMilli: 10000,
            category: 'Pharmacy & Medical Store',
            gstRate: 12,
          ),
        );
        await InjectionContainer.businessOperationsStore.saveProductSpecs(
          VerticalProductSpecs(
            productId: 'med_rx_1',
            verticalKey: 'pharmacy',
            attributes: const {
              'salt_composition': 'Amoxycillin + Clavulanic Acid',
              'drug_schedule': 'Schedule H',
            },
            updatedAt: DateTime.now(),
          ),
        );
      });

      final accountBloc = await _createLoadedAccountBloc(
        tester,
        businessType: BusinessType.vendor,
        category: 'Pharmacy & Medical Store',
      );
      final productsBloc = InjectionContainer.createProductsBloc();
      final dashboardBloc = InjectionContainer.createDashboardBloc();
      final quickBillBloc = InjectionContainer.createQuickBillBloc();
      await _flushTimers(tester, ticks: 15);

      quickBillBloc.add(
        const ChangeProductQuantityEvent(
          productId: 'med_rx_1',
          quantity: 1,
          quantityMilli: 1000,
          productName: 'Augmentin 625 Duo',
          unitPrice: 220,
          unit: 'strip',
        ),
      );
      await _flushTimers(tester, ticks: 10);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>.value(value: accountBloc),
            BlocProvider<ProductsBloc>.value(value: productsBloc),
            BlocProvider<DashboardBloc>.value(value: dashboardBloc),
            BlocProvider<QuickBillBloc>.value(value: quickBillBloc),
          ],
          child: const MaterialApp(
            home: QuickCounterBillPage(showBackButton: true),
          ),
        ),
      );
      await _flushTimers(tester, ticks: 15);

      expect(
        find.byKey(const ValueKey('vertical_bill_context_card_pharmacy')),
        findsOneWidget,
      );

      final proceedBtn = find.textContaining('Collect Payment');
      await tester.ensureVisible(proceedBtn);
      await tester.tap(proceedBtn);
      await _flushTimers(tester, ticks: 10);

      expect(
        find.textContaining('Doctor & Prescription (Rx) Ref is required'),
        findsOneWidget,
      );

      final rxField = find.byKey(
        const ValueKey('vertical_bill_field_rx_ref'),
      );
      await tester.ensureVisible(rxField);
      await tester.enterText(rxField, 'Dr. Verma · Rx #402');
      await tester.ensureVisible(proceedBtn);
      await tester.tap(proceedBtn);
      await _flushTimers(tester, ticks: 25, settle: false);

      expect(find.text('Payment Collected'), findsOneWidget);

      final tags = await tester.runAsync(
        () => InjectionContainer.businessOperationsStore.getBillTags(
          verticalKey: 'pharmacy',
        ),
      );
      expect(tags, hasLength(1));
      expect(tags!.single.contextFields['rx_ref'], 'Dr. Verma · Rx #402');

      ThermalPrinterService.instance.stopAutoReconnectWatcher();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });

    testWidgets(
        'BusinessOperationsHubPage starts with 0 dummy records and supports adding real Technician + ProductDetails specs',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      const serviceItem = ProductItemModel(
        id: 'rep_1',
        name: 'AC Gas Refill & Jet Wash',
        price: 1800,
        unit: 'service',
        stockQuantity: 0,
        category: 'Repair & Maintenance (Auto/Home)',
        gstRate: 18,
        isService: true,
      );

      InjectionContainer.init(isAuthenticated: true);
      await tester.runAsync(() async {
        await InjectionContainer.productsRepository.addProduct(serviceItem);
        await InjectionContainer.businessOperationsStore.saveProductSpecs(
          VerticalProductSpecs(
            productId: 'rep_1',
            verticalKey: 'repair',
            attributes: const {
              'equipment_type': 'Split AC',
              'warranty_days': '45',
            },
            updatedAt: DateTime.now(),
          ),
        );
      });

      final accountBloc = await _createLoadedAccountBloc(
        tester,
        businessType: BusinessType.services,
        category: 'Repair & Maintenance (Auto/Home)',
      );
      final productsBloc = InjectionContainer.createProductsBloc();
      addTearDown(() async {
        await accountBloc.close();
        await productsBloc.close();
      });
      await _flushTimers(tester, ticks: 10);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>.value(value: accountBloc),
            BlocProvider<ProductsBloc>.value(value: productsBloc),
          ],
          child: const MaterialApp(
            home: BusinessOperationsHubPage(),
          ),
        ),
      );
      await _flushTimers(tester, ticks: 15);

      expect(find.text('Workshop & Job Card Hub'), findsOneWidget);

      final tab2 = find.byKey(const ValueKey('hub_tab_2'));
      await tester.ensureVisible(tab2);
      await tester.tap(tab2);
      await _flushTimers(tester, ticks: 5);
      expect(find.textContaining('No technicians added yet'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('hub_add_team_btn')));
      await _flushTimers(tester, ticks: 5);
      await tester.enterText(
        find.byKey(const ValueKey('hub_team_name_input')),
        'Manoj Nair',
      );
      await tester.enterText(
        find.byKey(const ValueKey('hub_team_commission_input')),
        '10',
      );
      await tester.tap(find.byKey(const ValueKey('hub_save_team_btn')));
      await _flushTimers(tester, ticks: 10);

      expect(find.text('Manoj Nair'), findsOneWidget);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>.value(value: accountBloc),
            BlocProvider<ProductsBloc>.value(value: productsBloc),
          ],
          child: const MaterialApp(
            home: ProductDetailsPage(product: serviceItem),
          ),
        ),
      );
      await _flushTimers(tester, ticks: 15);

      expect(
        find.byKey(const ValueKey('product_vertical_specs_card_repair')),
        findsOneWidget,
      );
      expect(find.text('Split AC'), findsOneWidget);
    });

    testWidgets(
        'BusinessOperationsSettingsPage saves hybrid BusinessType.both & rules cleanly',
        (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      InjectionContainer.init(isAuthenticated: true);
      final accountBloc = await _createLoadedAccountBloc(
        tester,
        businessType: BusinessType.vendor,
        category: 'Grocery & Supermarket',
      );
      addTearDown(() => accountBloc.close());

      await tester.pumpWidget(
        BlocProvider<AccountBloc>.value(
          value: accountBloc,
          child: MaterialApp(
            home: Scaffold(
              body: Builder(
                builder: (ctx) => ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute(
                      builder: (_) => const BusinessOperationsSettingsPage(),
                    ),
                  ),
                  child: const Text('Open Settings'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Settings'));
      await _flushTimers(tester, ticks: 10);

      await tester.tap(find.byKey(const ValueKey('biz_ops_model_both')));
      await _flushTimers(tester, ticks: 5);

      final salonChip = find.byKey(
        const ValueKey('biz_ops_cat_Salon, Spa & Personal Care'),
      );
      await tester.ensureVisible(salonChip);
      await tester.tap(salonChip);
      await _flushTimers(tester, ticks: 5);

      final saveBtn = find.byKey(const ValueKey('biz_ops_save_settings_btn'));
      await tester.tap(saveBtn);
      await _flushTimers(tester, ticks: 10);

      final saved = await tester.runAsync(
        () => InjectionContainer.preferencesLocalDataSource.getPreferences(),
      );
      expect(saved!.businessType, BusinessType.both);
      expect(saved.businessCategory, 'Salon, Spa & Personal Care');
    });
  });
}
