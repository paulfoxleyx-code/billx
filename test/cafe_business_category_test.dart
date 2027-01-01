import 'dart:convert';
import 'dart:io';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/business_operations/domain/entities/business_vertical_catalog.dart';
import 'package:billx/features/products/data/datasources/catalog_json_loader.dart';
import 'package:billx/features/quick_bill/data/datasources/catalog_categories_datasource.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_category.dart';
import 'package:billx/features/quick_bill/domain/services/catalog_category_matcher.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    InjectionContainer.init();
    InjectionContainer.catalogCategoriesDataSource.resetCache();
  });

  group('Cafe, Coffee & Snacks business category', () {
    test(
      'is registered in curated vendor lists, external catalog JSON, and item templates',
      () {
        expect(
          SelectBusinessTypePage.vendorCategories,
          contains('Cafe, Coffee & Snacks'),
        );
        expect(
          CatalogCategoriesDataSource.curatedVendorCategories,
          contains('Cafe, Coffee & Snacks'),
        );

        final categoriesRaw = File('assets/data/business_catalog_categories.json')
            .readAsStringSync();
        final ds = InjectionContainer.catalogCategoriesDataSource;
        ds.loadFromRawJson(categoriesRaw);

        final cafeBundle = ds.getCuratedBundle(
          'Cafe, Coffee & Snacks',
          BusinessType.vendor,
        );
        expect(cafeBundle, isNotNull);
        expect(
          cafeBundle!.categories.map((c) => c.categoryName),
          containsAll(<String>[
            'Espresso & Hot Coffee',
            'Chai & Specialty Tea',
            'Cold Coffee & Shakes',
            'Sandwiches & Wraps',
            'Fries, Nachos & Snacks',
            'Cakes, Muffins & Pastries',
            'Breakfast & Combos',
          ]),
        );
        expect(cafeBundle.banners, hasLength(3));

        final templatesJson = jsonDecode(
          File('assets/data/business_catalog_templates.json').readAsStringSync(),
        ) as Map<String, dynamic>;
        final vendorTemplates = ((templatesJson['business_models']
                as Map<String, dynamic>)['vendor']
            as Map<String, dynamic>)['categories'] as Map<String, dynamic>;
        expect(vendorTemplates.containsKey('Cafe, Coffee & Snacks'), isTrue);

        final pattern = CategoryPattern.fromJson(
          'Cafe, Coffee & Snacks',
          vendorTemplates['Cafe, Coffee & Snacks'] as Map<String, dynamic>,
        );
        expect(pattern.defaultUnit, 'cup');
        expect(pattern.priceLabel, 'Cafe menu price (₹)');
        expect(pattern.isService, isFalse);
      },
    );

    test(
      'resolves Cafe vertical spec, QuickBill sections, and matcher while excluding Internet Cafe',
      () {
        final cafeSpec = BusinessVerticalCatalog.resolve(
          businessType: BusinessType.vendor,
          category: 'Cafe, Coffee & Snacks',
        );
        expect(cafeSpec.key, 'cafe');
        expect(cafeSpec.displayName, 'Cafe, Coffee & Snacks');
        expect(cafeSpec.hubTitle, 'Cafe Bar & Counter Operations');

        final restaurantSpec = BusinessVerticalCatalog.resolve(
          businessType: BusinessType.vendor,
          category: 'Restaurant, Bakery & Cafe',
        );
        expect(restaurantSpec.key, 'restaurant');

        // Explicitly do NOT match Internet Cafe as a food cafe!
        final internetCafeSpec = BusinessVerticalCatalog.resolve(
          businessType: BusinessType.services,
          category: 'Internet Cafe',
        );
        expect(internetCafeSpec.key, isNot('cafe'));
        expect(internetCafeSpec.key, isNot('restaurant'));

        final internetCaps = InventoryCapabilities.defaultsFor(
          businessType: BusinessType.services,
          category: 'Internet Cafe',
        );
        expect(internetCaps.allowFractionalQuantities, isFalse);
        expect(internetCaps.trackCostAndMargin, isFalse);

        final cafeCaps = InventoryCapabilities.defaultsFor(
          businessType: BusinessType.vendor,
          category: 'Cafe, Coffee & Snacks',
        );
        expect(cafeCaps.trackCostAndMargin, isTrue);
        expect(cafeCaps.allowFractionalQuantities, isTrue);
        expect(cafeCaps.trackInventory, isFalse);

        final sections = QuickBillCategoriesData.getSectionsForCategory(
          'Cafe, Coffee & Snacks',
          BusinessType.vendor,
        );
        expect(sections, hasLength(2));
        expect(sections.first.sectionTitle, 'Coffee, Tea & Drinks');
        expect(sections.last.sectionTitle, 'Snacks, Bites & Bakery');

        final internetSections = QuickBillCategoriesData.getSectionsForCategory(
          'Internet Cafe',
          BusinessType.vendor,
        );
        expect(internetSections, isEmpty);

        final cafeCards =
            sections.expand((s) => s.items).toList(growable: false);
        expect(
          CatalogCategoryMatcher.normalizeForCatalog(
            rawCategory: 'Coffee',
            productName: 'Hazelnut Cappuccino',
            cards: cafeCards,
          ).category,
          'Espresso & Hot Coffee',
        );
        expect(
          CatalogCategoryMatcher.normalizeForCatalog(
            rawCategory: 'Snacks',
            productName: 'Peri Peri Fries',
            cards: cafeCards,
          ).category,
          'Fries, Nachos & Snacks',
        );
        expect(
          CatalogCategoryMatcher.normalizeForCatalog(
            rawCategory: 'Sandwich',
            productName: 'Grilled Cheese Sandwich',
            cards: cafeCards,
          ).category,
          'Sandwiches & Wraps',
        );
      },
    );

    testWidgets(
      'SelectBusinessTypePage displays and selects Cafe, Coffee & Snacks chip',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(820, 1180));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(
          BlocProvider<AccountBloc>(
            create: (_) => InjectionContainer.createAccountBloc(),
            child: const MaterialApp(
              home: SelectBusinessTypePage(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final cafeChip = find.byKey(
          const ValueKey('category_chip_Cafe, Coffee & Snacks'),
        );
        expect(cafeChip, findsOneWidget);

        await tester.ensureVisible(cafeChip);
        await tester.tap(cafeChip);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('onboarding_vertical_preview_cafe')),
          findsOneWidget,
        );
        expect(
          find.text('Cafe Bar & Counter Operations Included'),
          findsOneWidget,
        );
      },
    );
  });
}
