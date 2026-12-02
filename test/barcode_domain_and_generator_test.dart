import 'package:billx/core/database/app_database.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/products/data/datasources/products_local_datasource.dart';
import 'package:billx/features/products/data/models/product_item_model.dart';
import 'package:billx/features/products/data/repositories/products_repository_impl.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/domain/services/barcode_validator.dart';
import 'package:billx/features/products/domain/usecases/add_product_usecase.dart';
import 'package:billx/features/products/domain/usecases/delete_product_usecase.dart';
import 'package:billx/features/products/domain/usecases/generate_barcode_usecase.dart';
import 'package:billx/features/products/domain/usecases/generate_missing_barcodes_usecase.dart';
import 'package:billx/features/products/domain/usecases/get_products_summary_usecase.dart';
import 'package:billx/features/products/domain/usecases/get_products_usecase.dart';
import 'package:billx/features/products/domain/usecases/update_product_usecase.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/bloc/products_event.dart';
import 'package:billx/features/products/presentation/bloc/products_state.dart';
import 'package:drift/drift.dart' hide isNull, isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('BarcodeValidator & detectType', () {
    test('computes GS1 check digit for known EAN-13 4006381333931', () {
      expect(BarcodeValidator.computeGs1CheckDigit('400638133393'), 1);
      final valid = BarcodeValidator.validate('4006381333931');
      expect(valid.isValid, isTrue);
      expect(valid.detectedType, BarcodeType.ean13);

      final invalid = BarcodeValidator.validate('4006381333939');
      expect(invalid.isValid, isFalse);
      expect(invalid.errorMessage, contains('expected 1'));
    });

    test('validates EAN-8 and UPC-A check digits', () {
      expect(BarcodeValidator.computeGs1CheckDigit('9638507'), 4);
      expect(BarcodeValidator.validate('96385074').isValid, isTrue);
      expect(BarcodeValidator.validate('96385070').isValid, isFalse);

      expect(BarcodeValidator.computeGs1CheckDigit('03600029145'), 2);
      expect(BarcodeValidator.validate('036000291452').isValid, isTrue);
      expect(BarcodeValidator.validate('036000291459').isValid, isFalse);
    });

    test('detectType maps 13/12/8 digits and falls back to code128', () {
      expect(BarcodeValidator.detectType('4006381333931'), BarcodeType.ean13);
      expect(BarcodeValidator.detectType('036000291452'), BarcodeType.upca);
      expect(BarcodeValidator.detectType('96385074'), BarcodeType.ean8);
      expect(BarcodeValidator.detectType('BX000001'), BarcodeType.code128);
      expect(BarcodeValidator.detectType('1234567'), BarcodeType.code128);
      expect(BarcodeValidator.detectType('SKU-ITEM-99'), BarcodeType.code128);
    });

    test('validates Code 128 ASCII & length limit and QR length limit', () {
      expect(BarcodeValidator.validate('ITEM-001').isValid, isTrue);
      expect(
        BarcodeValidator.validate(
          'A' * (BarcodeValidator.maxCode128Length + 1),
          expectedType: BarcodeType.code128,
        ).isValid,
        isFalse,
      );
      expect(
        BarcodeValidator.validate(
          'ITEM₹01',
          expectedType: BarcodeType.code128,
        ).isValid,
        isFalse,
      );

      expect(
        BarcodeValidator.validate(
          'https://billx.in/p/123',
          expectedType: BarcodeType.qr,
        ).isValid,
        isTrue,
      );
      expect(
        BarcodeValidator.validate(
          'Q' * (BarcodeValidator.maxQrLength + 1),
          expectedType: BarcodeType.qr,
        ).isValid,
        isFalse,
      );
    });

    test('formats Code 128 <= 12 chars and in-house GS1 20-29 EAN-13', () {
      expect(BarcodeValidator.buildCode128('bx', 1), 'BX000001');
      expect(BarcodeValidator.buildCode128('shop', 42), 'SHOP000042');
      final longCode = BarcodeValidator.buildCode128('ABCD', 123456789);
      expect(longCode.length, lessThanOrEqualTo(12));

      final ean1 = BarcodeValidator.buildInHouseEan13(1);
      final ean99 = BarcodeValidator.buildInHouseEan13(99);
      expect(ean1.length, 13);
      expect(ean1.startsWith('2'), isTrue);
      expect(BarcodeValidator.isInHouseEan13(ean1), isTrue);
      expect(BarcodeValidator.isInHouseEan13(ean99), isTrue);
      expect(BarcodeValidator.validate(ean1).isValid, isTrue);

      // Manufacturer ranges must NOT qualify as in-house GS1 20-29 codes
      expect(BarcodeValidator.isInHouseEan13('4006381333931'), isFalse);
      expect(
        BarcodeValidator.resolveGeneratableType(BarcodeType.ean8),
        BarcodeType.code128,
      );
      expect(
        BarcodeValidator.resolveGeneratableType(BarcodeType.upca),
        BarcodeType.code128,
      );
    });
  });

  group('BarcodeVisibilityHelper', () {
    test('enforces all four visibility conditions strictly', () {
      const enabled = BarcodeSettings(enabled: true);
      const disabled = BarcodeSettings(enabled: false);

      expect(
        BarcodeVisibilityHelper.shouldShowBarcodeUi(
          settings: enabled,
          businessType: BusinessType.vendor,
          isService: false,
          categoryHasItemCode: true,
        ),
        isTrue,
      );
      expect(
        BarcodeVisibilityHelper.shouldShowBarcodeUi(
          settings: enabled,
          businessType: BusinessType.both,
          isService: false,
          categoryHasItemCode: true,
        ),
        isTrue,
      );
      expect(
        BarcodeVisibilityHelper.shouldShowBarcodeUi(
          settings: disabled,
          businessType: BusinessType.vendor,
          isService: false,
          categoryHasItemCode: true,
        ),
        isFalse,
      );
      expect(
        BarcodeVisibilityHelper.shouldShowBarcodeUi(
          settings: enabled,
          businessType: BusinessType.services,
          isService: false,
          categoryHasItemCode: true,
        ),
        isFalse,
      );
      expect(
        BarcodeVisibilityHelper.shouldShowBarcodeUi(
          settings: enabled,
          businessType: BusinessType.vendor,
          isService: true,
          categoryHasItemCode: true,
        ),
        isFalse,
      );
      expect(
        BarcodeVisibilityHelper.shouldShowBarcodeUi(
          settings: enabled,
          businessType: BusinessType.vendor,
          isService: false,
          categoryHasItemCode: false,
        ),
        isFalse,
      );
    });
  });

  group('GenerateBarcodeUseCase, GenerateMissingBarcodesUseCase & DB', () {
    late AppDatabase db;
    late ProductsLocalDataSource dataSource;
    late ProductsRepositoryImpl repository;
    late GenerateBarcodeUseCase generateBarcode;
    late GenerateMissingBarcodesUseCase generateMissing;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      dataSource = ProductsLocalDataSource(database: db);
      repository = ProductsRepositoryImpl(dataSource: dataSource);
      generateBarcode = GenerateBarcodeUseCase(repository);
      generateMissing = GenerateMissingBarcodesUseCase(repository);
    });

    tearDown(() async {
      await db.close();
    });

    test('uses DocumentSeries "barcode" counter with no FY reset and skips collisions',
        () async {
      const settings = BarcodeSettings(
        enabled: true,
        defaultType: BarcodeType.code128,
        code128Prefix: 'ST',
      );

      // Occupy ST000002 manually before generation reaches 2
      await repository.addProduct(
        const ProductItem(
          id: 'p_manual',
          name: 'Manual Ink Pen',
          price: 25,
          unit: 'piece',
          stockQuantity: 10,
          category: 'Stationery',
          barcode: 'ST000002',
          barcodeType: 'code128',
        ),
      );

      final first = await generateBarcode(settings: settings);
      final second = await generateBarcode(settings: settings);

      expect(first.value, 'ST000001');
      expect(first.type, BarcodeType.code128);
      // ST000002 skipped because active product owns it
      expect(second.value, 'ST000003');
      expect(second.type, BarcodeType.code128);

      final seriesRow = await (db.select(db.documentSeries)
            ..where(
              (tbl) => tbl.series.equals('barcode') & tbl.financialYear.equals(''),
            ))
          .getSingle();
      expect(seriesRow.lastNumber, 3);
    });

    test('generates GS1 20-29 EAN-13 codes when defaultType is ean13', () async {
      const settings = BarcodeSettings(
        enabled: true,
        defaultType: BarcodeType.ean13,
      );

      final generated = await generateBarcode(settings: settings);
      expect(generated.type, BarcodeType.ean13);
      expect(BarcodeValidator.isInHouseEan13(generated.value), isTrue);
      expect(BarcodeValidator.validate(generated.value).isValid, isTrue);
    });

    test('enforces active duplicate error "Already used by <name>" and allows soft-deleted reuse',
        () async {
      await repository.addProduct(
        const ProductItem(
          id: 'p1',
          name: 'Basmati Rice 5kg',
          price: 620,
          unit: 'bag',
          stockQuantity: 12,
          category: 'Grocery',
          barcode: '4006381333931',
          barcodeType: 'ean13',
        ),
      );

      await expectLater(
        repository.addProduct(
          const ProductItem(
            id: 'p2',
            name: 'Duplicate Rice',
            price: 600,
            unit: 'bag',
            stockQuantity: 4,
            category: 'Grocery',
            barcode: '4006381333931',
            barcodeType: 'ean13',
          ),
        ),
        throwsA(
          isA<DuplicateBarcodeException>().having(
            (e) => e.message,
            'message',
            'Already used by Basmati Rice 5kg',
          ),
        ),
      );

      // Direct DB insert must also fail due to partial unique index
      await expectLater(
        db.insertProduct(
          ProductsCompanion.insert(
            id: 'p_raw_dup',
            name: 'Raw Dup',
            priceMinor: 10000,
            barcode: const Value('4006381333931'),
          ),
        ),
        throwsException,
      );

      // Soft-delete p1 -> code becomes reusable immediately
      await repository.deleteProduct('p1');
      await repository.addProduct(
        const ProductItem(
          id: 'p2',
          name: 'Reassigned Rice',
          price: 610,
          unit: 'bag',
          stockQuantity: 8,
          category: 'Grocery',
          barcode: '4006381333931',
          barcodeType: 'ean13',
        ),
      );

      final found = await repository.findActiveByBarcode('4006381333931');
      expect(found?.id, 'p2');
      expect(found?.barcodeType, 'ean13');
    });

    test('GenerateMissingBarcodesUseCase skips services & existing codes in 1 tx',
        () async {
      await repository.addProduct(
        const ProductItem(
          id: 'p_missing_1',
          name: 'Coffee Beans',
          price: 350,
          unit: 'pack',
          stockQuantity: 15,
          category: 'Grocery',
        ),
      );
      await repository.addProduct(
        const ProductItem(
          id: 'p_has_mfg',
          name: 'Packaged Biscuit',
          price: 30,
          unit: 'pack',
          stockQuantity: 40,
          category: 'Grocery',
          barcode: '4006381333931',
          barcodeType: 'ean13',
        ),
      );
      await repository.addProduct(
        const ProductItem(
          id: 'p_service',
          name: 'Home Delivery Fee',
          price: 50,
          unit: 'service',
          stockQuantity: 0,
          category: 'Delivery',
          isService: true,
        ),
      );
      await repository.addProduct(
        const ProductItemModel(
          id: 'p_missing_2',
          name: 'Green Tea',
          price: 220,
          unit: 'box',
          stockQuantity: 9,
          category: 'Grocery',
        ),
      );

      final result = await generateMissing(
        settings: const BarcodeSettings(
          enabled: true,
          defaultType: BarcodeType.code128,
          code128Prefix: 'GR',
        ),
      );

      expect(result.updatedCount, 2);
      final all = await repository.getProducts();
      final byId = {for (final p in all) p.id: p};

      expect(byId['p_missing_1']!.barcode, 'GR000001');
      expect(byId['p_missing_2']!.barcode, 'GR000002');
      // Manufacturer code preserved untouched
      expect(byId['p_has_mfg']!.barcode, '4006381333931');
      expect(byId['p_has_mfg']!.barcodeType, 'ean13');
      // Service untouched
      expect(byId['p_service']!.barcode, isNull);
    });

    test('ProductsBloc handles GenerateProductBarcodeEvent & duplicate error',
        () async {
      await repository.addProduct(
        const ProductItem(
          id: 'p1',
          name: 'Notebook',
          price: 90,
          unit: 'piece',
          stockQuantity: 20,
          category: 'Stationery',
        ),
      );

      final bloc = ProductsBloc(
        getProductsUseCase: GetProductsUseCase(repository),
        getProductsSummaryUseCase: GetProductsSummaryUseCase(repository),
        deleteProductUseCase: DeleteProductUseCase(repository),
        updateProductUseCase: UpdateProductUseCase(repository),
        addProductUseCase: AddProductUseCase(repository),
        generateBarcodeUseCase: generateBarcode,
      );

      bloc.add(const LoadProductsEvent());
      await Future<void>.delayed(const Duration(milliseconds: 50));

      bloc.add(
        const GenerateProductBarcodeEvent(
          productId: 'p1',
          settings: BarcodeSettings(
            enabled: true,
            defaultType: BarcodeType.code128,
            code128Prefix: 'NB',
          ),
          updateProduct: true,
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final loaded = bloc.state as ProductsLoadedState;
      expect(loaded.generatedBarcodeValue, 'NB000001');
      expect(loaded.generatedBarcodeType, BarcodeType.code128);
      expect(loaded.barcodeGenerationNonce, 1);
      expect(loaded.allProducts.first.barcode, 'NB000001');

      bloc.add(
        const AddProductEvent(
          ProductItem(
            id: 'p2',
            name: 'Second Notebook',
            price: 95,
            unit: 'piece',
            stockQuantity: 5,
            category: 'Stationery',
            barcode: 'NB000001',
            barcodeType: 'code128',
          ),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));

      final afterDup = bloc.state as ProductsLoadedState;
      expect(afterDup.userMessage, 'Already used by Notebook');
      await bloc.close();
    });
  });
}
