import 'dart:convert';
import 'dart:io';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/widgets/category_visual_widget.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:billx/features/quick_bill/data/datasources/catalog_categories_datasource.dart';
import 'package:billx/features/quick_bill/domain/entities/catalog_category_models.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_category.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/category_products_page.dart';
import 'package:billx/features/quick_bill/presentation/widgets/custom_categories_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    ProductsMockDataSource.enableDemoProducts = false;
    SharedPreferences.setMockInitialValues({});
    InjectionContainer.init();
    InjectionContainer.catalogCategoriesDataSource.resetCache();
  });

  group('External JSON Catalog Schema & Validation', () {
    test(
      'business_catalog_categories.json contains all 16 hardcoded business types with valid cat_id & sub_cat_id links and images',
      () async {
        final raw = File('assets/data/business_catalog_categories.json')
            .readAsStringSync();
        final ds = InjectionContainer.catalogCategoriesDataSource;
        ds.loadFromRawJson(raw);

        for (final vendorCat in CatalogCategoriesDataSource.curatedVendorCategories) {
          final bundle = ds.getCuratedBundle(vendorCat, BusinessType.vendor);
          expect(bundle, isNotNull, reason: 'Missing vendor bundle for $vendorCat');
          expect(bundle!.categories.isNotEmpty, isTrue);
          expect(bundle.subcategories.isNotEmpty, isTrue);

          final catIds = <int>{};
          for (final cat in bundle.categories) {
            expect(cat.catId, greaterThan(0));
            expect(cat.categoryName.isNotEmpty, isTrue);
            expect(cat.categoryImage.isNotEmpty, isTrue);
            expect(catIds.add(cat.catId), isTrue);
          }
          for (final sub in bundle.subcategories) {
            expect(sub.subCatId, greaterThan(0));
            expect(catIds.contains(sub.catId), isTrue);
            expect(sub.subcategoryName.isNotEmpty, isTrue);
            expect(sub.subCatImage.isNotEmpty, isTrue);
          }
        }

        for (final serviceCat in CatalogCategoriesDataSource.curatedServiceCategories) {
          final bundle = ds.getCuratedBundle(serviceCat, BusinessType.services);
          expect(bundle, isNotNull, reason: 'Missing service bundle for $serviceCat');
          expect(bundle!.categories.isNotEmpty, isTrue);
          expect(bundle.subcategories.isNotEmpty, isTrue);

          final catIds = bundle.categories.map((c) => c.catId).toSet();
          for (final cat in bundle.categories) {
            expect(cat.categoryImage.isNotEmpty, isTrue);
          }
          for (final sub in bundle.subcategories) {
            expect(catIds.contains(sub.catId), isTrue);
            expect(sub.subCatImage.isNotEmpty, isTrue);
          }
        }

        // Explicitly check Books & Stationery Store categories & subcategories
        final stationery = ds.getCuratedBundle(
          'Books & Stationery Store',
          BusinessType.vendor,
        )!;
        final copier = stationery.categories.firstWhere(
          (c) => c.categoryName == 'Copier Paper',
        );
        expect(copier.catId, 801);
        expect(copier.categoryImage, '📄');

        final copierSubs = stationery.subcategoriesForCategory(copier.catId);
        expect(copierSubs.map((s) => s.subcategoryName), contains('A4 75GSM Ream'));
        expect(
          copierSubs.firstWhere((s) => s.subcategoryName == 'A4 75GSM Ream').subCatImage,
          '📄',
        );
        expect(
          copierSubs.firstWhere((s) => s.subcategoryName == 'Legal Size').subCatImage,
          '📜',
        );
      },
    );

    test('parses and validates minimal external JSON schema cleanly', () {
      final minimalJson = json.encode({
        'categories': [
          {
            'cat_id': 1,
            'category_name': 'Living Room',
            'category_image': '',
          },
          {
            'cat_id': 2,
            'category_name': 'Bedroom',
            'category_image': 'assets/images/bedroom.png',
          },
        ],
        'subcategories': [
          {
            'sub_cat_id': 101,
            'cat_id': 1,
            'subcategory_name': '3-Seater Sofa',
            'sub_cat_image': '',
          },
          {
            'sub_cat_id': 201,
            'cat_id': 2,
            'subcategory_name': 'King Bed',
            'sub_cat_image': 'https://example.com/bed.png',
          },
        ],
      });

      final bundle = BusinessCatalogBundle.parseExternalJson(
        minimalJson,
        businessType: BusinessType.vendor,
        businessCategoryName: 'Furniture',
      );

      expect(bundle.categories.length, 2);
      expect(bundle.subcategories.length, 2);
      expect(bundle.categories.first.catId, 1);
      expect(bundle.categories.first.categoryName, 'Living Room');
      expect(bundle.categories.first.categoryImage, '');
      expect(bundle.subcategoriesForCategory(1).first.subCatId, 101);
      expect(bundle.subcategoriesForCategory(1).first.subcategoryName, '3-Seater Sofa');

      final roundTrip = bundle.toExternalJsonMap();
      expect((roundTrip['categories'] as List).first['cat_id'], 1);
      expect((roundTrip['categories'] as List).first['category_name'], 'Living Room');
      expect((roundTrip['subcategories'] as List).first['sub_cat_id'], 101);
      expect((roundTrip['subcategories'] as List).first['cat_id'], 1);
    });

    test('rejects external JSON when subcategory cat_id references unknown category', () {
      final brokenJson = json.encode({
        'categories': [
          {'cat_id': 1, 'category_name': 'Living Room', 'category_image': ''},
        ],
        'subcategories': [
          {
            'sub_cat_id': 999,
            'cat_id': 42,
            'subcategory_name': 'Orphan Sub',
            'sub_cat_image': '',
          },
        ],
      });

      expect(
        () => BusinessCatalogBundle.parseExternalJson(
          brokenJson,
          businessType: BusinessType.vendor,
          businessCategoryName: 'Furniture',
        ),
        throwsA(isA<FormatException>()),
      );
    });

    test(
      'QuickBillCategoriesData returns empty sections & banners for unlisted custom categories like Furniture',
      () {
        expect(
          QuickBillCategoriesData.getSectionsForCategory(
            'Furniture',
            BusinessType.vendor,
          ),
          isEmpty,
        );
        expect(
          QuickBillCategoriesData.getBannersForCategory(
            'Furniture',
            BusinessType.vendor,
          ),
          isEmpty,
        );
        expect(
          QuickBillCategoriesData.getSectionsForCategory(
            'Books & Stationery Store',
            BusinessType.vendor,
            isCustomCategory: true,
          ),
          isEmpty,
        );
      },
    );
  });

  group('Custom ("Other") Business Type - Zero Preset Images & Optional JSON Setup', () {
    Widget buildApp({
      required Widget home,
      OnboardingPreferences prefs = const OnboardingPreferences(
        businessType: BusinessType.vendor,
        businessCategory: 'Furniture',
        isCustomCategory: true,
        isOnboardingCompleted: true,
      ),
    }) {
      final accountBloc = InjectionContainer.createAccountBloc();
      accountBloc.add(SavePreferencesEvent(prefs));
      return MultiBlocProvider(
        providers: [
          BlocProvider<AccountBloc>.value(value: accountBloc),
          BlocProvider<QuickBillBloc>(
            create: (_) => InjectionContainer.createQuickBillBloc(),
          ),
          BlocProvider<ProductsBloc>(
            create: (_) => InjectionContainer.createProductsBloc(),
          ),
        ],
        child: MaterialApp(home: home),
      );
    }

    testWidgets(
      'AddProductsPage hides all preset images, Grocery sections and banners for custom Furniture business',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildApp(home: const AddProductsPage()));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // Shows custom category name without preset category emojis
        expect(find.text('Furniture'), findsOneWidget);
        expect(find.text('🏬'), findsNothing);
        expect(find.text('🌾'), findsNothing);
        expect(find.text('🛋️'), findsNothing);

        // No Shop by Store or Grocery sections appear
        expect(find.text('Shop by Store'), findsNothing);
        expect(find.text('Fresh items'), findsNothing);
        expect(find.text('Fresh Vegetables'), findsNothing);
        expect(find.text('General Stock'), findsNothing);

        // Clean empty state and optional custom category configurator appear
        expect(find.text('No Products Added Yet'), findsOneWidget);
        expect(find.byKey(const Key('manage_custom_categories_btn')), findsOneWidget);
      },
    );

    testWidgets(
      'Custom user can add categories & subcategories via simple form (no JSON UI) and browse without images',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildApp(home: const AddProductsPage()));
        await tester.pumpAndSettle();

        expect(find.text('Set Categories / JSON'), findsNothing);
        expect(find.text('Add Categories'), findsOneWidget);

        // Open CustomCategoriesSheet
        await tester.tap(find.byKey(const Key('manage_custom_categories_btn')));
        await tester.pumpAndSettle();
        expect(find.byType(CustomCategoriesSheet), findsOneWidget);

        // Ensure developer JSON buttons / copy UI are completely removed
        expect(find.text('Import JSON File'), findsNothing);
        expect(find.text('Paste / Edit JSON'), findsNothing);
        expect(find.text('Apply JSON'), findsNothing);
        expect(find.text('Copy'), findsNothing);

        // Add custom category & subcategory via normal form
        await tester.enterText(
          find.byKey(const Key('custom_cat_name_input')),
          'Living Room',
        );
        await tester.tap(find.byKey(const Key('custom_add_category_btn')));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('custom_subcat_name_input')),
          '3-Seater Sofa',
        );
        await tester.tap(find.byKey(const Key('custom_add_subcategory_btn')));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Done'));
        await tester.pumpAndSettle();

        // Custom category renders cleanly as text-only card (no CategoryVisualWidget)
        expect(find.text('Living Room'), findsOneWidget);
        expect(find.byType(CategoryVisualWidget), findsNothing);

        // Tap Living Room -> opens CategoryProductsPage with text-only subcategory rail
        await tester.tap(find.text('Living Room'));
        await tester.pumpAndSettle();

        expect(find.byType(CategoryProductsPage), findsOneWidget);
        expect(find.text('3-Seater Sofa'), findsOneWidget);
        expect(find.byType(CategoryVisualWidget), findsNothing);
      },
    );

    testWidgets(
      'Cosmetics & Beauty Store is curated in AddProductsPage and does not show custom category button',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildApp(
            prefs: const OnboardingPreferences(
              businessType: BusinessType.vendor,
              businessCategory: 'Cosmetics & Beauty Store',
              isCustomCategory: false,
              isOnboardingCompleted: true,
            ),
            home: const AddProductsPage(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cosmetics & Beauty Store'), findsOneWidget);
        expect(find.text('Skincare & Serums'), findsOneWidget);
        expect(find.byKey(const Key('manage_custom_categories_btn')), findsNothing);
      },
    );

    testWidgets(
      'Custom user adding a product without photo does not display fake preset icon in AddProductsPage',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(buildApp(home: const AddProductsPage()));
        await tester.pumpAndSettle();

        await tester.tap(find.text('Add Product'));
        await tester.pumpAndSettle();
        expect(find.byType(AddProductPage), findsOneWidget);

        // No preset emoji in AddProductPage header for custom business type
        expect(find.text('🏬'), findsNothing);
        expect(find.text('🛋️'), findsNothing);

        // Enter product name & price and save without picking photo/icon
        final fields = find.byType(TextField);
        await tester.enterText(fields.at(0), 'Teak Dining Table');
        await tester.enterText(fields.at(2), '25000');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save & Start Sale'));
        await tester.pumpAndSettle();

        expect(find.byType(AddProductsPage), findsOneWidget);
        expect(find.text('Teak Dining Table'), findsOneWidget);
        expect(find.text('🏬'), findsNothing);
        expect(find.text('📦'), findsNothing);
      },
    );

    testWidgets(
      'Curated Books & Stationery Store loads JSON categories and unique subcategory images in CategoryProductsPage',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final raw = File('assets/data/business_catalog_categories.json')
            .readAsStringSync();
        InjectionContainer.catalogCategoriesDataSource.loadFromRawJson(raw);

        await tester.pumpWidget(
          buildApp(
            prefs: const OnboardingPreferences(
              businessType: BusinessType.vendor,
              businessCategory: 'Books & Stationery Store',
              isCustomCategory: false,
              isOnboardingCompleted: true,
            ),
            home: const AddProductsPage(),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Books & Stationery Store'), findsOneWidget);
        expect(find.text('Paper & Notebooks'), findsOneWidget);
        expect(find.text('Copier Paper'), findsOneWidget);

        // Tap Copier Paper -> verifies subcategory images render per subcategory
        await tester.tap(find.text('Copier Paper'));
        await tester.pumpAndSettle();

        expect(find.byType(CategoryProductsPage), findsOneWidget);
        expect(find.text('A4 75GSM Ream'), findsOneWidget);
        expect(find.text('Legal Size'), findsOneWidget);
        // Unique subcategory image for Legal Size ('📜') and A4 75GSM Ream ('📄')
        expect(find.text('📜'), findsOneWidget);
        expect(find.text('📄'), findsWidgets);
      },
    );

    testWidgets(
      'SelectBusinessTypePage Other flow saves custom Furniture category and keeps AddProductsPage free of preset images',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final accountBloc = InjectionContainer.createAccountBloc();
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<AccountBloc>.value(value: accountBloc),
              BlocProvider<QuickBillBloc>(
                create: (_) => InjectionContainer.createQuickBillBloc(),
              ),
              BlocProvider<ProductsBloc>(
                create: (_) => InjectionContainer.createProductsBloc(),
              ),
            ],
            child: MaterialApp(
              home: Builder(
                builder: (ctx) => SelectBusinessTypePage(
                  onContinue: () {
                    Navigator.of(ctx).pushReplacement(
                      MaterialPageRoute(
                        builder: (_) => const AddProductsPage(),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.widgetWithText(FilterChip, 'Other'),
          100,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.tap(find.widgetWithText(FilterChip, 'Other'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.byKey(const Key('custom_category_input')),
          'Furniture',
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue to Printing Setup'));
        await tester.pumpAndSettle();

        expect(find.byType(AddProductsPage), findsOneWidget);
        expect(find.text('Furniture'), findsOneWidget);
        expect(find.text('Shop by Store'), findsNothing);
        expect(find.text('Fresh Vegetables'), findsNothing);
        expect(find.text('🏬'), findsNothing);
      },
    );
  });
}
