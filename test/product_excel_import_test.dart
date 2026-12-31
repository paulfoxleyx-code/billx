import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:billx/core/backup/excel/backup_file_picker.dart';
import 'package:billx/core/backup/excel/backup_manual_saver.dart';
import 'package:billx/core/backup/excel/ooxml_workbook.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/account/presentation/pages/setup_complete_page.dart';
import 'package:billx/features/products/data/datasources/product_import_history_store.dart';
import 'package:billx/features/products/data/datasources/products_local_datasource.dart';
import 'package:billx/features/products/domain/entities/product_excel_import.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/domain/services/product_excel_file_picker.dart';
import 'package:billx/features/products/domain/services/product_spreadsheet_parser.dart';
import 'package:billx/features/products/domain/usecases/import_products_from_excel_usecase.dart';
import 'package:billx/features/products/domain/usecases/undo_product_excel_import_usecase.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/bloc/products_state.dart';
import 'package:billx/features/products/presentation/pages/empty_products_page.dart';
import 'package:billx/features/products/presentation/pages/excel_product_import_page.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeFilePickerAdapter implements RawFilePickerAdapter {
  PickedBackupFile? nextFile;

  _FakeFilePickerAdapter();

  @override
  Future<PickedBackupFile?> pick({
    required FileType type,
    List<String>? allowedExtensions,
    required String dialogTitle,
  }) async {
    return nextFile;
  }
}

