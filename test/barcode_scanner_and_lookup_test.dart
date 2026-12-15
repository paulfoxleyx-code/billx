import 'dart:convert';

import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/barcode_scanner_service.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/products/data/datasources/barcode_catalog_datasource.dart';
import 'package:billx/features/products/data/datasources/catalog_json_loader.dart';
import 'package:billx/features/products/data/datasources/products_local_datasource.dart';
import 'package:billx/features/products/domain/entities/barcode_lookup_result.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/domain/services/barcode_payload_parser.dart';
import 'package:billx/features/products/domain/usecases/lookup_barcode_product_usecase.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:billx/features/products/presentation/pages/barcode_scanner_page.dart';
import 'package:billx/features/products/presentation/pages/edit_product_page.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late PreferencesLocalDataSourceImpl prefDs;
  late SharedPreferences sp;

  Future<void> initTestEnv({
    OnboardingPreferences prefs = const OnboardingPreferences(
      businessType: BusinessType.vendor,
      businessCategory: 'Restaurant, Bakery & Cafe',
      barcodeSettings: BarcodeSettings(enabled: false),
    ),
    BarcodeCatalogDataSource? barcodeCatalogDs,
  }) async {
    SharedPreferences.setMockInitialValues({});
    sp = await SharedPreferences.getInstance();
    prefDs = PreferencesLocalDataSourceImpl(sp);
    await prefDs.savePreferences(prefs);

    db = AppDatabase(NativeDatabase.memory());
    InjectionContainer.init(
      db: db,
      preferencesDataSource: prefDs,
      productsDataSourceParam: ProductsLocalDataSource(
        database: db,
        sharedPreferences: sp,
      ),
      barcodeCatalogDataSourceParam:
          barcodeCatalogDs ?? BarcodeCatalogDataSource(sharedPreferences: sp),
      isAuthenticated: true,
    );

    CatalogJsonLoader.setMockJson({
      'business_models': {
        'vendor': {
          'categories': {
            'Restaurant, Bakery & Cafe': {
              'is_service': false,
              'has_mrp': true,
              'has_stock': true,
              'has_item_code': true,
              'units': ['piece', 'pack', 'box', 'kg', 'unit'],
              'default_unit': 'piece',
              'subcategories': ['Bread', 'Cakes', 'Snacks'],
              'suggested_icons': ['🥖', '🥐'],
            },
          },
        },
      },
    });
  }

  tearDown(() async {
    BarcodeScannerService.resetTestOverrides();
    await db.close();
  });

  Widget wrapWithBlocs(Widget home) {
    return MultiBlocProvider(
      providers: [
        BlocProvider<AccountBloc>(
          lazy: false,
          create: (_) => InjectionContainer.createAccountBloc(),
        ),
        BlocProvider<ProductsBloc>(
          lazy: false,
          create: (_) => InjectionContainer.createProductsBloc(),
        ),
        BlocProvider<QuickBillBloc>(
          lazy: false,
          create: (_) => InjectionContainer.createQuickBillBloc(),
        ),
      ],
      child: MaterialApp(home: home),
    );
  }

  group('BarcodePayloadParser & LookupBarcodeProductUseCase', () {
    test('parses QR JSON, KEY=VALUE payloads, units, and GTIN eligibility', () async {
      await initTestEnv();

      final jsonParsed = BarcodePayloadParser.parseRaw(
        jsonEncode({
          'name': 'Multigrain Bread',
          'unit': '2 pkt',
          'price': 55,
          'mrp': 60,
          'gst': 5,
          'hsn': '1905',
          'barcode': '4006381333931',
        }),
        hintedType: BarcodeType.qr,
      );
      expect(jsonParsed.isStructured, isTrue);
      expect(jsonParsed.name, 'Multigrain Bread');
      expect(jsonParsed.unit, 'pack');
      expect(jsonParsed.price, 55.0);
      expect(jsonParsed.mrp, 60.0);
      expect(jsonParsed.gstRate, 5.0);
      expect(jsonParsed.hsnSac, '1905');
      expect(jsonParsed.barcode, '4006381333931');
      expect(jsonParsed.barcodeType, BarcodeType.ean13);

      final kvParsed = BarcodePayloadParser.parseRaw(
        'NAME= Butter Croissant\nUNIT=box\nPRICE=120',
      );
      expect(kvParsed.isStructured, isTrue);
      expect(kvParsed.name, 'Butter Croissant');
      expect(kvParsed.unit, 'box');
      expect(kvParsed.price, 120.0);

      expect(
        BarcodePayloadParser.normalizeUnit(
          '500 ml',
          availableUnits: const ['piece', 'pack', 'litre', 'ml'],
        ),
        'ml',
      );
      expect(
        BarcodePayloadParser.normalizeUnit(
          '12 pcs',
          availableUnits: const ['piece', 'pack', 'box'],
        ),
        'piece',
      );
      expect(
        BarcodePayloadParser.composeProductName(
          brand: 'Amul',
          productName: 'Butter',
          quantityText: '500 g',
        ),
        'Amul Butter 500 g',
      );
      expect(
        BarcodePayloadParser.composeProductName(
          brand: 'Amul',
          productName: 'Amul Taaza 500 ml',
          quantityText: '500 ml',
        ),
        'Amul Taaza 500 ml',
      );

      expect(
        BarcodePayloadParser.isLookupEligibleManufacturerGtin('4006381333931'),
        isTrue,
      );
      expect(
        BarcodePayloadParser.isLookupEligibleManufacturerGtin('2000000000015'),
        isFalse,
      );
      expect(
        BarcodePayloadParser.isLookupEligibleManufacturerGtin('BX000001'),
        isFalse,
      );
    });

    test('resolves local inventory -> external catalog -> learned history -> notFound cleanly',
        () async {
      var remoteCalls = 0;
      await initTestEnv();
      final catalogDs = BarcodeCatalogDataSource(
        sharedPreferences: sp,
        remoteFetcher: (code) async {
          remoteCalls++;
          if (code == '4006381333931') {
            return const BarcodeCatalogEntry(
              barcode: '4006381333931',
              productName: 'Artisan Biscuits 200 g',
              unit: 'pack',
              brand: 'Artisan',
            );
          }
          return null;
        },
      );
      final useCase = LookupBarcodeProductUseCase(
        repository: InjectionContainer.productsRepository,
        catalogDataSource: catalogDs,
      );

      // 1. Remote external catalog match
      final remoteHit = await useCase(
        '4006381333931',
        availableUnits: const ['piece', 'pack', 'box'],
      );
      expect(remoteCalls, 1);
      expect(remoteHit.source, BarcodeLookupSource.externalCatalog);
      expect(remoteHit.suggestedName, 'Artisan Biscuits 200 g');
      expect(remoteHit.suggestedUnit, 'pack');

      // 2. Private internal code does NOT invoke remoteFetcher
      final internalMiss = await useCase('2000000000015');
      expect(remoteCalls, 1);
      expect(internalMiss.source, BarcodeLookupSource.notFound);

      // 3. Learned offline history match
      await catalogDs.learnBarcode(
        const BarcodeCatalogEntry(
          barcode: '96385074',
          productName: 'Vanilla Cupcake',
          unit: 'box',
        ),
      );
      final learnedHit = await useCase(
        '96385074',
        availableUnits: const ['piece', 'pack', 'box'],
      );
      expect(learnedHit.source, BarcodeLookupSource.learnedHistory);
      expect(learnedHit.suggestedName, 'Vanilla Cupcake');
      expect(learnedHit.suggestedUnit, 'box');

      // 4. Local active inventory takes precedence over everything
      await InjectionContainer.productsRepository.addProduct(
        const ProductItem(
          id: 'prod_inv_1',
          name: 'Local Store Tea',
          price: 150,
          unit: 'kg',
          stockQuantity: 10,
          category: 'Restaurant, Bakery & Cafe',
          barcode: '96385074',
          barcodeType: 'ean8',
        ),
      );
      final localHit = await useCase('96385074');
      expect(localHit.source, BarcodeLookupSource.localInventory);
      expect(localHit.existingProduct?.id, 'prod_inv_1');
      expect(localHit.suggestedName, 'Local Store Tea');
      expect(localHit.suggestedUnit, 'kg');
    });
  });

  group('BarcodeScannerPage & Product Workflows', () {
    testWidgets('BarcodeScannerPage desktop fallback validates and returns scanned barcode',
        (tester) async {
      await initTestEnv();
      BarcodeScannerService.debugPlatformOverride = TargetPlatform.windows;

      ScannedBarcodeData? scanned;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (ctx) => Scaffold(
              body: ElevatedButton(
                onPressed: () async {
                  scanned = await BarcodeScannerService.scanBarcode(ctx);
                },
                child: const Text('Open Scanner'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open Scanner'));
      await tester.pumpAndSettle();

      expect(find.byType(BarcodeScannerPage), findsOneWidget);
      final inputFinder =
          find.byKey(const ValueKey('manual_barcode_scanner_input'));
      expect(inputFinder, findsOneWidget);

      // Invalid EAN-13 check digit -> blocked with error message
      await tester.enterText(inputFinder, '4006381333939');
      await tester.tap(find.byKey(const ValueKey('manual_barcode_submit_btn')));
      await tester.pumpAndSettle();
      expect(find.byType(BarcodeScannerPage), findsOneWidget);
      expect(find.textContaining('Invalid EAN-13 check digit'), findsOneWidget);

      // Valid EAN-13 -> pops with ScannedBarcodeData
      await tester.enterText(inputFinder, '4006381333931');
      await tester.tap(find.byKey(const ValueKey('manual_barcode_submit_btn')));
      await tester.pumpAndSettle();
      expect(scanned, isNotNull);
      expect(scanned!.code, '4006381333931');
      expect(scanned!.type, BarcodeType.ean13);
    });

    testWidgets(
      'AddProductPage Scan barcode fills name, unit, price and persists barcode even when BarcodeSettings.enabled is false',
      (tester) async {
        tester.view.physicalSize = const Size(430, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await initTestEnv();
        await InjectionContainer.barcodeCatalogDataSource.learnBarcode(
          const BarcodeCatalogEntry(
            barcode: '4006381333931',
            productName: 'Classic Garlic Loaf',
            unit: 'pack',
            price: 65,
          ),
        );

        BarcodeScannerService.mockScanner = (_) async => const ScannedBarcodeData(
              code: '4006381333931',
              type: BarcodeType.ean13,
            );

        await tester.pumpWidget(
          wrapWithBlocs(
            const AddProductPage(
              category: 'Restaurant, Bakery & Cafe',
              businessType: BusinessType.vendor,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scanBtn = find.text('Scan barcode to fill name and unit');
        expect(scanBtn, findsOneWidget);
        await tester.tap(scanBtn);
        await tester.pumpAndSettle();

        // Name, unit and price auto-populated + scanned badge shown
        final fields = find.byType(TextField);
        expect(
          tester.widget<TextField>(fields.at(0)).controller?.text,
          'Classic Garlic Loaf',
        );
        expect(
          tester.widget<TextField>(fields.at(1)).controller?.text,
          'pack',
        );
        expect(
          tester.widget<TextField>(fields.at(2)).controller?.text,
          '65',
        );
        expect(
          find.byKey(const ValueKey('scanned_barcode_badge')),
          findsOneWidget,
        );
        expect(find.text('4006381333931 (EAN-13)'), findsOneWidget);

        await tester.tap(find.text('Save & Start Sale'));
        await tester.pumpAndSettle();

        final saved = await InjectionContainer.productsRepository
            .findActiveByBarcode('4006381333931');
        expect(saved, isNotNull);
        expect(saved!.name, 'Classic Garlic Loaf');
        expect(saved.unit, 'pack');
        expect(saved.barcodeType, 'ean13');
      },
    );

    testWidgets(
      'AddProductPage unknown barcode attaches code and notifies user to enter name & unit',
      (tester) async {
        tester.view.physicalSize = const Size(430, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await initTestEnv();
        BarcodeScannerService.mockScanner = (_) async => const ScannedBarcodeData(
              code: '96385074',
              type: BarcodeType.ean8,
            );

        await tester.pumpWidget(
          wrapWithBlocs(
            const AddProductPage(
              category: 'Restaurant, Bakery & Cafe',
              businessType: BusinessType.vendor,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('scan_barcode_fill_btn')));
        await tester.pumpAndSettle();

        expect(find.text('96385074 (EAN-8)'), findsOneWidget);
        expect(find.textContaining('Barcode 96385074 (EAN-8) attached'), findsOneWidget);

        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'Cheese Puff');
        await tester.enterText(fields.at(2), '30');
        await tester.tap(find.text('Save & Start Sale'));
        await tester.pumpAndSettle();

        final saved = await InjectionContainer.productsRepository
            .findActiveByBarcode('96385074');
        expect(saved, isNotNull);
        expect(saved!.name, 'Cheese Puff');
        expect(saved.barcodeType, 'ean8');
      },
    );

    testWidgets(
      'AddProductPage shows existing inventory match dialog and allows copying name & unit cleanly',
      (tester) async {
        tester.view.physicalSize = const Size(430, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await initTestEnv();
        await InjectionContainer.productsRepository.addProduct(
          const ProductItem(
            id: 'prod_existing',
            name: 'Chocolate Muffin',
            price: 45,
            unit: 'box',
            stockQuantity: 12,
            category: 'Restaurant, Bakery & Cafe',
            barcode: '4006381333931',
            barcodeType: 'ean13',
          ),
        );

        BarcodeScannerService.mockScanner = (_) async => const ScannedBarcodeData(
              code: '4006381333931',
              type: BarcodeType.ean13,
            );

        await tester.pumpWidget(
          wrapWithBlocs(
            const AddProductPage(
              category: 'Restaurant, Bakery & Cafe',
              businessType: BusinessType.vendor,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('scan_barcode_fill_btn')));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('barcode_existing_product_dialog')),
          findsOneWidget,
        );
        expect(find.text('Barcode Already in Inventory'), findsOneWidget);

        await tester.tap(find.text('Fill Name & Unit Only'));
        await tester.pumpAndSettle();

        final fields = find.byType(TextField);
        expect(
          tester.widget<TextField>(fields.at(0)).controller?.text,
          'Chocolate Muffin',
        );
        expect(
          tester.widget<TextField>(fields.at(1)).controller?.text,
          'box',
        );
        expect(
          find.byKey(const ValueKey('scanned_barcode_badge')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'EditProductPage barcode section Scan button fills barcode & updates detected symbology',
      (tester) async {
        tester.view.physicalSize = const Size(430, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await initTestEnv(
          prefs: const OnboardingPreferences(
            businessType: BusinessType.vendor,
            businessCategory: 'Restaurant, Bakery & Cafe',
            barcodeSettings: BarcodeSettings(enabled: true),
          ),
        );
        BarcodeScannerService.mockScanner = (_) async => const ScannedBarcodeData(
              code: '96385074',
              type: BarcodeType.ean8,
            );

        const item = ProductItem(
          id: 'prod_edit_scan',
          name: 'Fruit Bun',
          price: 25,
          unit: 'piece',
          stockQuantity: 15,
          category: 'Restaurant, Bakery & Cafe',
        );

        await tester.pumpWidget(wrapWithBlocs(const EditProductPage(product: item)));
        await tester.pumpAndSettle();

        final scanBtn = find.byKey(const ValueKey('product_barcode_scan_btn'));
        await tester.ensureVisible(scanBtn);
        await tester.tap(scanBtn);
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<TextField>(
                find.byKey(const ValueKey('product_barcode_input')),
              )
              .controller
              ?.text,
          '96385074',
        );
        expect(
          find.descendant(
            of: find.byKey(const ValueKey('product_barcode_type_chip')),
            matching: find.text('EAN-8'),
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'ProductsPage and AddProductsPage filter catalogue via scanned barcode without adding Scan text label',
      (tester) async {
        tester.view.physicalSize = const Size(430, 960);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await initTestEnv();
        await InjectionContainer.productsRepository.addProduct(
          const ProductItem(
            id: 'prod_scan_a',
            name: 'Scan Match Cake',
            price: 350,
            unit: 'box',
            stockQuantity: 4,
            category: 'Restaurant, Bakery & Cafe',
            barcode: '4006381333931',
            barcodeType: 'ean13',
          ),
        );
        await InjectionContainer.productsRepository.addProduct(
          const ProductItem(
            id: 'prod_scan_b',
            name: 'Unmatched Loaf',
            price: 40,
            unit: 'piece',
            stockQuantity: 9,
            category: 'Restaurant, Bakery & Cafe',
            barcode: '96385074',
            barcodeType: 'ean8',
          ),
        );

        BarcodeScannerService.mockScanner = (_) async => const ScannedBarcodeData(
              code: '4006381333931',
              type: BarcodeType.ean13,
            );

        // 1. ProductsPage barcode scan search
        await tester.pumpWidget(wrapWithBlocs(const ProductsPage()));
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const ValueKey('products_scan_barcode_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Scan Match Cake'), findsOneWidget);
        expect(find.text('Unmatched Loaf'), findsNothing);

        // 2. AddProductsPage barcode scan search (and ensure 'Scan' text stays absent)
        await tester.pumpWidget(wrapWithBlocs(const AddProductsPage()));
        await tester.pumpAndSettle();
        expect(find.text('Scan'), findsNothing);

        await tester.tap(
          find.byKey(const ValueKey('add_products_scan_barcode_btn')),
        );
        await tester.pumpAndSettle();

        expect(find.text('Scan Match Cake'), findsOneWidget);
        expect(find.text('Unmatched Loaf'), findsNothing);
      },
    );
  });
}
