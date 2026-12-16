import 'dart:io';
import 'dart:typed_data';

import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/backup/excel/excel_backup_importer.dart';
import 'package:billx/core/backup/excel/excel_backup_schema.dart';
import 'package:billx/core/backup/excel/ooxml_workbook.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/utils/uuid_generator.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/models/user_profile_model.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_state.dart';
import 'package:billx/features/account/presentation/pages/inventory_settings_page.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/products/data/models/product_item_model.dart';
import 'package:billx/features/products/domain/services/barcode_payload_parser.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:billx/features/products/presentation/pages/adjust_stock_page.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_event.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_state.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _withEan13CheckDigit(String first12Digits) {
  var oddSum = 0;
  var evenSum = 0;
  for (var i = 0; i < 12; i++) {
    final d = int.parse(first12Digits[i]);
    if (i.isEven) {
      oddSum += d;
    } else {
      evenSum += d;
    }
  }
  final total = oddSum + (evenSum * 3);
  final check = (10 - (total % 10)) % 10;
  return '$first12Digits$check';
}

void main() {
  group('1. InventoryCapabilities Business-Type & Category Defaults', () {
    test('derives tailored defaults across Vendor categories and Services', () {
      final grocery = InventoryCapabilities.defaultsFor(
        businessType: BusinessType.vendor,
        category: 'Grocery & Supermarket',
      );
      expect(grocery.trackInventory, isTrue);
      expect(grocery.trackCostAndMargin, isTrue);
      expect(grocery.trackExpiryAndBatches, isTrue);
      expect(grocery.allowFractionalQuantities, isTrue);
      expect(grocery.structuredShrinkageReasons, isTrue);
      expect(grocery.enableCycleCountAndShelfLocation, isTrue);
      expect(grocery.expiryAlertDays, 15);

      final pharmacy = InventoryCapabilities.defaultsFor(
        businessType: BusinessType.vendor,
        category: 'Pharmacy & Medical Store',
      );
      expect(pharmacy.trackInventory, isTrue);
      expect(pharmacy.trackExpiryAndBatches, isTrue);
      expect(pharmacy.allowFractionalQuantities, isFalse);
      expect(pharmacy.expiryAlertDays, 30);

      final electronics = InventoryCapabilities.defaultsFor(
        businessType: BusinessType.vendor,
        category: 'Mobile, Electronics & Computers',
      );
      expect(electronics.trackInventory, isTrue);
      expect(electronics.trackCostAndMargin, isTrue);
      expect(electronics.trackExpiryAndBatches, isFalse);
      expect(electronics.allowFractionalQuantities, isFalse);
      expect(electronics.structuredShrinkageReasons, isTrue);
      expect(electronics.enableCycleCountAndShelfLocation, isTrue);

      final restaurant = InventoryCapabilities.defaultsFor(
        businessType: BusinessType.vendor,
        category: 'Restaurant, Bakery & Cafe',
      );
      expect(restaurant.trackInventory, isFalse);
      expect(restaurant.trackCostAndMargin, isTrue);
      expect(restaurant.allowFractionalQuantities, isTrue);
      expect(restaurant.trackExpiryAndBatches, isFalse);
      expect(restaurant.expiryAlertDays, 7);

      final services = InventoryCapabilities.defaultsFor(
        businessType: BusinessType.services,
        category: 'Salon, Spa & Personal Care',
      );
      expect(services.trackInventory, isFalse);
      expect(services.trackCostAndMargin, isFalse);
      expect(services.trackExpiryAndBatches, isFalse);
      expect(services.allowFractionalQuantities, isFalse);
      expect(services.structuredShrinkageReasons, isFalse);
      expect(services.enableCycleCountAndShelfLocation, isFalse);

      // Minimal baseline leaves extra modules OFF ("Not required") unless chosen
      final groceryMinimal = InventoryCapabilities.minimalFor(
        businessType: BusinessType.vendor,
        category: 'Grocery & Supermarket',
      );
      expect(groceryMinimal.trackInventory, isTrue);
      expect(groceryMinimal.hasAnyOptionalModule, isFalse);

      const defaultPrefs = OnboardingPreferences(
        businessType: BusinessType.vendor,
        businessCategory: 'Grocery & Supermarket',
      );
      expect(defaultPrefs.effectiveInventoryCapabilities, equals(groceryMinimal));
    });

    test('JSON round-trip and OnboardingPreferences copyWith preserve overrides', () {
      const custom = InventoryCapabilities(
        trackInventory: true,
        trackCostAndMargin: false,
        trackExpiryAndBatches: true,
        allowFractionalQuantities: true,
        structuredShrinkageReasons: false,
        enableCycleCountAndShelfLocation: true,
        expiryAlertDays: 45,
      );
      final restored = InventoryCapabilities.fromJson(custom.toJson());
      expect(restored, equals(custom));

      const base = OnboardingPreferences(
        businessType: BusinessType.vendor,
        businessCategory: 'Books & Stationery Store',
      );
      final updated = base.copyWith(
        inventoryCapabilities: custom,
        inventoryCapabilitiesCustomized: true,
        expiryAlertsEnabled: false,
      );
      expect(updated.effectiveInventoryCapabilities, equals(custom));
      expect(updated.inventoryCapabilitiesCustomized, isTrue);
      expect(updated.expiryAlertsEnabled, isFalse);
    });
  });

  group('2. SelectBusinessTypePage & InventorySettingsPage Widget Behavior', () {
    late AppDatabase db;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'billx_is_authenticated': true});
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

    testWidgets(
      'SelectBusinessTypePage shows Not required optional chips off by default and persists selective toggles',
      (tester) async {
        tester.view.physicalSize = const Size(430, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final accountBloc = InjectionContainer.createAccountBloc();
        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<AccountBloc>.value(
              value: accountBloc,
              child: SelectBusinessTypePage(onContinue: () {}),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Both (Products & Services)'), findsNothing);
        expect(
          find.byKey(const ValueKey('business_capability_preview_card')),
          findsOneWidget,
        );
        expect(find.text('Not required'), findsOneWidget);
        expect(find.text('Batch & expiry (FEFO)'), findsOneWidget);
        expect(find.text('Weighted / decimal qty'), findsOneWidget);

        // Optional modules start unchecked by default (not forced)
        final expiryChipFinder = find.byKey(
          const ValueKey('cap_chip_trackExpiryAndBatches'),
        );
        expect(tester.widget<FilterChip>(expiryChipFinder).selected, isFalse);

        // Tap Batch & expiry (FEFO) chip to opt-in to only that module
        await tester.ensureVisible(expiryChipFinder);
        await tester.tap(expiryChipFinder);
        await tester.pumpAndSettle();
        expect(tester.widget<FilterChip>(expiryChipFinder).selected, isTrue);

        // Continue saves ONLY the toggled optional module (fractional remains false)
        await tester.tap(find.text('Continue to Printing Setup'));
        await tester.pumpAndSettle();

        final loaded = accountBloc.state as AccountLoadedState;
        expect(
          loaded.preferences.effectiveInventoryCapabilities.trackExpiryAndBatches,
          isTrue,
        );
        expect(
          loaded.preferences.effectiveInventoryCapabilities.allowFractionalQuantities,
          isFalse,
        );

        // Switch Vendor category -> Mobile, Electronics & Computers clears extra toggles
        final electronicsChip = find.byKey(
          const ValueKey('category_chip_Mobile, Electronics & Computers'),
        );
        await tester.scrollUntilVisible(
          electronicsChip,
          80,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(electronicsChip);
        await tester.pumpAndSettle();

        expect(find.text('Batch & expiry (FEFO)'), findsNothing);
        expect(find.text('Cost & profit margin'), findsOneWidget);

        // Switch Business Model -> Services
        await tester.drag(
          find.byType(Scrollable).first,
          const Offset(0, 600),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Services'));
        await tester.pumpAndSettle();

        expect(find.text('Billed services only'), findsOneWidget);
      },
    );

    testWidgets(
      'InventorySettingsPage Reset clears optional modules, and Recommended applies category defaults',
      (tester) async {
        tester.view.physicalSize = const Size(430, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await InjectionContainer.preferencesLocalDataSource.setAuthenticated(true);
        await InjectionContainer.preferencesLocalDataSource.savePreferences(
          OnboardingPreferences(
            businessType: BusinessType.vendor,
            businessCategory: 'Grocery & Supermarket',
            isOnboardingCompleted: true,
            inventoryCapabilities: InventoryCapabilities.defaultsFor(
              businessType: BusinessType.vendor,
              category: 'Grocery & Supermarket',
            ),
            inventoryCapabilitiesCustomized: true,
          ),
        );

        final accountBloc = InjectionContainer.createAccountBloc();
        await tester.pumpWidget(
          MaterialApp(
            home: BlocProvider<AccountBloc>.value(
              value: accountBloc,
              child: const InventorySettingsPage(),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(find.text('Near-expiry warning window'), findsOneWidget);

        final expirySwitch = find.byKey(
          const ValueKey('cap_expiry_batches_switch'),
        );
        await tester.ensureVisible(expirySwitch);
        await tester.tap(expirySwitch);
        await tester.pumpAndSettle();

        expect(find.text('Near-expiry warning window'), findsNothing);
        var loaded = accountBloc.state as AccountLoadedState;
        expect(loaded.preferences.inventoryCapabilitiesCustomized, isTrue);
        expect(
          loaded.preferences.effectiveInventoryCapabilities.trackExpiryAndBatches,
          isFalse,
        );

        // Recommended applies Grocery pack
        final recBtn = find.byKey(
          const ValueKey('apply_recommended_defaults_btn'),
        );
        await tester.ensureVisible(recBtn);
        await tester.tap(recBtn);
        await tester.pumpAndSettle();
        loaded = accountBloc.state as AccountLoadedState;
        expect(
          loaded.preferences.effectiveInventoryCapabilities.trackExpiryAndBatches,
          isTrue,
        );
        expect(find.text('Near-expiry warning window'), findsOneWidget);

        // Reset clears optional modules back to minimal baseline
        final resetBtn = find.byKey(
          const ValueKey('reset_inventory_defaults_btn'),
        );
        await tester.ensureVisible(resetBtn);
        await tester.tap(resetBtn);
        await tester.pumpAndSettle();

        loaded = accountBloc.state as AccountLoadedState;
        expect(loaded.preferences.inventoryCapabilitiesCustomized, isFalse);
        expect(
          loaded.preferences.effectiveInventoryCapabilities.hasAnyOptionalModule,
          isFalse,
        );
        expect(find.text('Near-expiry warning window'), findsNothing);
      },
    );
  });

  group('3. Drift v3 Ledger, FEFO Batches, Shrinkage & Cycle Count', () {
    late AppDatabase db;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('supports 3-decimal fractional sale, FEFO deduction, ExpiredStockException, shrinkage & cycle count', () async {
      final now = DateTime.now();
      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('rice_1'),
          name: drift.Value('Organic Rice'),
          priceMinor: drift.Value(10000), // ₹100.00 / kg
          costPriceMinor: drift.Value(7000),
          unit: drift.Value('kg'),
          stockQuantity: drift.Value(6),
          stockMilli: drift.Value(6000),
          lowStockThreshold: drift.Value(1),
          lowStockThresholdMilli: drift.Value(1000),
          category: drift.Value('Staples'),
          shelfLocation: drift.Value('Aisle 2A'),
        ),
      );

      // Batch A: expired yesterday (1.000 kg)
      await db.insertProductBatch(
        ProductBatchesCompanion(
          id: const drift.Value('batch_exp'),
          productId: const drift.Value('rice_1'),
          batchNumber: const drift.Value('LOT-EXP'),
          quantityMilli: const drift.Value(1000),
          expiryDate: drift.Value(now.subtract(const Duration(days: 1))),
          costPriceMinor: const drift.Value(7000),
          uuid: drift.Value(UuidGenerator.newUuidV4()),
        ),
      );
      // Batch B: expires sooner (10 days, 2.000 kg)
      await db.insertProductBatch(
        ProductBatchesCompanion(
          id: const drift.Value('batch_early'),
          productId: const drift.Value('rice_1'),
          batchNumber: const drift.Value('LOT-EARLY'),
          quantityMilli: const drift.Value(2000),
          expiryDate: drift.Value(now.add(const Duration(days: 10))),
          costPriceMinor: const drift.Value(7000),
          uuid: drift.Value(UuidGenerator.newUuidV4()),
        ),
      );
      // Batch C: expires later (60 days, 3.000 kg)
      await db.insertProductBatch(
        ProductBatchesCompanion(
          id: const drift.Value('batch_late'),
          productId: const drift.Value('rice_1'),
          batchNumber: const drift.Value('LOT-LATE'),
          quantityMilli: const drift.Value(3000),
          expiryDate: drift.Value(now.add(const Duration(days: 60))),
          costPriceMinor: const drift.Value(7000),
          uuid: drift.Value(UuidGenerator.newUuidV4()),
        ),
      );

      // 1) Trying to sell 5.500 kg exceeds 5.000 kg non-expired stock -> ExpiredStockException
      await expectLater(
        () => db.createBillTransaction(
          CreateBillRequest(
            clientName: 'Walk-in',
            invoiceDate: now,
            subtotalMinor: 55000,
            totalMinor: 55000,
            amountPaidMinor: 55000,
            paymentMethod: 'CASH',
            blockExpiredBatches: true,
            items: const [
              BillLineInput(
                productId: 'rice_1',
                description: 'Organic Rice',
                unit: 'kg',
                quantity: 5,
                quantityMilli: 5500,
                unitPriceMinor: 10000,
                lineTotalMinor: 55000,
              ),
            ],
          ),
        ),
        throwsA(isA<ExpiredStockException>()),
      );

      // 2) Selling 2.500 kg skips LOT-EXP, exhausts LOT-EARLY (2000), takes 500 from LOT-LATE
      final inv = await db.createBillTransaction(
        CreateBillRequest(
          clientName: 'Walk-in',
          invoiceDate: now,
          subtotalMinor: 25000,
          totalMinor: 25000,
          amountPaidMinor: 25000,
          paymentMethod: 'CASH',
          blockExpiredBatches: true,
          items: const [
            BillLineInput(
              productId: 'rice_1',
              description: 'Organic Rice',
              unit: 'kg',
              quantity: 2,
              quantityMilli: 2500,
              unitPriceMinor: 10000,
              lineTotalMinor: 25000,
            ),
          ],
        ),
      );
      expect(inv.totalMinor, 25000);

      final prodAfterSale = await db.getProductById('rice_1');
      expect(AppDatabase.resolveProductStockMilli(prodAfterSale!), 3500);

      final batchesAfterSale = await db.getBatchesForProduct('rice_1');
      final byId = {for (final b in batchesAfterSale) b.id: b};
      expect(byId['batch_exp']!.quantityMilli, 1000);
      expect(byId['batch_early']!.quantityMilli, 0);
      expect(byId['batch_late']!.quantityMilli, 2500);

      // 3) Write off expired Batch A using structured shrinkage code EXPIRED
      final afterWriteOff = await db.adjustStockTransaction(
        productId: 'rice_1',
        delta: -1,
        deltaMilli: -1000,
        reason: 'Expired / Spoiled',
        reasonCode: 'EXPIRED',
        batchId: 'batch_exp',
        unitCostMinor: 7000,
      );
      expect(AppDatabase.resolveProductStockMilli(afterWriteOff), 2500);

      final movements = await db.getStockMovementDetailsForProduct('rice_1');
      expect(
        movements.any(
          (m) =>
              m.movement.reasonCode == 'EXPIRED' &&
              m.movement.deltaMilli == -1000 &&
              m.movement.unitCostMinor == 7000,
        ),
        isTrue,
      );

      // 4) Cycle count adjusts 2.500 kg -> 2.250 kg with CYCLE_COUNT reasonCode
      final countChanged = await db.commitCycleCountTransaction(
        const [
          CycleCountItemInput(
            productId: 'rice_1',
            countedMilli: 2250,
            note: 'Night audit',
          ),
        ],
      );
      expect(countChanged, 1);

      final afterCount = await db.getProductById('rice_1');
      expect(AppDatabase.resolveProductStockMilli(afterCount!), 2250);

      final movementsAfterCount =
          await db.getStockMovementDetailsForProduct('rice_1');
      expect(
        movementsAfterCount.any(
          (m) =>
              m.movement.reasonCode == 'CYCLE_COUNT' &&
              m.movement.deltaMilli == -250 &&
              m.movement.balanceAfterMilli == 2250,
        ),
        isTrue,
      );
    });
  });

  group('4. Weighing-Scale EAN-13 Barcode Parsing', () {
    test('parses weight-embedded (21..26) and price-embedded (27..29) EAN-13 codes', () {
      // Weight: prefix 21, PLU 00421, value 00750 (0.750 kg)
      final weightCode = _withEan13CheckDigit('210042100750');
      final parsedWeight = BarcodePayloadParser.tryParseScaleBarcode(weightCode);
      expect(parsedWeight, isNotNull);
      expect(parsedWeight!.prefix, '21');
      expect(parsedWeight.pluCode, '00421');
      expect(parsedWeight.normalizedPlu, '421');
      expect(parsedWeight.weightMilli, 750);
      expect(parsedWeight.priceAmount, isNull);

      // Price: prefix 27, PLU 00105, value 04550 (₹45.50)
      final priceCode = _withEan13CheckDigit('270010504550');
      final parsedPrice = BarcodePayloadParser.tryParseScaleBarcode(priceCode);
      expect(parsedPrice, isNotNull);
      expect(parsedPrice!.prefix, '27');
      expect(parsedPrice.normalizedPlu, '105');
      expect(parsedPrice.weightMilli, isNull);
      expect(parsedPrice.priceAmount, 45.50);

      // Store sequential `20...` barcode and invalid check digits are rejected
      final storeInternal = _withEan13CheckDigit('200000100001');
      expect(BarcodePayloadParser.tryParseScaleBarcode(storeInternal), isNull);
      expect(
        BarcodePayloadParser.tryParseScaleBarcode('2100421007500'),
        isNull,
      );
    });
  });

  group('5. Excel v3 Backup Round-Trip & Legacy v2 Compatibility', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('billx_v3_excel_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('exports and restores v3 inventory capabilities, batches, cost, shelf & milli-units', () async {
      SharedPreferences.setMockInitialValues({'billx_is_authenticated': true});
      final srcPrefs = await SharedPreferences.getInstance();
      final srcDb = AppDatabase(NativeDatabase.memory());

      try {
        final prefDs = PreferencesLocalDataSourceImpl(srcPrefs);
        final accountDs = AccountLocalDataSource(
          sharedPreferences: srcPrefs,
          preferencesDataSource: prefDs,
        );
        await accountDs.updateUserProfile(
          const UserProfileModel(
            id: 'usr_groc',
            name: 'Meera',
            storeName: 'FreshMart Supermarket',
            initials: 'FM',
            phoneNumber: '+919998887776',
            email: 'meera@freshmart.in',
            gstin: '',
            address: 'Calicut',
            upiId: '',
          ),
        );
        await prefDs.savePreferences(
          const OnboardingPreferences(
            businessType: BusinessType.vendor,
            businessCategory: 'Grocery & Supermarket',
            isOnboardingCompleted: true,
            inventoryCapabilities: InventoryCapabilities(
              trackInventory: true,
              trackCostAndMargin: true,
              trackExpiryAndBatches: true,
              allowFractionalQuantities: true,
              structuredShrinkageReasons: true,
              enableCycleCountAndShelfLocation: true,
              expiryAlertDays: 21,
            ),
            inventoryCapabilitiesCustomized: true,
          ),
        );

        await srcDb.insertProduct(
          ProductsCompanion(
            id: const drift.Value('prod_ghee'),
            name: const drift.Value('Cow Ghee 500ml'),
            priceMinor: const drift.Value(35000),
            costPriceMinor: const drift.Value(28500),
            unit: const drift.Value('jar'),
            stockQuantity: const drift.Value(3),
            stockMilli: const drift.Value(3750),
            lowStockThreshold: const drift.Value(2),
            lowStockThresholdMilli: const drift.Value(2000),
            maxStockLevel: const drift.Value(20),
            shelfLocation: const drift.Value('Aisle 3B'),
            category: const drift.Value('Dairy'),
            uuid: drift.Value(UuidGenerator.newUuidV4()),
          ),
        );

        final batchExpiry = DateTime(2027, 4, 15);
        await srcDb.adjustStockTransaction(
          productId: 'prod_ghee',
          delta: 1,
          deltaMilli: 1250,
          reason: 'Purchase / New stock',
          reasonCode: 'PURCHASE_RESTOCK',
          batchNumber: 'LOT-JAN',
          expiryDate: batchExpiry,
          unitCostMinor: 28500,
        );

        final exporter = ExcelBackupExporter(
          getDatabase: () async => srcDb,
          getSharedPreferences: () async => srcPrefs,
          getAppVersion: () => '3.0.0+1',
          clock: () => DateTime(2026, 12, 10, 10, 0, 0),
          useIsolate: false,
        );
        final exported = await exporter.exportBytes();

        // Restore into clean DB + prefs
        SharedPreferences.setMockInitialValues({'billx_is_authenticated': true});
        final dstPrefs = await SharedPreferences.getInstance();
        final dstDb = AppDatabase(NativeDatabase.memory());
        addTearDown(dstDb.close);

        final importer = ExcelBackupImporter(
          getDatabase: () async => dstDb,
          getSharedPreferences: () async => dstPrefs,
          getBackupsDirectory: () async => Directory('${tempDir.path}/bkp'),
          getLogosDirectory: () async => Directory('${tempDir.path}/logos'),
          useIsolate: false,
        );

        final result = await importer.restoreBytes(exported.bytes);
        expect(result.inspected.warnings, isEmpty);

        final restoredProducts = await dstDb.getAllProducts();
        expect(restoredProducts, hasLength(1));
        final ghee = restoredProducts.single;
        expect(ghee.costPriceMinor, 28500);
        expect(ghee.stockMilli, 5000); // 3750 + 1250
        expect(ghee.shelfLocation, 'Aisle 3B');
        expect(ghee.maxStockLevel, 20);

        final restoredBatches = await dstDb.getBatchesForProduct(ghee.id);
        expect(restoredBatches, hasLength(1));
        expect(restoredBatches.single.batchNumber, 'LOT-JAN');
        expect(restoredBatches.single.quantityMilli, 1250);
        expect(restoredBatches.single.costPriceMinor, 28500);

        final restoredPrefs = await PreferencesLocalDataSourceImpl(dstPrefs).getPreferences();
        expect(restoredPrefs.effectiveInventoryCapabilities.expiryAlertDays, 21);
        expect(restoredPrefs.inventoryCapabilitiesCustomized, isTrue);

        // Also test legacy v2-shaped workbook without ProductBatches sheet & schemaVersion=2
        final parsed = OoxmlWorkbookReader.read(exported.bytes);
        final legacySheets = <OoxmlSheetData>[];
        for (final name in parsed.sheetOrder) {
          if (name ==
              ExcelBackupSchema.schemaForSheet('ProductBatches')!.sheetName) {
            continue;
          }
          final rawRows = parsed[name]!.rows;
          final headers = rawRows.first.map((e) => e?.toString() ?? '').toList();
          final batchUuidCol =
              name == 'StockMovements' ? headers.indexOf('batchUuid') : -1;
          final body = <List<OoxmlCell?>>[];
          for (var r = 1; r < rawRows.length; r++) {
            final srcRow = rawRows[r];
            if (name == ExcelBackupSchema.infoSheetName &&
                srcRow.isNotEmpty &&
                srcRow[0]?.toString() == 'rows.ProductBatches') {
              continue;
            }
            final rowCells = <OoxmlCell?>[];
            for (var c = 0; c < srcRow.length; c++) {
              if (name == ExcelBackupSchema.infoSheetName &&
                  c == 1 &&
                  srcRow[0]?.toString() == 'schemaVersion') {
                rowCells.add(const OoxmlCell.integer(2));
                continue;
              }
              if (c == batchUuidCol) {
                rowCells.add(null);
                continue;
              }
              final v = srcRow[c];
              if (v == null) {
                rowCells.add(null);
              } else if (v is bool) {
                rowCells.add(OoxmlCell.boolean(v));
              } else if (v is int) {
                rowCells.add(OoxmlCell.integer(v));
              } else if (v is double) {
                rowCells.add(OoxmlCell.decimal(v));
              } else {
                rowCells.add(OoxmlCell.text(v.toString()));
              }
            }
            body.add(rowCells);
          }
          legacySheets.add(
            OoxmlSheetData(name: name, headers: headers, rows: body),
          );
        }
        final legacyBytes = OoxmlWorkbookWriter.write(legacySheets);
        SharedPreferences.setMockInitialValues({'billx_is_authenticated': true});
        final legacyPrefs = await SharedPreferences.getInstance();
        final legacyDb = AppDatabase(NativeDatabase.memory());
        addTearDown(legacyDb.close);

        final legacyImporter = ExcelBackupImporter(
          getDatabase: () async => legacyDb,
          getSharedPreferences: () async => legacyPrefs,
          getBackupsDirectory: () async => Directory('${tempDir.path}/bkp2'),
          getLogosDirectory: () async => Directory('${tempDir.path}/logos2'),
          useIsolate: false,
        );
        final legacyResult = await legacyImporter.restoreBytes(
          Uint8List.fromList(legacyBytes),
        );
        expect(legacyResult.totalRowsRestored, greaterThanOrEqualTo(1));
      } finally {
        await srcDb.close();
      }
    });
  });

  group('6. Contextual Inventory UI by Business Type', () {
    late AppDatabase db;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'billx_is_authenticated': true});
      prefs = await SharedPreferences.getInstance();
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await InjectionContainer.closeDatabase();
    });

    Future<Widget> buildHarness({
      required BusinessType businessType,
      required String category,
      required Widget child,
      bool enableRecommended = true,
    }) async {
      final prefDs = PreferencesLocalDataSourceImpl(prefs);
      await prefDs.setAuthenticated(true);
      await prefDs.savePreferences(
        OnboardingPreferences(
          businessType: businessType,
          businessCategory: category,
          isOnboardingCompleted: true,
          inventoryCapabilities: enableRecommended
              ? InventoryCapabilities.defaultsFor(
                  businessType: businessType,
                  category: category,
                )
              : null,
          inventoryCapabilitiesCustomized: enableRecommended,
        ),
      );
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
        preferencesDataSource: prefDs,
      );

      return MultiBlocProvider(
        key: ValueKey(
          'harness_${businessType.name}_${category}_${enableRecommended}_${child.runtimeType}',
        ),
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

    testWidgets(
      'AddProductPage shows retail & expiry fields for Grocery, hides expiry for Electronics, and hides stock fields for Services',
      (tester) async {
        tester.view.physicalSize = const Size(430, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        // 0) Grocery with optional modules left OFF (default uncustomized) hides extra fields
        await tester.pumpWidget(
          await buildHarness(
            businessType: BusinessType.vendor,
            category: 'Grocery & Supermarket',
            enableRecommended: false,
            child: const AddProductPage(
              businessType: BusinessType.vendor,
              category: 'Grocery & Supermarket',
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('retail_cost_margin_card')), findsNothing);
        expect(find.byKey(const ValueKey('retail_shelf_par_card')), findsNothing);
        expect(find.byKey(const ValueKey('opening_batch_expiry_card')), findsNothing);

        // 1) Grocery & Supermarket with recommended optional modules opted-in
        await tester.pumpWidget(
          await buildHarness(
            businessType: BusinessType.vendor,
            category: 'Grocery & Supermarket',
            child: const AddProductPage(
              businessType: BusinessType.vendor,
              category: 'Grocery & Supermarket',
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('retail_cost_margin_card')), findsOneWidget);
        expect(find.byKey(const ValueKey('retail_shelf_par_card')), findsOneWidget);
        // Opening batch/expiry appears when opening stock > 0
        final openingStockField = find.byKey(
          const ValueKey('add_product_opening_stock'),
        );
        await tester.ensureVisible(openingStockField);
        await tester.enterText(openingStockField, '10');
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('opening_batch_expiry_card')), findsOneWidget);

        // 2) Mobile, Electronics & Computers
        await tester.pumpWidget(
          await buildHarness(
            businessType: BusinessType.vendor,
            category: 'Mobile, Electronics & Computers',
            child: const AddProductPage(
              businessType: BusinessType.vendor,
              category: 'Mobile, Electronics & Computers',
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('retail_cost_margin_card')), findsOneWidget);
        expect(find.byKey(const ValueKey('retail_shelf_par_card')), findsOneWidget);
        expect(find.byKey(const ValueKey('opening_batch_expiry_card')), findsNothing);

        // 3) Services
        await tester.pumpWidget(
          await buildHarness(
            businessType: BusinessType.services,
            category: 'Salon, Spa & Personal Care',
            child: const AddProductPage(
              businessType: BusinessType.services,
              category: 'Salon, Spa & Personal Care',
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('retail_cost_margin_card')), findsNothing);
        expect(find.byKey(const ValueKey('retail_shelf_par_card')), findsNothing);
        expect(find.byKey(const ValueKey('opening_batch_expiry_card')), findsNothing);
      },
    );

    testWidgets(
      'AdjustStockPage & ProductsPage surface Grocery batch, shrinkage & stocktake controls and keep Services clean',
      (tester) async {
        tester.view.physicalSize = const Size(430, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        // Build Grocery harness first
        await buildHarness(
          businessType: BusinessType.vendor,
          category: 'Grocery & Supermarket',
          child: const SizedBox.shrink(),
        );
        await InjectionContainer.productsRepository.addProduct(
          const ProductItemModel(
            id: 'groc_milk',
            name: 'Fresh Milk 1L',
            price: 65,
            costPrice: 50,
            unit: 'pack',
            stockQuantity: 10,
            category: 'Dairy',
          ),
              // expiry handled by addProduct usecase below
        );
        await InjectionContainer.productsRepository.adjustStock(
          productId: 'groc_milk',
          delta: 2,
          reason: 'Fresh lot',
          reasonCode: 'PURCHASE_RESTOCK',
          batchNumber: 'LOT-MILK-1',
          expiryDate: DateTime.now().add(const Duration(days: 5)),
          unitCost: 50,
        );
        final milk = (await InjectionContainer.productsRepository.getProducts()).single;

        // Check AdjustStockPage Add & Remove modes for Grocery
        await tester.pumpWidget(
          await buildHarness(
            businessType: BusinessType.vendor,
            category: 'Grocery & Supermarket',
            child: AdjustStockPage(product: milk),
          ),
        );
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('adjust_add_batch_card')), findsOneWidget);

        await tester.tap(find.byType(TextField).at(0));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Remove stock').last);
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('shrinkage_reason_chips')), findsOneWidget);

        // Check ProductsPage for Grocery
        await tester.pumpWidget(
          await buildHarness(
            businessType: BusinessType.vendor,
            category: 'Grocery & Supermarket',
            child: const ProductsPage(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 80));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('hero_cost_margin_summary')), findsOneWidget);
        expect(find.byKey(const ValueKey('hero_expiry_summary')), findsOneWidget);
        expect(find.byKey(const ValueKey('expiring_soon_filter_chip')), findsOneWidget);

        await tester.tap(find.byKey(const ValueKey('products_barcode_menu_btn')));
        await tester.pumpAndSettle();
        expect(find.byKey(const ValueKey('menu_cycle_count_item')), findsOneWidget);
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        // Check ProductsPage for Services
        await tester.pumpWidget(
          await buildHarness(
            businessType: BusinessType.services,
            category: 'IT, Creative, Freelance & Web',
            child: const ProductsPage(),
          ),
        );
        await tester.pump(const Duration(milliseconds: 80));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('expiring_soon_filter_chip')), findsNothing);
        expect(find.byKey(const ValueKey('products_barcode_menu_btn')), findsNothing);
      },
    );
  });

  group('7. Quick Bill Fractional Sale & Expired Sale Blocking via QuickBillBloc', () {
    late AppDatabase db;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'billx_is_authenticated': true});
      prefs = await SharedPreferences.getInstance();
      db = AppDatabase(NativeDatabase.memory());
      final prefDs = PreferencesLocalDataSourceImpl(prefs);
      await prefDs.setAuthenticated(true);
      await prefDs.savePreferences(
        OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          isOnboardingCompleted: true,
          inventoryCapabilities: InventoryCapabilities.defaultsFor(
            businessType: BusinessType.vendor,
            category: 'Grocery & Supermarket',
          ),
        ),
      );
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
        preferencesDataSource: prefDs,
      );
    });

    tearDown(() async {
      await InjectionContainer.closeDatabase();
    });

    test('bills fractional 0.75 kg and emits stockErrorMessage when selling expired batch', () async {
      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('apples_1'),
          name: drift.Value('Royal Gala Apples'),
          priceMinor: drift.Value(20000), // ₹200 / kg
          unit: drift.Value('kg'),
          stockQuantity: drift.Value(5),
          stockMilli: drift.Value(5000),
          gstRate: drift.Value(0.0),
        ),
      );

      final bloc = InjectionContainer.createQuickBillBloc();
      addTearDown(bloc.close);
      await bloc.stream.firstWhere((s) => s is QuickBillLoadedState);

      bloc.add(
        const ChangeProductQuantityEvent(
          productId: 'apples_1',
          quantity: 1,
          quantityMilli: 750,
          productName: 'Royal Gala Apples',
          unitPrice: 200.0,
          unit: 'kg',
        ),
      );
      final updatedState = await bloc.stream.firstWhere(
        (s) => s is QuickBillLoadedState && s.draft.products.isNotEmpty,
      ) as QuickBillLoadedState;

      expect(updatedState.draft.products.single.formattedQuantity, '0.75');
      expect(updatedState.draft.subtotal, closeTo(150.0, 0.01));

      bloc.add(const SaveAndShareBillEvent());
      await bloc.stream.firstWhere(
        (s) => s is QuickBillLoadedState && s.isSavedSuccessfully,
      );

      final afterSale = await db.getProductById('apples_1');
      expect(AppDatabase.resolveProductStockMilli(afterSale!), 4250);

      // Now add an expired-only product and attempt checkout -> blocked by ExpiredStockException
      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('curd_exp'),
          name: drift.Value('Fresh Curd'),
          priceMinor: drift.Value(4000),
          unit: drift.Value('cup'),
          stockQuantity: drift.Value(2),
          stockMilli: drift.Value(2000),
          gstRate: drift.Value(0.0),
        ),
      );
      await db.insertProductBatch(
        ProductBatchesCompanion(
          id: const drift.Value('batch_curd_old'),
          productId: const drift.Value('curd_exp'),
          batchNumber: const drift.Value('CURD-OLD'),
          quantityMilli: const drift.Value(2000),
          expiryDate: drift.Value(DateTime.now().subtract(const Duration(days: 2))),
          uuid: drift.Value(UuidGenerator.newUuidV4()),
        ),
      );

      bloc.add(
        const ChangeProductQuantityEvent(
          productId: 'curd_exp',
          quantity: 1,
          quantityMilli: 1000,
          productName: 'Fresh Curd',
          unitPrice: 40.0,
          unit: 'cup',
        ),
      );
      await bloc.stream.firstWhere(
        (s) =>
            s is QuickBillLoadedState &&
            s.draft.products.any((p) => p.id == 'curd_exp'),
      );

      bloc.add(const SaveAndShareBillEvent());
      final errState = await bloc.stream.firstWhere(
        (s) => s is QuickBillLoadedState && s.stockErrorMessage != null,
      ) as QuickBillLoadedState;
      expect(errState.stockErrorMessage!.toLowerCase(), contains('expired'));
    });
  });
}
