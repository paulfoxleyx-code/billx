import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/services/thermal_printer_service.dart';
import 'package:billx/features/account/data/datasources/account_mock_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/repositories/account_repository_impl.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/domain/usecases/get_onboarding_preferences_usecase.dart';
import 'package:billx/features/account/domain/usecases/get_user_profile_usecase.dart';
import 'package:billx/features/products/data/datasources/catalog_json_loader.dart';
import 'package:billx/features/products/data/datasources/products_local_datasource.dart';
import 'package:billx/features/products/data/repositories/products_repository_impl.dart';
import 'package:billx/features/products/domain/entities/barcode_label_item.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/domain/usecases/generate_missing_barcodes_usecase.dart';
import 'package:billx/features/products/domain/usecases/get_products_usecase.dart';
import 'package:billx/features/products/presentation/bloc/barcode_labels_bloc.dart';
import 'package:billx/features/products/presentation/bloc/barcode_labels_event.dart';
import 'package:billx/features/products/presentation/bloc/barcode_labels_state.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('BarcodeLabelsBloc tests', () {
    late AppDatabase db;
    late ProductsRepositoryImpl productsRepo;
    late AccountRepositoryImpl accountRepo;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final prefDs = PreferencesLocalDataSourceImpl(sp);
      await prefDs.savePreferences(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Stationery & Office',
          paperSize: '80mm',
          barcodeSettings: BarcodeSettings(
            enabled: true,
            defaultType: BarcodeType.code128,
            code128Prefix: 'BX',
            defaultCopies: 3,
          ),
        ),
      );

      CatalogJsonLoader.setMockJson({
        'business_models': {
          'vendor': {
            'categories': {
              'Paper': {'is_service': false, 'has_item_code': true},
              'Pens': {'is_service': false, 'has_item_code': true},
              'NoCodeCat': {'is_service': false, 'has_item_code': false},
            },
          },
          'services': {
            'categories': {
              'Delivery': {'is_service': true, 'has_item_code': false},
            },
          },
        },
      });

      db = AppDatabase(NativeDatabase.memory());
      productsRepo = ProductsRepositoryImpl(
        dataSource: ProductsLocalDataSource(database: db),
      );
      accountRepo = AccountRepositoryImpl(
        dataSource: AccountMockDataSource(isAuthenticated: true),
        preferencesDataSource: prefDs,
      );

      await productsRepo.addProduct(
        const ProductItem(
          id: 'p1',
          name: 'A4 Copier Paper',
          price: 400,
          unit: 'pack',
          stockQuantity: 40,
          category: 'Paper',
          barcode: 'BX000010',
          barcodeType: 'code128',
        ),
      );
      await productsRepo.addProduct(
        const ProductItem(
          id: 'p2',
          name: 'Gel Pen',
          price: 20,
          unit: 'piece',
          stockQuantity: 100,
          category: 'Pens',
        ),
      );
      await productsRepo.addProduct(
        const ProductItem(
          id: 'p3_svc',
          name: 'Gift Wrap Service',
          price: 30,
          unit: 'service',
          stockQuantity: 0,
          category: 'Delivery',
          isService: true,
        ),
      );
      await productsRepo.addProduct(
        const ProductItem(
          id: 'p4_nocode',
          name: 'Bulk Uncoded Item',
          price: 50,
          unit: 'piece',
          stockQuantity: 5,
          category: 'NoCodeCat',
        ),
      );
    });

    tearDown(() async {
      await db.close();
    });

    test('loads eligible products, filters, steps copies, selects all & generates missing',
        () async {
      List<BarcodeLabelItem>? printedItems;
      PaperSize? usedPaperSize;
      List<BarcodeLabelItem>? sharedPdfItems;

      final bloc = BarcodeLabelsBloc(
        getProductsUseCase: GetProductsUseCase(productsRepo),
        generateMissingBarcodesUseCase:
            GenerateMissingBarcodesUseCase(productsRepo),
        getOnboardingPreferencesUseCase:
            GetOnboardingPreferencesUseCase(accountRepo),
        getUserProfileUseCase: GetUserProfileUseCase(accountRepo),
        printLabelsCallback: ({
          required items,
          required settings,
          paperSize = PaperSize.mm58,
          businessName = '',
        }) async {
          printedItems = items;
          usedPaperSize = paperSize;
          return true;
        },
        sharePdfCallback: ({
          required items,
          required settings,
          businessName = '',
        }) async {
          sharedPdfItems = items;
        },
      );

      bloc.add(const LoadBarcodeLabelsEvent(preselectedProductId: 'p1'));
      await Future<void>.delayed(const Duration(milliseconds: 80));

      var state = bloc.state as BarcodeLabelsLoadedState;
      // Excludes service p3_svc and !hasItemCode p4_nocode
      expect(state.allProducts.map((p) => p.id), containsAll(['p1', 'p2']));
      expect(state.allProducts.length, 2);
      expect(state.selectedIds, {'p1'});
      expect(state.copiesById['p1'], 3);
      expect(state.missingBarcodeCount, 1);
      expect(state.thermalPaperSize, '80mm');

      // Search + category filter
      bloc.add(const SearchBarcodeLabelsEvent('Gel'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      state = bloc.state as BarcodeLabelsLoadedState;
      expect(state.filteredProducts.map((p) => p.id), ['p2']);

      bloc.add(const SearchBarcodeLabelsEvent(''));
      bloc.add(const FilterBarcodeLabelsCategoryEvent('Paper'));
      await Future<void>.delayed(const Duration(milliseconds: 30));
      state = bloc.state as BarcodeLabelsLoadedState;
      expect(state.filteredProducts.map((p) => p.id), ['p1']);

      bloc.add(const FilterBarcodeLabelsCategoryEvent('All'));
      await Future<void>.delayed(const Duration(milliseconds: 30));

      // Generate missing barcodes -> p2 receives code
      bloc.add(const GenerateMissingBarcodesEvent());
      await Future<void>.delayed(const Duration(milliseconds: 80));
      state = bloc.state as BarcodeLabelsLoadedState;
      expect(state.missingBarcodeCount, 0);
      final p2Updated = state.allProducts.firstWhere((p) => p.id == 'p2');
      expect(p2Updated.barcode, 'BX000001');

      // Update copies & Select all -> Print & Share PDF
      bloc.add(const SelectAllBarcodeLabelsEvent(selectAll: true));
      bloc.add(
        const UpdateBarcodeLabelCopiesEvent(productId: 'p2', copies: 5),
      );
      await Future<void>.delayed(const Duration(milliseconds: 30));
      state = bloc.state as BarcodeLabelsLoadedState;
      expect(state.selectedIds, {'p1', 'p2'});
      expect(state.totalCopiesSelected, 8);

      bloc.add(const PrintBarcodeLabelsEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(printedItems?.length, 2);
      expect(usedPaperSize, PaperSize.mm80);

      bloc.add(const ShareBarcodeLabelsPdfEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(sharedPdfItems?.length, 2);
      expect(
        sharedPdfItems!.firstWhere((i) => i.productId == 'p2').copies,
        5,
      );

      await bloc.close();
    });
  });
}
