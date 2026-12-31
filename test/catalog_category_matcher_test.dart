import 'package:billx/core/backup/excel/backup_file_picker.dart';
import 'package:billx/core/backup/excel/ooxml_workbook.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/products/domain/entities/product_excel_import.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/domain/services/product_excel_file_picker.dart';
import 'package:billx/features/products/domain/services/product_spreadsheet_parser.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/excel_product_import_page.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_category.dart';
import 'package:billx/features/quick_bill/domain/services/catalog_category_matcher.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/category_products_page.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFilePickerAdapter implements RawFilePickerAdapter {
  PickedBackupFile? nextFile;

  @override
  Future<PickedBackupFile?> pick({
    required FileType type,
    List<String>? allowedExtensions,
    required String dialogTitle,
  }) async {
    return nextFile;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CatalogCategoryMatcher Unit Tests (Cosmetics & General)', () {
    final cosmeticsCards = QuickBillCategoriesData.getCosmeticsSections()
        .expand((s) => s.items)
        .toList(growable: false);

    test(
        'Maps Excel cosmetics labels ("Perfume", "Makeup", "Kajal", "Serum") to exact store visual cards',
        () {
      final lipstick = CatalogCategoryMatcher.normalizeForCatalog(
        rawCategory: 'Makeup',
        productName: 'Velvet Matte Lipstick',
        cards: cosmeticsCards,
      );
      expect(lipstick.category, 'Lip & Cheek Makeup');

      final foundation = CatalogCategoryMatcher.normalizeForCatalog(
        rawCategory: 'Makeup',
        productName: 'Fit Me Matte Foundation',
        cards: cosmeticsCards,
      );
      expect(foundation.category, 'Face & Eye Makeup');

      final perfume = CatalogCategoryMatcher.normalizeForCatalog(
        rawCategory: 'Perfume',
        productName: 'Oud Royal Eau De Parfum 100ml',
        cards: cosmeticsCards,
      );
      expect(perfume.category, 'Fragrances & Mists');

      final skincare = CatalogCategoryMatcher.normalizeForCatalog(
        rawCategory: 'Skincare',
        productName: 'Vitamin C Daily Face Serum',
        cards: cosmeticsCards,
      );
      expect(skincare.category, 'Skincare & Serums');

      final haircare = CatalogCategoryMatcher.normalizeForCatalog(
        rawCategory: 'Hair Oil',
        productName: 'Argan Onion Hair Oil',
        cards: cosmeticsCards,
      );
      expect(haircare.category, 'Haircare & Oils');

      final custom = CatalogCategoryMatcher.normalizeForCatalog(
        rawCategory: 'Soy Aromatherapy Candles',
        productName: 'Lavender Scented Candle',
        cards: cosmeticsCards,
      );
      expect(custom.category, 'Soy Aromatherapy Candles');
    });

    test(
        'CategoryProductsPage matcher separates Lip vs Face cards cleanly even when sharing filterKey',
        () {
      final lipCard =
          cosmeticsCards.firstWhere((c) => c.title == 'Lip & Cheek Makeup');
      final faceCard =
          cosmeticsCards.firstWhere((c) => c.title == 'Face & Eye Makeup');
      final fragranceCard =
          cosmeticsCards.firstWhere((c) => c.title == 'Fragrances & Mists');

      const lipProd = ProductItem(
        id: 'p1',
        name: 'Ruby Woo Matte Lipstick',
        price: 1200,
        unit: 'piece',
        stockQuantity: 5,
        category: 'Lip & Cheek Makeup',
      );
      const faceProd = ProductItem(
        id: 'p2',
        name: 'Compact Matte Powder',
        price: 650,
        unit: 'piece',
        stockQuantity: 8,
        category: 'Face & Eye Makeup',
      );
      const legacyPerfumeProd = ProductItem(
        id: 'p3',
        name: 'Luxury Jasmine Mist',
        price: 899,
        unit: 'bottle',
        stockQuantity: 4,
        category: 'Perfumes',
      );

      expect(
        CatalogCategoryMatcher.matchesCategoryCard(
          product: lipProd,
          category: lipCard,
          allCategoryCards: cosmeticsCards,
        ),
        isTrue,
      );
      expect(
        CatalogCategoryMatcher.matchesCategoryCard(
          product: lipProd,
          category: faceCard,
          allCategoryCards: cosmeticsCards,
        ),
        isFalse,
      );
      expect(
        CatalogCategoryMatcher.matchesCategoryCard(
          product: faceProd,
          category: faceCard,
          allCategoryCards: cosmeticsCards,
        ),
        isTrue,
      );
      expect(
        CatalogCategoryMatcher.matchesCategoryCard(
          product: legacyPerfumeProd,
          category: fragranceCard,
          allCategoryCards: cosmeticsCards,
        ),
        isTrue,
      );
    });

    test('ProductSpreadsheetParser normalizes categories when catalog cards are provided',
        () {
      final bytes = OoxmlWorkbookWriter.write([
        OoxmlSheetData(
          name: 'CosmeticsStock',
          headers: const ['Product Name', 'Price', 'Unit', 'Stock', 'Category'],
          rows: const [
            [
              OoxmlCell.text('Oud Elixir Parfum'),
              OoxmlCell.integer(1500),
              OoxmlCell.text('bottle'),
              OoxmlCell.integer(6),
              OoxmlCell.text('Perfume'),
            ],
            [
              OoxmlCell.text('Silk Kajal Liner'),
              OoxmlCell.integer(299),
              OoxmlCell.text('piece'),
              OoxmlCell.integer(12),
              OoxmlCell.text('Makeup'),
            ],
          ],
        ),
      ]);

      final sheet = ProductSpreadsheetParser.parseBytes(
        fileName: 'cosmetics.xlsx',
        bytes: bytes,
      ).sheets.single;
      final mapping = ProductSpreadsheetParser.autoDetectMappings(sheet.headers);

      final preview = ProductSpreadsheetParser.buildPreviewRows(
        sheet: sheet,
        columnMapping: mapping,
        existingProducts: const [],
        duplicateMode: ProductImportDuplicateMode.skip,
        defaultCategory: 'Cosmetics & Beauty Store',
        isService: false,
        requireCategory: true,
        catalogCategoryCards: cosmeticsCards,
      );

      expect(preview[0].action, ProductImportRowAction.add);
      expect(preview[0].category, 'Fragrances & Mists');
      expect(preview[1].action, ProductImportRowAction.add);
      expect(preview[1].category, 'Face & Eye Makeup');
    });
  });

  group('End-to-End Cosmetics Excel Upload -> Visual Store Categories', () {
    testWidgets(
        'Excel products with "Perfume", "Makeup" & custom category appear inside Cosmetics cards on Create Bill',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final fakePicker = _FakeFilePickerAdapter();
      InjectionContainer.init(
        isAuthenticated: true,
        productExcelFilePickerParam: ProductExcelFilePicker(
          adapter: fakePicker,
        ),
      );
      InjectionContainer.catalogCategoriesDataSource.resetCache();

      final xlsx = OoxmlWorkbookWriter.write([
        OoxmlSheetData(
          name: 'Cosmetics',
          headers: const ['Product Name', 'Price', 'Unit', 'Stock', 'Category'],
          rows: const [
            [
              OoxmlCell.text('Arabian Oud Perfume'),
              OoxmlCell.integer(1499),
              OoxmlCell.text('bottle'),
              OoxmlCell.integer(10),
              OoxmlCell.text('Perfume'),
            ],
            [
              OoxmlCell.text('Velvet Rose Lipstick'),
              OoxmlCell.integer(499),
              OoxmlCell.text('piece'),
              OoxmlCell.integer(15),
              OoxmlCell.text('Makeup'),
            ],
            [
              OoxmlCell.text('Luxury Soy Candle'),
              OoxmlCell.integer(799),
              OoxmlCell.text('piece'),
              OoxmlCell.integer(5),
              OoxmlCell.text('Custom Spa Oils'),
            ],
          ],
        ),
      ]);
      fakePicker.nextFile = PickedBackupFile(
        fileName: 'cosmetics_inventory.xlsx',
        bytes: xlsx,
      );

      Widget buildHost(Widget home) {
        return MultiBlocProvider(
          key: UniqueKey(),
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc()
                ..add(
                  const SavePreferencesEvent(
                    OnboardingPreferences(
                      businessType: BusinessType.vendor,
                      businessCategory: 'Cosmetics & Beauty Store',
                      isCustomCategory: false,
                      isOnboardingCompleted: true,
                    ),
                  ),
                ),
            ),
            BlocProvider<ProductsBloc>(
              create: (_) => InjectionContainer.createProductsBloc(),
            ),
            BlocProvider<QuickBillBloc>(
              create: (_) => InjectionContainer.createQuickBillBloc(),
            ),
          ],
          child: MaterialApp(home: home),
        );
      }

      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildHost(const ProductsPage()));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('empty_products_import_excel_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ExcelProductImportPage), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('excel_import_pick_file_btn')),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('excel_import_confirm_btn')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Open Create Bill -> AddProductsPage for Cosmetics & Beauty Store
      await tester.pumpWidget(buildHost(const AddProductsPage()));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Extra Excel category card should also appear dynamically
      expect(find.text('Custom Spa Oils'), findsOneWidget);

      // Tap Fragrances & Mists visual tile -> Arabian Oud Perfume is right inside
      final fragTile = find.text('Fragrances & Mists').first;
      await tester.ensureVisible(fragTile);
      await tester.tap(fragTile);
      await tester.pumpAndSettle();

      expect(find.byType(CategoryProductsPage), findsOneWidget);
      expect(find.text('Arabian Oud Perfume'), findsOneWidget);

      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      // Tap Lip & Cheek Makeup visual tile -> Velvet Rose Lipstick is right inside
      final lipTile = find.text('Lip & Cheek Makeup').first;
      await tester.ensureVisible(lipTile);
      await tester.tap(lipTile);
      await tester.pumpAndSettle();

      expect(find.text('Velvet Rose Lipstick'), findsOneWidget);
    });
  });
}