class _FakeSaveFileAdapter implements RawSaveFileAdapter {
  String? lastFileName;
  Uint8List? lastBytes;

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required String dialogTitle,
  }) async {
    lastFileName = fileName;
    lastBytes = bytes;
    return Uri.parse('content://downloads/$fileName');
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ProductSpreadsheetParser & Auto Column Detection', () {
    test(
        'parses .xlsx with common column aliases, currency symbols, Excel percentage floats, and detects duplicates',
        () {
      final bytes = OoxmlWorkbookWriter.write([
        OoxmlSheetData(
          name: 'StockList',
          headers: const [
            'Item Name',
            'Rate',
            'UOM',
            'Qty',
            'Group',
            'GST %',
            'MRP',
            'Cost',
            'EAN',
            'SKU',
            'HSN',
            'Min Stock',
            'Rack',
            'Notes',
          ],
          rows: [
            [
              const OoxmlCell.text('Basmati Rice'),
              const OoxmlCell.text('₹1,250.50'),
              const OoxmlCell.text('bag'),
              const OoxmlCell.decimal(12.5),
              const OoxmlCell.text('Grains'),
              const OoxmlCell.decimal(0.05), // 5% stored by Excel as 0.05
              const OoxmlCell.money(1400),
              const OoxmlCell.money(1100),
              const OoxmlCell.text('8901234567890'),
              const OoxmlCell.text('GR-01'),
              const OoxmlCell.text('1006'),
              const OoxmlCell.integer(3),
              const OoxmlCell.text('A2'),
              const OoxmlCell.text('Premium rice'),
            ],
            [
              const OoxmlCell.text('Existing Oil'),
              const OoxmlCell.money(150),
              const OoxmlCell.text('bottle'),
              const OoxmlCell.integer(10),
              const OoxmlCell.text('Oils'),
              const OoxmlCell.text('18%'),
              null,
              null,
              const OoxmlCell.text('BX000001'),
              null,
              null,
              null,
              null,
              null,
            ],
            [
              const OoxmlCell.text(''), // missing name -> invalid
              const OoxmlCell.money(50),
              null,
              null,
              null,
              null,
              null,
              null,
              null,
              null,
              null,
              null,
              null,
              null,
            ],
          ],
        ),
      ]);

      final doc = ProductSpreadsheetParser.parseBytes(
        fileName: 'shop_items.xlsx',
        bytes: bytes,
      );
      expect(doc.sheets.length, 1);
      final sheet = doc.sheets.first;

      final mapping = ProductSpreadsheetParser.autoDetectMappings(sheet.headers);
      expect(mapping[ProductImportField.name], 0);
      expect(mapping[ProductImportField.price], 1);
      expect(mapping[ProductImportField.unit], 2);
      expect(mapping[ProductImportField.stockQuantity], 3);
      expect(mapping[ProductImportField.category], 4);
      expect(mapping[ProductImportField.gstRate], 5);
      expect(mapping[ProductImportField.mrp], 6);
      expect(mapping[ProductImportField.costPrice], 7);
      expect(mapping[ProductImportField.barcode], 8);
      expect(mapping[ProductImportField.itemCode], 9);
      expect(mapping[ProductImportField.hsnSac], 10);
      expect(mapping[ProductImportField.lowStockThreshold], 11);
      expect(mapping[ProductImportField.shelfLocation], 12);
      expect(mapping[ProductImportField.description], 13);

      const existing = ProductItem(
        id: 'existing_1',
        name: 'Existing Oil',
        price: 140,
        unit: 'bottle',
        stockQuantity: 5,
        category: 'Oils',
        barcode: 'BX000001',
      );

      final rows = ProductSpreadsheetParser.buildPreviewRows(
        sheet: sheet,
        columnMapping: mapping,
        existingProducts: const [existing],
        duplicateMode: ProductImportDuplicateMode.skip,
        defaultCategory: 'General',
        isService: false,
      );

      expect(rows.length, 3);

      expect(rows[0].action, ProductImportRowAction.add);
      expect(rows[0].name, 'Basmati Rice');
      expect(rows[0].price, 1250.50);
      expect(rows[0].unit, 'bag');
      expect(rows[0].stockQuantity, 12.5);
      expect(rows[0].gstRate, 5.0);
      expect(rows[0].barcode, '8901234567890');
      expect(rows[0].barcodeType, 'ean13');
      expect(rows[0].shelfLocation, 'A2');

      expect(rows[1].action, ProductImportRowAction.skipDuplicate);
      expect(rows[1].matchedExisting?.id, 'existing_1');

      expect(rows[2].action, ProductImportRowAction.invalid);
      expect(rows[2].errors, contains('Missing product name'));
    });

    test('parses UTF-8 BOM CSV with quoted commas and rejects legacy .xls', () {
      const csvText =
          '\uFEFFProduct Name,Selling Price,Unit,Stock,Category\n'
          '"Sugar, Refined",48.50,kg,30,Grocery\n'
          'Tea Powder,120,pack,15,Beverages\n';
      final doc = ProductSpreadsheetParser.parseBytes(
        fileName: 'catalog.csv',
        bytes: Uint8List.fromList(utf8.encode(csvText)),
      );
      final sheet = doc.sheets.single;
      final mapping = ProductSpreadsheetParser.autoDetectMappings(sheet.headers);
      final rows = ProductSpreadsheetParser.buildPreviewRows(
        sheet: sheet,
        columnMapping: mapping,
        existingProducts: const [],
        duplicateMode: ProductImportDuplicateMode.skip,
        defaultCategory: 'General',
        isService: false,
      );

      expect(rows.length, 2);
      expect(rows[0].name, 'Sugar, Refined');
      expect(rows[0].price, 48.50);
      expect(rows[1].name, 'Tea Powder');

      expect(
        () => ProductSpreadsheetParser.parseBytes(
          fileName: 'old_list.xls',
          bytes: Uint8List.fromList([1, 2, 3, 4]),
        ),
        throwsFormatException,
      );
    });

    test('sample .xlsx template round-trips through parser with zero errors', () {
      final templateBytes = ProductSpreadsheetParser.buildSampleTemplateXlsx(
        isService: false,
        defaultCategory: 'Grocery & Supermarket',
      );
      final doc = ProductSpreadsheetParser.parseBytes(
        fileName: 'billx_products_template.xlsx',
        bytes: templateBytes,
      );
      final sheet = doc.sheets.single;
      final mapping = ProductSpreadsheetParser.autoDetectMappings(sheet.headers);
      final rows = ProductSpreadsheetParser.buildPreviewRows(
        sheet: sheet,
        columnMapping: mapping,
        existingProducts: const [],
        duplicateMode: ProductImportDuplicateMode.skip,
        defaultCategory: 'Grocery & Supermarket',
        isService: false,
      );

      expect(rows.length, 2);
      expect(rows.every((r) => r.action == ProductImportRowAction.add), isTrue);
    });
  });

  group('SQLite Persistence, Duplicate Prevention & Wrong-File Undo', () {
    late AppDatabase db;
    late SharedPreferences prefs;
    late ProductsLocalDataSource productsDs;
    late SharedPrefsProductImportHistoryStore historyStore;
    late ImportProductsFromExcelUseCase importUseCase;
    late UndoProductExcelImportUseCase undoUseCase;

    setUp(() async {
      SharedPreferences.setMockInitialValues({'billx_is_authenticated': true});
      prefs = await SharedPreferences.getInstance();
      db = AppDatabase(NativeDatabase.memory());
      final prefDs = PreferencesLocalDataSourceImpl(prefs);
      final accountDs = AccountLocalDataSource(
        sharedPreferences: prefs,
        preferencesDataSource: prefDs,
      );
      productsDs = ProductsLocalDataSource(
        database: db,
        sharedPreferences: prefs,
      );
      historyStore = SharedPrefsProductImportHistoryStore(
        getSharedPreferences: () async => prefs,
      );
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
        preferencesDataSource: prefDs,
      );
      InjectionContainer.setProductExcelImportOverrides(
        historyStore: historyStore,
      );
      // Keep unused variable referenced cleanly
      expect(accountDs, isNotNull);

      importUseCase = ImportProductsFromExcelUseCase(
        repository: InjectionContainer.productsRepository,
        historyStore: historyStore,
      );
      undoUseCase = UndoProductExcelImportUseCase(
        repository: InjectionContainer.productsRepository,
        historyStore: historyStore,
      );
    });

    tearDown(() async {
      await db.close();
    });

    test(
        'imports Excel products once, avoids duplicates on re-upload, and undoes wrong upload cleanly (including restoring updated items)',
        () async {
      // Seed one pre-existing product
      await InjectionContainer.productsRepository.addProduct(
        const ProductItem(
          id: 'seed_1',
          name: 'Classic Bread',
          price: 40,
          unit: 'loaf',
          stockQuantity: 10,
          category: 'Bakery',
        ),
      );

      final excelBytes = OoxmlWorkbookWriter.write([
        OoxmlSheetData(
          name: 'Items',
          headers: const ['Product Name', 'Price', 'Unit', 'Stock', 'Category'],
          rows: [
            [
              const OoxmlCell.text('Classic Bread'),
              const OoxmlCell.money(45),
              const OoxmlCell.text('loaf'),
              const OoxmlCell.integer(20),
              const OoxmlCell.text('Bakery'),
            ],
            [
              const OoxmlCell.text('Wrong Item A'),
              const OoxmlCell.money(99),
              const OoxmlCell.text('piece'),
              const OoxmlCell.integer(5),
              const OoxmlCell.text('General'),
            ],
            [
              const OoxmlCell.text('Wrong Item B'),
              const OoxmlCell.money(199),
              const OoxmlCell.text('box'),
              const OoxmlCell.integer(8),
              const OoxmlCell.text('General'),
            ],
          ],
        ),
      ]);

      final doc = ProductSpreadsheetParser.parseBytes(
        fileName: 'wrong_upload.xlsx',
        bytes: excelBytes,
      );
      final sheet = doc.sheets.single;
      final mapping = ProductSpreadsheetParser.autoDetectMappings(sheet.headers);

      // 1. Upload with Skip mode -> adds 2 new items, skips duplicate Classic Bread
      final existing1 = await InjectionContainer.productsRepository.getProducts();
      final previewSkip = ProductSpreadsheetParser.buildPreviewRows(
        sheet: sheet,
        columnMapping: mapping,
        existingProducts: existing1,
        duplicateMode: ProductImportDuplicateMode.skip,
        defaultCategory: 'General',
        isService: false,
      );
      final res1 = await importUseCase(
        fileName: 'wrong_upload.xlsx',
        sheetName: sheet.name,
        rows: previewSkip,
        isService: false,
      );
      expect(res1.addedCount, 2);
      expect(res1.skippedDuplicateCount, 1);

      var allAfterImport =
          await InjectionContainer.productsRepository.getProducts();
      expect(allAfterImport.map((p) => p.name),
          containsAll(['Classic Bread', 'Wrong Item A', 'Wrong Item B']));
      expect(allAfterImport.length, 3);

      // 2. Re-uploading same file in Skip mode adds 0 duplicates
      final previewReupload = ProductSpreadsheetParser.buildPreviewRows(
        sheet: sheet,
        columnMapping: mapping,
        existingProducts: allAfterImport,
        duplicateMode: ProductImportDuplicateMode.skip,
        defaultCategory: 'General',
        isService: false,
      );
      final resReupload = await importUseCase(
        fileName: 'wrong_upload.xlsx',
        sheetName: sheet.name,
        rows: previewReupload,
        isService: false,
      );
      expect(resReupload.totalImported, 0);
      expect(resReupload.skippedDuplicateCount, 3);
      expect(
        (await InjectionContainer.productsRepository.getProducts()).length,
        3,
      );

      // 3. Undo the wrong upload -> removes Wrong Item A & B, keeps Classic Bread
      final undoRes = await undoUseCase(res1.batch!);
      expect(undoRes.deletedCount, 2);
      final afterUndo = await InjectionContainer.productsRepository.getProducts();
      expect(afterUndo.map((p) => p.name).toList(), ['Classic Bread']);
      expect(await historyStore.getBatches(), isEmpty);

      // 4. Test Update mode + rollback snapshot restoration
      final previewUpdate = ProductSpreadsheetParser.buildPreviewRows(
        sheet: sheet,
        columnMapping: mapping,
        existingProducts: afterUndo,
        duplicateMode: ProductImportDuplicateMode.update,
        defaultCategory: 'General',
        isService: false,
      );
      final resUpdate = await importUseCase(
        fileName: 'updated_wrong.xlsx',
        sheetName: sheet.name,
        rows: previewUpdate,
        isService: false,
      );
      expect(resUpdate.addedCount, 2);
      expect(resUpdate.updatedCount, 1);

      final updatedBread = (await InjectionContainer.productsRepository.getProducts())
          .firstWhere((p) => p.id == 'seed_1');
      expect(updatedBread.price, 45.0);
      expect(updatedBread.stockQuantity, 20);

      final undoUpdate = await undoUseCase(resUpdate.batch!);
      expect(undoUpdate.deletedCount, 2);
      expect(undoUpdate.restoredCount, 1);

      final restoredList =
          await InjectionContainer.productsRepository.getProducts();
      expect(restoredList.length, 1);
      expect(restoredList.single.id, 'seed_1');
      expect(restoredList.single.price, 40.0);
      expect(restoredList.single.stockQuantity, 10);
      expect(productsDs, isNotNull);
    });
  });

  group('Excel Upload UI Flow, Quick Bill Visibility & Wrong Upload Undo', () {
    late _FakeFilePickerAdapter fakePicker;
    late _FakeSaveFileAdapter fakeSaver;

    setUp(() {
      fakePicker = _FakeFilePickerAdapter();
      fakeSaver = _FakeSaveFileAdapter();
      InjectionContainer.init(
        isAuthenticated: true,
        productImportHistoryStoreParam: InMemoryProductImportHistoryStore(),
        productExcelFilePickerParam: ProductExcelFilePicker(adapter: fakePicker),
      );
      InjectionContainer.setExcelBackupOverrides(
        manualSaver: BackupManualSaver(
          adapter: fakeSaver,
          writeDesktopFileIfPath: false,
        ),
      );
    });

    Widget wrapWithBlocs(Widget child) {
      return MultiBlocProvider(
        key: UniqueKey(),
        providers: [
          BlocProvider<AccountBloc>(
            create: (_) => InjectionContainer.createAccountBloc()
              ..add(
                const SavePreferencesEvent(
                  OnboardingPreferences(
                    businessType: BusinessType.vendor,
                    businessCategory: 'Grocery & Supermarket',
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
        child: MaterialApp(home: child),
      );
    }

    testWidgets(
        'EmptyProductsPage -> Import Excel -> Preview -> Confirm shows in ProductsPage & Quick Bill, and Remove Upload deletes wrong file cleanly',
        (tester) async {
      final sampleXlsx = OoxmlWorkbookWriter.write([
        OoxmlSheetData(
          name: 'Catalog',
          headers: const ['Name', 'Selling Price', 'Unit', 'Stock', 'Category'],
          rows: [
            [
              const OoxmlCell.text('Organic Honey 500g'),
              const OoxmlCell.money(280),
              const OoxmlCell.text('jar'),
              const OoxmlCell.integer(18),
              const OoxmlCell.text('Grocery & Supermarket'),
            ],
            [
              const OoxmlCell.text('Green Tea Pack'),
              const OoxmlCell.money(160),
              const OoxmlCell.text('pack'),
              const OoxmlCell.integer(25),
              const OoxmlCell.text('Grocery & Supermarket'),
            ],
          ],
        ),
      ]);
      fakePicker.nextFile = PickedBackupFile(
        fileName: 'groceries_march.xlsx',
        bytes: sampleXlsx,
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(wrapWithBlocs(const ProductsPage()));
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pumpAndSettle();

      // Initially empty -> EmptyProductsPage shows Import from Excel CTA
      expect(find.byType(EmptyProductsPage), findsOneWidget);
      expect(
        find.byKey(const ValueKey('empty_products_import_excel_btn')),
        findsOneWidget,
      );

      // Open Excel Import page
      await tester.tap(
        find.byKey(const ValueKey('empty_products_import_excel_btn')),
      );
      await tester.pumpAndSettle();
      expect(find.byType(ExcelProductImportPage), findsOneWidget);

      // Download sample template works
      await tester.tap(
        find.byKey(const ValueKey('excel_import_download_template_btn')),
      );
      await tester.pumpAndSettle();
      expect(fakeSaver.lastFileName, 'billx_products_template.xlsx');
      expect(fakeSaver.lastBytes, isNotEmpty);

      // Pick Excel file -> opens Preview BEFORE saving
      await tester.tap(
        find.byKey(const ValueKey('excel_import_pick_file_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('groceries_march.xlsx'), findsOneWidget);
      expect(find.text('2 Ready to add'), findsOneWidget);
      expect(find.text('Organic Honey 500g'), findsOneWidget);
      expect(find.text('Green Tea Pack'), findsOneWidget);

      // Confirm import
      await tester.tap(find.byKey(const ValueKey('excel_import_confirm_btn')));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // ProductsPage now displays imported items (no EmptyProductsPage!)
      expect(find.byType(EmptyProductsPage), findsNothing);
      expect(find.text('Organic Honey 500g'), findsOneWidget);
      expect(find.text('Green Tea Pack'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('products_excel_history_btn')),
        findsOneWidget,
      );

      // Also verify items appear immediately in Quick Bill (AddProductsPage)
      await tester.pumpWidget(wrapWithBlocs(const AddProductsPage()));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();
      expect(find.text('Organic Honey 500g'), findsOneWidget);
      expect(find.text('Green Tea Pack'), findsOneWidget);

      // Return to ProductsPage and remove the wrong upload from Excel Uploads history
      await tester.pumpWidget(wrapWithBlocs(const ProductsPage()));
      await tester.pump(const Duration(milliseconds: 150));
      await tester.pumpAndSettle();

      await tester.tap(
        find.byKey(const ValueKey('products_excel_history_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Excel Upload History'), findsOneWidget);
      expect(find.text('groceries_march.xlsx'), findsOneWidget);

      await tester.tap(find.text('Remove'));
      await tester.pumpAndSettle();

      expect(find.text('Remove Excel upload?'), findsOneWidget);
      await tester.tap(
        find.byKey(const ValueKey('confirm_undo_excel_import_btn')),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Back to EmptyProductsPage: wrong upload products are gone!
      expect(find.byType(EmptyProductsPage), findsOneWidget);
      expect(find.text('Organic Honey 500g'), findsNothing);
    });

    testWidgets(
        'SetupCompletePage exposes Excel import button and opens ExcelProductImportPage',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        wrapWithBlocs(
          const SetupCompletePage(
            ownerName: 'Paul',
            businessName: 'Sunrise Mart',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('setup_complete_import_excel_btn')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('setup_complete_import_excel_btn')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ExcelProductImportPage), findsOneWidget);
    });

    test(
      'File-backed SQLite persists Excel items with custom/aisle categories across full AppDatabase close & reopen',
      () async {
        final tempDir =
            Directory.systemTemp.createTempSync('billx_excel_restart_');
        addTearDown(() async {
          await InjectionContainer.closeDatabase();
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });

        final dbFile = File('${tempDir.path}/billx_test.sqlite');
        SharedPreferences.setMockInitialValues({
          'billx_is_authenticated': true,
          'billx_pref_business_type': 'vendor',
          'billx_pref_business_category': 'Cosmetics & Beauty Store',
          'billx_pref_onboarding_completed': true,
        });

        Future<void> openSession() async {
          final prefs = await SharedPreferences.getInstance();
          final prefDs = PreferencesLocalDataSourceImpl(prefs);
          InjectionContainer.initProduction(
            isAuthenticated: true,
            sharedPreferences: prefs,
            db: AppDatabase(NativeDatabase(dbFile)),
            preferencesDataSource: prefDs,
          );
        }

        // Session 1: Import Excel rows with item-level Category values.
        await openSession();
        final excelBytes = OoxmlWorkbookWriter.write([
          OoxmlSheetData(
            name: 'Cosmetics',
            headers: const ['Name', 'Selling Price', 'Unit', 'Stock', 'Category'],
            rows: [
              [
                const OoxmlCell.text('Glow Vitamin C Serum'),
                const OoxmlCell.money(650),
                const OoxmlCell.text('bottle'),
                const OoxmlCell.integer(20),
                const OoxmlCell.text('Skincare'),
              ],
              [
                const OoxmlCell.text('Velvet Matte Lipstick'),
                const OoxmlCell.money(499),
                const OoxmlCell.text('piece'),
                const OoxmlCell.integer(35),
                const OoxmlCell.text('Lipsticks'),
              ],
            ],
          ),
        ]);

        final doc = ProductSpreadsheetParser.parseBytes(
          fileName: 'cosmetics_catalogue.xlsx',
          bytes: excelBytes,
        );
        final sheet = doc.sheets.single;
        final mapping =
            ProductSpreadsheetParser.autoDetectMappings(sheet.headers);
        final preview = ProductSpreadsheetParser.buildPreviewRows(
          sheet: sheet,
          columnMapping: mapping,
          existingProducts: const [],
          duplicateMode: ProductImportDuplicateMode.skip,
          defaultCategory: 'Cosmetics & Beauty Store',
          isService: false,
        );

        final importRes = await InjectionContainer
            .createImportProductsFromExcelUseCase()(
          fileName: 'cosmetics_catalogue.xlsx',
          sheetName: sheet.name,
          rows: preview,
          isService: false,
          fileBytes: excelBytes,
        );
        expect(importRes.addedCount, 2);

        // Close SQLite completely and reopen a fresh session on the same file.
        await InjectionContainer.closeDatabase();
        await openSession();

        // Query with businessType + onboarding businessCategory (as billing does):
        final visibleInBilling =
            await InjectionContainer.productsRepository.getProducts(
          businessType: BusinessType.vendor,
          category: 'Cosmetics & Beauty Store',
        );
        expect(
          visibleInBilling.map((p) => p.name),
          containsAll(['Glow Vitamin C Serum', 'Velvet Matte Lipstick']),
        );

        // Unfiltered query for ProductsPage & re-upload duplicate check:
        final allItems =
            await InjectionContainer.productsRepository.getProducts();
        expect(allItems.length, 2);

        final reuploadPreview = ProductSpreadsheetParser.buildPreviewRows(
          sheet: sheet,
          columnMapping: mapping,
          existingProducts: allItems,
          duplicateMode: ProductImportDuplicateMode.skip,
          defaultCategory: 'Cosmetics & Beauty Store',
          isService: false,
        );
        expect(
          reuploadPreview
              .every((r) => r.action == ProductImportRowAction.skipDuplicate),
          isTrue,
        );

        // Verify the uploaded Excel file bytes & categories themselves are stored
        // inside local SQLite (AppDatabase) and survive full DB close & reopen.
        final storedBatches =
            await InjectionContainer.productImportHistoryStore.getBatches();
        expect(storedBatches.length, 1);
        expect(storedBatches.single.hasStoredFile, isTrue);
        expect(storedBatches.single.fileSizeBytes, excelBytes.length);
        expect(storedBatches.single.categories, ['Skincare', 'Lipsticks']);
        final storedBytes = await InjectionContainer.productImportHistoryStore
            .getBatchFileBytes(storedBatches.single.batchId);
        expect(storedBytes, excelBytes);
      },
    );

    testWidgets(
      'App reopen UI: Excel products with item categories stay visible in AddProductsPage & ProductsPage and re-upload shows duplicate guidance banner',
      (tester) async {
        final historyStore = InMemoryProductImportHistoryStore();
        InjectionContainer.init(
          isAuthenticated: true,
          productImportHistoryStoreParam: historyStore,
          productExcelFilePickerParam: ProductExcelFilePicker(adapter: fakePicker),
        );

        final excelBytes = OoxmlWorkbookWriter.write([
          OoxmlSheetData(
            name: 'Cosmetics',
            headers: const ['Name', 'Selling Price', 'Unit', 'Stock', 'Category'],
            rows: [
              [
                const OoxmlCell.text('Glow Vitamin C Serum'),
                const OoxmlCell.money(650),
                const OoxmlCell.text('bottle'),
                const OoxmlCell.integer(20),
                const OoxmlCell.text('Skincare'),
              ],
              [
                const OoxmlCell.text('Velvet Matte Lipstick'),
                const OoxmlCell.money(499),
                const OoxmlCell.text('piece'),
                const OoxmlCell.integer(35),
                const OoxmlCell.text('Lipsticks'),
              ],
            ],
          ),
        ]);
        fakePicker.nextFile = PickedBackupFile(
          fileName: 'cosmetics_catalogue.xlsx',
          bytes: excelBytes,
        );

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        // Session 1: import Excel items whose Category column uses item-level
        // categories ('Skincare', 'Lipsticks') on a Cosmetics store.
        await tester.pumpWidget(wrapWithBlocs(const ProductsPage()));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('empty_products_import_excel_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('excel_import_pick_file_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('excel_import_confirm_btn')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(find.text('Glow Vitamin C Serum'), findsOneWidget);
        expect(find.text('Velvet Matte Lipstick'), findsOneWidget);

        // Session 2: simulate closing & reopening with fresh BLoCs over the
        // same persisted catalogue and shared BLoC tree across tabs.
        final existingDs = InjectionContainer.productsDataSource;
        InjectionContainer.init(
          isAuthenticated: true,
          productsDataSourceParam: existingDs,
          productImportHistoryStoreParam: historyStore,
          productExcelFilePickerParam: ProductExcelFilePicker(adapter: fakePicker),
        );

        var showProductsTab = false;
        await tester.pumpWidget(
          MultiBlocProvider(
            key: UniqueKey(),
            providers: [
              BlocProvider<AccountBloc>(
                create: (_) => InjectionContainer.createAccountBloc()
                  ..add(
                    const SavePreferencesEvent(
                      OnboardingPreferences(
                        businessType: BusinessType.vendor,
                        businessCategory: 'Cosmetics & Beauty Store',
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
            child: StatefulBuilder(
              builder: (context, setHostState) => MaterialApp(
                home: showProductsTab
                    ? const ProductsPage()
                    : Scaffold(
                        body: const AddProductsPage(),
                        floatingActionButton: FloatingActionButton(
                          key: const ValueKey('switch_to_products_tab'),
                          onPressed: () =>
                              setHostState(() => showProductsTab = true),
                        ),
                      ),
              ),
            ),
          ),
        );
        await tester.pump(const Duration(milliseconds: 250));
        await tester.pumpAndSettle();

        // 1. Create Bill (AddProductsPage) after reopen shows all Excel items
        expect(find.text('No Products Added Yet'), findsNothing);
        expect(find.text('Glow Vitamin C Serum'), findsOneWidget);
        expect(find.text('Velvet Matte Lipstick'), findsOneWidget);

        // 2. Switching to ProductsPage with same shared ProductsBloc keeps all items
        await tester.tap(find.byKey(const ValueKey('switch_to_products_tab')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(find.byType(EmptyProductsPage), findsNothing);
        expect(find.text('Glow Vitamin C Serum'), findsOneWidget);
        expect(find.text('Velvet Matte Lipstick'), findsOneWidget);

        // 3. Re-uploading the same Excel shows clear duplicate explanation banner
        await tester.tap(find.byKey(const ValueKey('products_import_excel_btn')));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('excel_import_pick_file_btn')),
        );
        await tester.pumpAndSettle();

        expect(find.text('2 Duplicates skipped'), findsOneWidget);
        expect(
          find.byKey(const ValueKey('excel_import_all_duplicates_banner')),
          findsOneWidget,
        );
      },
    );

    test(
      'DriftProductImportHistoryStore migrates legacy SharedPreferences batches into local SQLite cleanly',
      () async {
        SharedPreferences.setMockInitialValues({});
        final prefs = await SharedPreferences.getInstance();
        final legacyStore = SharedPrefsProductImportHistoryStore(
          getSharedPreferences: () async => prefs,
        );
        await legacyStore.addBatch(
          ProductImportBatch(
            batchId: 'legacy_batch_1',
            fileName: 'old_list.xlsx',
            sheetName: 'Sheet1',
            importedAtUtc: DateTime.utc(2026, 12, 1, 9),
            createdProductIds: const ['p1'],
            categories: const ['Beverages'],
          ),
        );

        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);
        final driftStore = DriftProductImportHistoryStore(
          database: db,
          legacyPrefsStore: legacyStore,
        );

        final migrated = await driftStore.getBatches();
        expect(migrated.length, 1);
        expect(migrated.single.batchId, 'legacy_batch_1');
        expect(migrated.single.categories, ['Beverages']);
        expect(await legacyStore.getBatches(), isEmpty);
      },
    );

    testWidgets(
      'Excel upload without Category requires category selection, categorizes imported products across Create Bill & Products, and allows saving stored file from DB',
      (tester) async {
        final noCategoryXlsx = OoxmlWorkbookWriter.write([
          OoxmlSheetData(
            name: 'Items',
            headers: const ['Product Name', 'Selling Price', 'Unit', 'Stock'],
            rows: [
              [
                const OoxmlCell.text('Filter Coffee 250g'),
                const OoxmlCell.money(210),
                const OoxmlCell.text('pack'),
                const OoxmlCell.integer(15),
              ],
              [
                const OoxmlCell.text('Masala Chai'),
                const OoxmlCell.money(140),
                const OoxmlCell.text('pack'),
                const OoxmlCell.integer(22),
              ],
            ],
          ),
        ]);
        fakePicker.nextFile = PickedBackupFile(
          fileName: 'uncategorized_drinks.xlsx',
          bytes: noCategoryXlsx,
        );

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(wrapWithBlocs(const ProductsPage()));
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('empty_products_import_excel_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('excel_import_pick_file_btn')),
        );
        await tester.pumpAndSettle();

        // Products without categories must be flagged until a category is assigned
        expect(
          find.byKey(const ValueKey('excel_import_categorization_card')),
          findsOneWidget,
        );
        expect(
          find.text('Categorize Excel Products (2 missing)'),
          findsOneWidget,
        );
        expect(find.text('Import 0 Products'), findsOneWidget);

        // Assign category right on the import screen
        final catInput =
            find.byKey(const ValueKey('excel_import_custom_category_input'));
        await tester.ensureVisible(catInput);
        await tester.pumpAndSettle();
        await tester.enterText(catInput, 'Beverages');
        await tester.pump();
        final applyBtn =
            find.byKey(const ValueKey('excel_import_apply_category_btn'));
        await tester.ensureVisible(applyBtn);
        await tester.pumpAndSettle();
        await tester.tap(applyBtn);
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('excel_import_categorized_summary_card')),
          findsOneWidget,
        );
        expect(find.text('Import 2 Products'), findsOneWidget);

        // Confirm import
        await tester.tap(find.byKey(const ValueKey('excel_import_confirm_btn')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        // Verify stored in ProductsBloc state with assigned 'Beverages' category
        final productsState = tester
            .element(find.byType(ProductsPage))
            .read<ProductsBloc>()
            .state as ProductsLoadedState;
        expect(productsState.allProducts.length, 2);
        expect(
          productsState.allProducts.every((p) => p.category == 'Beverages'),
          isTrue,
        );

        // ProductsPage shows 'Beverages' category filter chip
        expect(find.text('Beverages'), findsWidgets);

        // Open Excel upload history -> shows 'Saved in local DB' + category + Save button
        final historyBtn =
            find.byKey(const ValueKey('products_excel_history_btn'));
        await tester.ensureVisible(historyBtn);
        await tester.pumpAndSettle();
        await tester.tap(historyBtn);
        await tester.pumpAndSettle();
        expect(find.text('Saved in local DB'), findsOneWidget);
        expect(find.text('Save'), findsOneWidget);

        await tester.tap(find.text('Save'));
        await tester.pumpAndSettle();
        expect(fakeSaver.lastFileName, 'uncategorized_drinks.xlsx');
        expect(fakeSaver.lastBytes, noCategoryXlsx);

        // Dismiss sheet cleanly and test Create Bill category filtering
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        await tester.pumpWidget(wrapWithBlocs(const AddProductsPage()));
        await tester.pump(const Duration(milliseconds: 150));
        await tester.pumpAndSettle();

        expect(
          find.byKey(const ValueKey('quick_bill_product_category_chips')),
          findsOneWidget,
        );
        final bevChip =
            find.byKey(const ValueKey('quick_bill_cat_chip_beverages'));
        expect(bevChip, findsOneWidget);
        await tester.ensureVisible(bevChip);
        await tester.pumpAndSettle();
        await tester.tap(bevChip);
        await tester.pumpAndSettle();
        expect(find.text('Filter Coffee 250g'), findsOneWidget);
        expect(find.text('Masala Chai'), findsOneWidget);
      },
    );

    testWidgets(
      'Custom business upload auto-merges Excel Category & Subcategory tiles into Create Bill',
      (tester) async {
        final customXlsx = OoxmlWorkbookWriter.write([
          OoxmlSheetData(
            name: 'Furniture',
            headers: const [
              'Product Name',
              'Price',
              'Unit',
              'Stock',
              'Category',
              'Subcategory',
            ],
            rows: [
              [
                const OoxmlCell.text('Oak Study Desk'),
                const OoxmlCell.money(12500),
                const OoxmlCell.text('piece'),
                const OoxmlCell.integer(4),
                const OoxmlCell.text('Office Furniture'),
                const OoxmlCell.text('Desks'),
              ],
            ],
          ),
        ]);
        fakePicker.nextFile = PickedBackupFile(
          fileName: 'furniture_catalog.xlsx',
          bytes: customXlsx,
        );

        Widget buildCustomHost(Widget home) {
          return MultiBlocProvider(
            key: UniqueKey(),
            providers: [
              BlocProvider<AccountBloc>(
                create: (_) => InjectionContainer.createAccountBloc()
                  ..add(
                    const SavePreferencesEvent(
                      OnboardingPreferences(
                        businessType: BusinessType.vendor,
                        businessCategory: 'Custom Furniture Shop',
                        isCustomCategory: true,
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

        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        await tester.pumpWidget(buildCustomHost(const ProductsPage()));
        await tester.pump(const Duration(milliseconds: 120));
        await tester.pumpAndSettle();

        await tester.tap(
          find.byKey(const ValueKey('empty_products_import_excel_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(
          find.byKey(const ValueKey('excel_import_pick_file_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const ValueKey('excel_import_confirm_btn')));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        await tester.pumpWidget(buildCustomHost(const AddProductsPage()));
        await tester.pump(const Duration(milliseconds: 200));
        await tester.pumpAndSettle();

        expect(find.text('Excel & Custom Categories'), findsOneWidget);
        expect(find.text('Office Furniture'), findsOneWidget);
        expect(find.text('Oak Study Desk'), findsOneWidget);
      },
    );
  });
}
