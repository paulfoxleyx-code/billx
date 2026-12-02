import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/products/data/datasources/catalog_json_loader.dart';
import 'package:billx/features/products/data/datasources/products_local_datasource.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:billx/features/products/presentation/pages/barcode_labels_page.dart';
import 'package:billx/features/products/presentation/pages/edit_product_page.dart';
import 'package:billx/features/products/presentation/pages/product_details_page.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late PreferencesLocalDataSourceImpl prefDs;

  Future<void> initWithPrefs(OnboardingPreferences prefs) async {
    SharedPreferences.setMockInitialValues({});
    final sp = await SharedPreferences.getInstance();
    prefDs = PreferencesLocalDataSourceImpl(sp);
    await prefDs.savePreferences(prefs);

    db = AppDatabase(NativeDatabase.memory());
    InjectionContainer.init(
      db: db,
      preferencesDataSource: prefDs,
      productsDataSourceParam: ProductsLocalDataSource(database: db),
      isAuthenticated: true,
    );

    CatalogJsonLoader.setMockJson({
      'business_models': {
        'vendor': {
          'categories': {
            'Grocery & Supermarket': {
              'is_service': false,
              'has_mrp': true,
              'has_stock': true,
              'has_item_code': true,
              'units': ['piece', 'pack'],
              'default_unit': 'pack',
              'subcategories': ['Snacks', 'Beverages'],
              'suggested_icons': ['🏬'],
            },
            'NoBarcodeCat': {
              'is_service': false,
              'has_mrp': false,
              'has_stock': true,
              'has_item_code': false,
              'units': ['piece'],
              'default_unit': 'piece',
              'subcategories': ['Loose'],
              'suggested_icons': ['📦'],
            },
          },
        },
        'services': {
          'categories': {
            'Salon & Spa': {
              'is_service': true,
              'has_mrp': false,
              'has_stock': false,
              'has_item_code': false,
              'units': ['session'],
              'default_unit': 'session',
              'subcategories': ['Haircut'],
              'suggested_icons': ['✂️'],
            },
          },
        },
      },
    });
  }

  tearDown(() async {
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
      ],
      child: MaterialApp(home: home),
    );
  }

  group('AddProductPage & EditProductPage barcode UI', () {
    testWidgets('hides barcode UI when setting OFF, services, or !hasItemCode',
        (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      // 1. Setting OFF -> hidden
      await initWithPrefs(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          barcodeSettings: BarcodeSettings(enabled: false),
        ),
      );
      await tester.pumpWidget(
        wrapWithBlocs(
          const AddProductPage(
            businessType: BusinessType.vendor,
            category: 'Grocery & Supermarket',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('product_barcode_input')), findsNothing);

      // 2. Services product -> hidden even when enabled
      await db.close();
      await initWithPrefs(
        const OnboardingPreferences(
          businessType: BusinessType.services,
          businessCategory: 'Salon & Spa',
          barcodeSettings: BarcodeSettings(enabled: true),
        ),
      );
      await tester.pumpWidget(
        wrapWithBlocs(
          const AddProductPage(
            key: ValueKey('add_svc'),
            businessType: BusinessType.services,
            category: 'Salon & Spa',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('product_barcode_input')), findsNothing);

      // 3. Category with has_item_code == false -> hidden
      await db.close();
      await initWithPrefs(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'NoBarcodeCat',
          barcodeSettings: BarcodeSettings(enabled: true),
        ),
      );
      await tester.pumpWidget(
        wrapWithBlocs(
          const AddProductPage(
            key: ValueKey('add_nocode'),
            businessType: BusinessType.vendor,
            category: 'NoBarcodeCat',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('product_barcode_input')), findsNothing);
    });

    testWidgets(
        'shows barcode section on AddProductPage: validates, blocks duplicates, generates & auto-generates on save',
        (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await initWithPrefs(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          barcodeSettings: BarcodeSettings(
            enabled: true,
            defaultType: BarcodeType.code128,
            autoGenerateOnNewProduct: true,
            code128Prefix: 'GM',
          ),
        ),
      );

      await InjectionContainer.productsRepository.addProduct(
        const ProductItem(
          id: 'existing_1',
          name: 'Organic Honey',
          price: 299,
          unit: 'bottle',
          stockQuantity: 10,
          category: 'Grocery & Supermarket',
          barcode: '4006381333931',
          barcodeType: 'ean13',
        ),
      );

      await tester.pumpWidget(
        wrapWithBlocs(
          const AddProductPage(
            businessType: BusinessType.vendor,
            category: 'Grocery & Supermarket',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final inputFinder = find.byKey(const ValueKey('product_barcode_input'));
      expect(inputFinder, findsOneWidget);

      // Expand Advanced details if collapsed (just scroll into view)
      await tester.ensureVisible(inputFinder);
      await tester.pumpAndSettle();

      // Typing duplicate active EAN-13 detects EAN-13 chip and blocks save
      await tester.enterText(inputFinder, '4006381333931');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('product_barcode_type_chip')),
          matching: find.text('EAN-13'),
        ),
        findsOneWidget,
      );

      final nameField = find.byType(TextField).first;
      await tester.enterText(nameField, 'Wildflower Honey');
      await tester.enterText(find.byType(TextField).at(2), '350');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save & Add Another'));
      await tester.pumpAndSettle();
      expect(find.text('Already used by Organic Honey'), findsOneWidget);

      // Typing a valid non-duplicate manufacturer EAN-8 preserves value & detected type
      await tester.ensureVisible(inputFinder);
      await tester.enterText(inputFinder, '96385074');
      await tester.pumpAndSettle();
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('product_barcode_type_chip')),
          matching: find.text('EAN-8'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Save & Add Another'));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();

      final savedAfterMfg =
          await InjectionContainer.productsRepository.getProducts();
      final mfgHoney =
          savedAfterMfg.firstWhere((p) => p.name == 'Wildflower Honey');
      expect(mfgHoney.barcode, '96385074');
      expect(mfgHoney.barcodeType, 'ean8');

      // Second item with empty field + autoGenerateOnNewProduct -> generates code on Save
      await tester.enterText(find.byType(TextField).first, 'Forest Honey');
      await tester.enterText(find.byType(TextField).at(2), '420');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save & Add Another'));
      await tester.pumpAndSettle();
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await tester.pumpAndSettle();

      final savedAll = await InjectionContainer.productsRepository.getProducts();
      final savedHoney =
          savedAll.firstWhere((p) => p.name == 'Forest Honey');
      expect(savedHoney.barcode, 'GM000001');
      expect(savedHoney.barcodeType, 'code128');
    });

    testWidgets('EditProductPage shows barcode, Generate, Clear & validates',
        (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await initWithPrefs(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          barcodeSettings: BarcodeSettings(
            enabled: true,
            defaultType: BarcodeType.code128,
            code128Prefix: 'ED',
          ),
        ),
      );

      const product = ProductItem(
        id: 'p_edit',
        name: 'Masala Oats',
        price: 180,
        unit: 'pack',
        stockQuantity: 25,
        category: 'Grocery & Supermarket',
        barcode: 'ED000010',
        barcodeType: 'code128',
      );
      await InjectionContainer.productsRepository.addProduct(product);

      await tester.pumpWidget(
        wrapWithBlocs(const EditProductPage(product: product)),
      );
      await tester.pumpAndSettle();

      final barcodeInput = find.byKey(const ValueKey('product_barcode_input'));
      expect(barcodeInput, findsOneWidget);
      expect(find.text('ED000010'), findsWidgets);

      await tester.ensureVisible(
        find.byKey(const ValueKey('product_barcode_generate_btn')),
      );
      await tester.tap(
        find.byKey(const ValueKey('product_barcode_generate_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('ED000001'), findsWidgets);

      await tester.tap(find.byKey(const ValueKey('product_barcode_clear_btn')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<TextField>(barcodeInput).controller?.text,
        isEmpty,
      );
    });
  });

  group('ProductDetailsPage & ProductsPage -> BarcodeLabelsPage UI', () {
    testWidgets(
        'ProductDetailsPage renders BarcodeWidget, errorBuilder, Print label & Share PDF',
        (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await initWithPrefs(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          barcodeSettings: BarcodeSettings(enabled: true),
        ),
      );

      var printedCalled = false;
      var shareCalled = false;

      const product = ProductItem(
        id: 'p_det',
        name: 'Green Tea',
        price: 220,
        unit: 'box',
        stockQuantity: 15,
        category: 'Grocery & Supermarket',
        barcode: '4006381333931',
        barcodeType: 'ean13',
      );

      await tester.pumpWidget(
        wrapWithBlocs(
          ProductDetailsPage(
            product: product,
            onPrintLabelOverride: (_, _) async {
              printedCalled = true;
              return true;
            },
            onSharePdfOverride: (_, _) async {
              shareCalled = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('product_details_barcode_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('details_barcode_widget')),
        findsOneWidget,
      );
      expect(find.text('4006381333931'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('details_print_label_btn')),
      );
      await tester.tap(find.byKey(const ValueKey('details_print_label_btn')));
      await tester.pumpAndSettle();
      expect(printedCalled, isTrue);

      await tester.tap(find.byKey(const ValueKey('details_share_pdf_btn')));
      await tester.pumpAndSettle();
      expect(shareCalled, isTrue);

      // Invalid EAN-13 data triggers errorBuilder cleanly without crashing
      const badProduct = ProductItem(
        id: 'p_bad',
        name: 'Corrupt EAN',
        price: 10,
        unit: 'piece',
        stockQuantity: 1,
        category: 'Grocery & Supermarket',
        barcode: '123',
        barcodeType: 'ean13',
      );
      await tester.pumpWidget(
        wrapWithBlocs(const ProductDetailsPage(product: badProduct)),
      );
      await tester.pumpAndSettle();
      expect(find.textContaining('Invalid EAN-13 barcode data'), findsOneWidget);
    });

    testWidgets(
        'ProductsPage menu opens route-scoped BarcodeLabelsPage and Generate missing dialog works',
        (tester) async {
      tester.view.physicalSize = const Size(430, 960);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await initWithPrefs(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          barcodeSettings: BarcodeSettings(
            enabled: true,
            code128Prefix: 'PL',
            defaultCopies: 2,
          ),
        ),
      );

      await InjectionContainer.productsRepository.addProduct(
        const ProductItem(
          id: 'p_lbl_1',
          name: 'Almonds 200g',
          price: 250,
          unit: 'pack',
          stockQuantity: 10,
          category: 'Grocery & Supermarket',
          barcode: 'PL000010',
          barcodeType: 'code128',
        ),
      );
      await InjectionContainer.productsRepository.addProduct(
        const ProductItem(
          id: 'p_lbl_2',
          name: 'Cashews 200g',
          price: 300,
          unit: 'pack',
          stockQuantity: 8,
          category: 'Grocery & Supermarket',
        ),
      );

      await tester.pumpWidget(wrapWithBlocs(const ProductsPage()));
      await tester.pumpAndSettle();

      // Open overflow menu -> tap "Print barcode labels"
      final menuBtn = find.byKey(const ValueKey('products_barcode_menu_btn'));
      expect(menuBtn, findsOneWidget);
      await tester.tap(menuBtn);
      await tester.pumpAndSettle();

      expect(find.text('Print barcode labels'), findsOneWidget);
      await tester.tap(find.text('Print barcode labels'));
      await tester.pumpAndSettle();

      expect(find.byType(BarcodeLabelsPage), findsOneWidget);
      expect(find.text('Almonds 200g'), findsOneWidget);
      expect(find.text('Cashews 200g'), findsOneWidget);

      // Select all -> increment copies -> confirm generate missing
      await tester.tap(find.byKey(const ValueKey('labels_select_all_btn')));
      await tester.pumpAndSettle();
      expect(
        tester.widget<Checkbox>(find.byKey(const ValueKey('label_checkbox_p_lbl_1'))).value,
        isTrue,
      );

      await tester.tap(find.byKey(const ValueKey('copies_inc_p_lbl_1')));
      await tester.pumpAndSettle();
      expect(
        tester
            .widget<Text>(find.byKey(const ValueKey('copies_val_p_lbl_1')))
            .data,
        '3',
      );

      await tester.tap(
        find.byKey(const ValueKey('generate_missing_barcodes_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.text('Generate missing barcodes?'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('confirm_generate_missing_btn')));
      await tester.pumpAndSettle();
      expect(find.textContaining('PL000001'), findsOneWidget);
    });
  });
}
