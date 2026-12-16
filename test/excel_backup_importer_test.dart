import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/backup/excel/excel_backup_importer.dart';
import 'package:billx/core/backup/excel/excel_backup_schema.dart';
import 'package:billx/core/backup/excel/ooxml_workbook.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/security/pin_storage_service.dart';
import 'package:billx/core/services/zip_archive.dart';
import 'package:billx/core/utils/uuid_generator.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/models/user_profile_model.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/products/data/datasources/products_local_datasource.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ExcelBackupImporter', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('billx_excel_imp_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    Future<
        ({
          Uint8List bytes,
          String prodUuid,
          String softDeletedProdUuid,
          String partyUuid,
          String invoiceUuid,
          String quoteUuid,
          String logoPath,
        })> buildFullSampleBackup() async {
      SharedPreferences.setMockInitialValues({});
      final srcPrefs = await SharedPreferences.getInstance();
      final srcDb = AppDatabase(NativeDatabase.memory());
      try {
        final prefDs = PreferencesLocalDataSourceImpl(srcPrefs);
        final accountDs = AccountLocalDataSource(
          sharedPreferences: srcPrefs,
          preferencesDataSource: prefDs,
        );

        final srcLogoDir = Directory('${tempDir.path}${Platform.pathSeparator}src_logos');
        await srcLogoDir.create(recursive: true);
        final logoImg = img.Image(width: 640, height: 640);
        img.fill(logoImg, color: img.ColorRgb8(15, 62, 153));
        final logoFile = File('${srcLogoDir.path}${Platform.pathSeparator}logo.png');
        await logoFile.writeAsBytes(img.encodePng(logoImg));

        await srcPrefs.setBool('billx_is_authenticated', true);
        await srcPrefs.setString('billx_last_auth_phone_v1', '+919876543210');
        await srcPrefs.setString('billx_pref_thermal_printer_mac', 'AA:BB:CC:DD:EE:FF');

        await accountDs.updateUserProfile(
          const UserProfileModel(
            id: 'usr_src',
            name: 'Asha Nair',
            storeName: 'Malabar Traders & Co',
            initials: 'AN',
            phoneNumber: '00919876543210',
            email: 'asha@malabar.in',
            gstin: '32AABCM1234F1Z9',
            address: 'MG Road, Kochi',
            upiId: 'malabar@okaxis',
            additionalPhoneNumbers: ['04842345678'],
          ),
        );
        await prefDs.savePreferences(
          OnboardingPreferences(
            billingType: BillingType.both,
            businessType: BusinessType.both,
            isOnboardingCompleted: true,
            country: 'India',
            state: 'Kerala',
            city: 'Kochi',
            taxId: '32AABCM1234F1Z9',
            language: 'മലയാളം',
            logoPath: logoFile.path,
            barcodeSettings: const BarcodeSettings(
              enabled: true,
              code128Prefix: 'MB',
              defaultType: BarcodeType.code128,
            ),
          ),
        );
        await prefDs.setOnboardingStep(OnboardingStep.completed);
        await prefDs.saveBankDetails({
          'holder': 'Malabar Traders',
          'bankName': 'Federal Bank',
          'accountNumber': '000123456789',
          'ifsc': 'FDRL0001234',
        });
        await prefDs.saveUpiDetails({
          'upiId': 'malabar@okaxis',
          'showOnInvoices': true,
        });
        await prefDs.saveAcceptedPayments({'upi': true, 'cash': true});

        const prodUuid = '11111111-1111-4111-8111-111111111111';
        const deletedProdUuid = '22222222-2222-4222-8222-222222222222';
        const partyUuid = '33333333-3333-4333-8333-333333333333';

        await srcDb.insertProduct(
          const ProductsCompanion(
            id: drift.Value('src-prod-1'),
            uuid: drift.Value(prodUuid),
            name: drift.Value('Basmati Rice'),
            priceMinor: drift.Value(24050),
            unit: drift.Value('kg'),
            stockQuantity: drift.Value(25),
            category: drift.Value('Grains'),
            hsnSac: drift.Value('0910'),
            barcode: drift.Value('012345678905'),
            barcodeType: drift.Value('upca'),
          ),
        );
        await srcDb.insertProduct(
          ProductsCompanion(
            id: const drift.Value('src-prod-deleted'),
            uuid: const drift.Value(deletedProdUuid),
            name: const drift.Value('Retired Tea'),
            priceMinor: const drift.Value(12000),
            barcode: const drift.Value('MB000004'),
            barcodeType: const drift.Value('code128'),
            deletedAt: drift.Value(DateTime.utc(2026, 9, 10, 12, 0, 0)),
          ),
        );
        await srcDb.insertParty(
          const PartiesCompanion(
            id: drift.Value('src-party-1'),
            uuid: drift.Value(partyUuid),
            name: drift.Value('=SUM(1,1)'),
            phoneNumber: drift.Value('04842345678'),
            balanceMinor: drift.Value(-15025),
            stateCode: drift.Value('07'),
            pinCode: drift.Value('012345'),
          ),
        );

        final inv = await srcDb.createBillTransaction(
          CreateBillRequest(
            invoiceId: 'src-inv-1',
            partyId: 'src-party-1',
            clientName: '=SUM(1,1)',
            invoiceDate: DateTime(2026, 9, 17),
            dueDate: DateTime(2026, 10, 17),
            subtotalMinor: 24050,
            taxTotalMinor: 4329,
            totalMinor: 28379,
            amountPaidMinor: 10000,
            currency: 'INR',
            paymentMethod: 'UPI',
            items: const [
              BillLineInput(
                productId: 'src-prod-1',
                description: 'Basmati Rice',
                quantity: 1,
                unitPriceMinor: 24050,
                gstRate: 18.0,
                taxAmountMinor: 4329,
                lineTotalMinor: 28379,
              ),
            ],
          ),
        );
        // Also allocate sequence #2 and soft-delete so series counter = 2.
        final inv2 = await srcDb.createBillTransaction(
          CreateBillRequest(
            invoiceId: 'src-inv-2',
            partyId: 'src-party-1',
            clientName: 'Voided Inv',
            invoiceDate: DateTime(2026, 9, 18),
            subtotalMinor: 1000,
            totalMinor: 1000,
            amountPaidMinor: 1000,
            paymentMethod: 'CASH',
            items: const [],
          ),
        );
        await srcDb.deleteInvoiceById(inv2.id);

        final quote = await srcDb.createQuoteTransaction(
          CreateQuoteRequest(
            quoteId: 'src-qt-1',
            partyId: 'src-party-1',
            clientName: '=SUM(1,1)',
            quoteDate: DateTime(2026, 9, 18),
            validUntil: DateTime(2026, 9, 30),
            subtotalMinor: 24050,
            taxTotalMinor: 4329,
            totalMinor: 28379,
            items: const [
              QuoteLineInput(
                productId: 'src-prod-1',
                description: 'Basmati Rice',
                quantity: 1,
                unitPriceMinor: 24050,
                gstRate: 18.0,
                lineTotalMinor: 28379,
              ),
            ],
          ),
        );

        final exporter = ExcelBackupExporter(
          getDatabase: () async => srcDb,
          getSharedPreferences: () async => srcPrefs,
          getAppVersion: () => '1.0.0+7',
          clock: () => DateTime(2026, 12, 5, 17, 0, 0),
          useIsolate: false,
        );
        final exported = await exporter.exportBytes();

        return (
          bytes: exported.bytes,
          prodUuid: prodUuid,
          softDeletedProdUuid: deletedProdUuid,
          partyUuid: partyUuid,
          invoiceUuid: inv.uuid,
          quoteUuid: quote.uuid,
          logoPath: logoFile.path,
        );
      } finally {
        await srcDb.close();
      }
    }

    Uint8List mutateWorkbookBytes(
      Uint8List originalBytes,
      void Function(Map<String, List<List<OoxmlCell?>>> sheetsByName) mutator,
    ) {
      final parsed = OoxmlWorkbookReader.read(originalBytes);
      final editable = <String, List<List<OoxmlCell?>>>{};

      OoxmlCell? toCell(Object? raw, {bool text = false, bool money = false, bool date = false}) {
        if (raw == null) return null;
        if (money && raw is num) return OoxmlCell.money(raw.toDouble());
        if (date && raw is num) return OoxmlCell.excelDate(raw.toDouble());
        if (!text && raw is bool) return OoxmlCell.boolean(raw);
        if (!text && raw is int) return OoxmlCell.integer(raw);
        if (!text && raw is double) return OoxmlCell.decimal(raw);
        return OoxmlCell.text(raw.toString());
      }

      for (final sheetName in parsed.sheetOrder) {
        final rows = parsed[sheetName]!.rows;
        final converted = <List<OoxmlCell?>>[];
        for (var r = 1; r < rows.length; r++) {
          converted.add(
            rows[r].map((v) => toCell(v)).toList(),
          );
        }
        editable[sheetName] = converted;
      }

      mutator(editable);

      final outSheets = <OoxmlSheetData>[
        for (final sheetName in parsed.sheetOrder)
          OoxmlSheetData(
            name: sheetName,
            headers: parsed[sheetName]!
                .rows
                .first
                .map((c) => c?.toString() ?? '')
                .toList(),
            rows: editable[sheetName]!,
          ),
      ];
      return OoxmlWorkbookWriter.write(outSheets);
    }

    test('restores full snapshot via Isolate.run into empty DB with new local IDs, counters, logo, and no secrets', () async {
      final sample = await buildFullSampleBackup();

      SharedPreferences.setMockInitialValues({
        'billx_is_authenticated': false,
        'billx_pref_thermal_printer_mac': '99:88:77:66:55:44',
      });
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());
      addTearDown(dstDb.close);

      final pinStorage = PinStorageService(store: InMemorySecureKeyValueStore());
      await pinStorage.setPin(newPin: '9999');

      final dstBackupsDir = Directory('${tempDir.path}${Platform.pathSeparator}dst_backups');
      final dstLogosDir = Directory('${tempDir.path}${Platform.pathSeparator}dst_logos');

      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        getBackupsDirectory: () async => dstBackupsDir,
        getLogosDirectory: () async => dstLogosDir,
        useIsolate: true,
      );

      expect(await importer.hasExistingLocalData(), isFalse);

      final result = await importer.restoreBytes(sample.bytes);
      expect(result.preRestoreSnapshotFile, isNull);
      expect(result.restoredLogo, isTrue);
      expect(result.onboardingCompleted, isTrue);
      expect(result.inspected.warnings, isEmpty);

      // Verify restored rows & fresh local IDs + stable UUIDs
      final allProducts = await dstDb.select(dstDb.products).get();
      expect(allProducts, hasLength(2));
      final rice = allProducts.firstWhere((p) => p.uuid == sample.prodUuid);
      expect(rice.id, isNot('src-prod-1'));
      expect(UuidGenerator.isValidUuidV4(rice.id), isTrue);
      expect(rice.barcode, '012345678905');

      final retired = allProducts.firstWhere((p) => p.uuid == sample.softDeletedProdUuid);
      expect(retired.deletedAt, isNotNull);

      final parties = await dstDb.select(dstDb.parties).get();
      expect(parties, hasLength(1));
      expect(parties.single.id, isNot('src-party-1'));
      expect(parties.single.uuid, sample.partyUuid);
      expect(parties.single.name, '=SUM(1,1)');
      expect(parties.single.phoneNumber, '04842345678');
      expect(parties.single.pinCode, '012345');
      expect(parties.single.balanceMinor, 3354);

      final invoices = await dstDb.select(dstDb.invoices).get();
      expect(invoices, hasLength(2));
      final restoredInv = invoices.firstWhere((i) => i.uuid == sample.invoiceUuid);
      expect(restoredInv.partyId, parties.single.id);
      expect(restoredInv.amountPaidMinor, 10000);
      expect(restoredInv.status, 'PARTIALLY_PAID');

      final invItems = await dstDb.select(dstDb.invoiceItems).get();
      expect(invItems.single.invoiceId, restoredInv.id);
      expect(invItems.single.productId, rice.id);

      final quotes = await dstDb.select(dstDb.quotes).get();
      expect(quotes, hasLength(1));
      expect(quotes.single.partyId, parties.single.id);
      final quoteItems = await dstDb.select(dstDb.quoteItems).get();
      expect(quoteItems.single.quoteId, quotes.single.id);
      expect(quoteItems.single.productId, rice.id);

      // Verify counters never reuse restored numbers!
      final nextInv = await dstDb.createBillTransaction(
        CreateBillRequest(
          partyId: parties.single.id,
          clientName: 'Post Restore Sale',
          invoiceDate: DateTime(2026, 9, 20),
          subtotalMinor: 5000,
          totalMinor: 5000,
          amountPaidMinor: 5000,
          paymentMethod: 'CASH',
          items: const [],
        ),
      );
      expect(nextInv.invoiceNumber, 'INV-26-27-0003');

      final nextQuote = await dstDb.createQuoteTransaction(
        CreateQuoteRequest(
          clientName: 'Post Restore Quote',
          quoteDate: DateTime(2026, 9, 20),
          subtotalMinor: 5000,
          totalMinor: 5000,
          items: const [],
        ),
      );
      expect(nextQuote.quoteNumber, 'QT-26-27-0002');

      final prodDs = ProductsLocalDataSource(database: dstDb);
      final nextBarcode = await prodDs.generateBarcode(
        settings: const BarcodeSettings(
          enabled: true,
          code128Prefix: 'MB',
          defaultType: BarcodeType.code128,
        ),
      );
      expect(nextBarcode.value, 'MB000005');

      // Verify Business prefs + logo + completed onboarding restored
      final prefDs = PreferencesLocalDataSourceImpl(dstPrefs);
      final prefsAfter = await prefDs.getPreferences();
      expect(prefsAfter.isOnboardingCompleted, isTrue);
      expect(prefsAfter.language, 'മലയാളം');
      expect(prefsAfter.barcodeSettings.code128Prefix, 'MB');
      expect(prefsAfter.logoPath, isNotNull);
      expect(await File(prefsAfter.logoPath!).exists(), isTrue);
      expect(await prefDs.getOnboardingStep(), OnboardingStep.completed);

      final bankAfter = await prefDs.getBankDetails();
      expect(bankAfter['accountNumber'], '000123456789');

      // Verify device secrets / auth / printer pairing were NOT overwritten
      expect((await pinStorage.verifyPin('9999')).status, PinVerifyStatus.success);
      expect(dstPrefs.getBool('billx_is_authenticated'), isFalse);
      expect(dstPrefs.getString('billx_last_auth_phone_v1'), isNull);
      expect(
        dstPrefs.getString('billx_pref_thermal_printer_mac'),
        '99:88:77:66:55:44',
      );
    });

    test('replace mode on existing local data saves automatic pre-restore snapshot first and wipes old rows', () async {
      final sample = await buildFullSampleBackup();

      SharedPreferences.setMockInitialValues({});
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());
      addTearDown(dstDb.close);

      await dstDb.insertProduct(
        const ProductsCompanion(
          id: drift.Value('old-prod'),
          name: drift.Value('Old Local Item'),
          priceMinor: drift.Value(5000),
        ),
      );
      await PreferencesLocalDataSourceImpl(dstPrefs).savePreferences(
        const OnboardingPreferences(isOnboardingCompleted: true),
      );

      final dstBackupsDir = Directory('${tempDir.path}${Platform.pathSeparator}pre_backups');
      final dstLogosDir = Directory('${tempDir.path}${Platform.pathSeparator}pre_logos');

      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        getBackupsDirectory: () async => dstBackupsDir,
        getLogosDirectory: () async => dstLogosDir,
        clock: () => DateTime(2026, 12, 6, 10, 11, 12),
        useIsolate: false,
      );

      expect(await importer.hasExistingLocalData(), isTrue);
      final result = await importer.restoreBytes(sample.bytes);

      expect(result.preRestoreSnapshotFile, isNotNull);
      expect(await result.preRestoreSnapshotFile!.exists(), isTrue);

      // Old item replaced completely by restored backup items
      final products = await dstDb.select(dstDb.products).get();
      expect(products.any((p) => p.name == 'Old Local Item'), isFalse);
      expect(products.any((p) => p.name == 'Basmati Rice'), isTrue);

      // Pre-restore snapshot archive actually preserved Old Local Item
      final snapInspect = OoxmlWorkbookReader.read(
        await result.preRestoreSnapshotFile!.readAsBytes(),
      );
      expect(
        snapInspect['Products']!.rows.any((r) => r.contains('Old Local Item')),
        isTrue,
      );
    });

    test('refuses invalid ZIP, unsupported format, newer schemaVersion, broken FKs & caps errors at 5 without touching local data', () async {
      final sample = await buildFullSampleBackup();
      SharedPreferences.setMockInitialValues({});
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());
      addTearDown(dstDb.close);

      await dstDb.insertProduct(
        const ProductsCompanion(
          id: drift.Value('keep-1'),
          name: drift.Value('Keep Safe Item'),
          priceMinor: drift.Value(9900),
        ),
      );

      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        useIsolate: false,
      );

      // 1. Non-PK payload
      await expectLater(
        () => importer.restoreBytes(Uint8List.fromList(utf8.encode('not-an-xlsx'))),
        throwsA(isA<ExcelBackupValidationException>()),
      );

      // 2. Newer schemaVersion refused cleanly
      final newerSchemaBytes = mutateWorkbookBytes(sample.bytes, (sheets) {
        final info = sheets['Info']!;
        for (final row in info) {
          if (row.isNotEmpty && row[0]?.value == 'schemaVersion') {
            row[1] = OoxmlCell.integer(AppDatabase.currentSchemaVersion + 3);
          }
        }
      });
      await expectLater(
        () => importer.inspectBytes(newerSchemaBytes),
        throwsA(
          isA<ExcelBackupValidationException>().having(
            (e) => e.message,
            'message',
            contains('newer version'),
          ),
        ),
      );

      // 3. Multi-error workbook (>5 problems): broken FK + missing/invalid cells
      final brokenManyBytes = mutateWorkbookBytes(sample.bytes, (sheets) {
        final prods = sheets['Products']!;
        final template = List<OoxmlCell?>.from(prods.first);
        for (var k = 0; k < 7; k++) {
          final badRow = List<OoxmlCell?>.from(template);
          badRow[0] = OoxmlCell.text('bad-uuid-$k');
          badRow[1] = OoxmlCell.text('Item $k');
          badRow[2] = const OoxmlCell.text('not-a-number'); // invalid money
          prods.add(badRow);
        }
        final invRow = sheets['Invoices']!.firstWhere(
          (r) => r[0]?.value == sample.invoiceUuid,
        );
        invRow[4] = const OoxmlCell.text('missing-party-uuid');
      });
      try {
        await importer.restoreBytes(brokenManyBytes);
        fail('Expected ExcelBackupValidationException');
      } on ExcelBackupValidationException catch (e) {
        expect(e.problems, hasLength(5));
        expect(e.totalProblemCount, greaterThanOrEqualTo(8));
        expect(e.message, contains('more'));
      }

      // Existing data must remain completely untouched
      final remaining = await dstDb.select(dstDb.products).get();
      expect(remaining.map((e) => e.name), ['Keep Safe Item']);
    });

    test('tolerates Excel edits with row-count warning, recomputes invoice status/paid & advances Barcode/DocumentSeries', () async {
      final sample = await buildFullSampleBackup();
      SharedPreferences.setMockInitialValues({});
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());
      addTearDown(dstDb.close);

      // Simulate user editing Excel:
      // - Payments row bumped to full 283.79
      // - Invoices.amountPaid left stale at 100.00 & status marked 'OVERDUE'
      // - InvoiceDate converted to ISO text '2026-09-17' and isService to 'TRUE'
      // - DocumentSeries sheet cleared (stale/missing)
      // - Extra product added without updating Info.rows.Products
      final invItemIsServiceCol = ExcelBackupSchema.schemaForSheet('InvoiceItems')!
          .columns
          .indexWhere((c) => c.name == 'isService');
      final prodCols = ExcelBackupSchema.schemaForSheet('Products')!.columns;
      final prodBarcodeCol = prodCols.indexWhere((c) => c.name == 'barcode');
      final prodBarcodeTypeCol =
          prodCols.indexWhere((c) => c.name == 'barcodeType');

      final editedBytes = mutateWorkbookBytes(sample.bytes, (sheets) {
        final payRow = sheets['Payments']!.firstWhere(
          (r) => r[1]?.value == sample.invoiceUuid,
        );
        payRow[3] = const OoxmlCell.text('₹283.79');
        final invRow = sheets['Invoices']!.firstWhere(
          (r) => r[0]?.value == sample.invoiceUuid,
        );
        invRow[6] = const OoxmlCell.text('2026-09-17');
        invRow[15] = const OoxmlCell.text('OVERDUE');
        sheets['InvoiceItems']!.first[invItemIsServiceCol] =
            const OoxmlCell.text('TRUE');
        sheets['DocumentSeries']!.clear();

        final extraProd = List<OoxmlCell?>.from(
          sheets['Products']!.firstWhere((r) => r[0]?.value == sample.prodUuid),
        );
        extraProd[0] = const OoxmlCell.text('99999999-9999-4999-8999-999999999999');
        extraProd[1] = const OoxmlCell.text('Manual Excel Addition');
        extraProd[prodBarcodeCol] = const OoxmlCell.text('MB000012');
        extraProd[prodBarcodeTypeCol] = const OoxmlCell.text('code128');
        sheets['Products']!.add(extraProd);
      });

      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        getBackupsDirectory: () async =>
            Directory('${tempDir.path}${Platform.pathSeparator}ed_b'),
        getLogosDirectory: () async =>
            Directory('${tempDir.path}${Platform.pathSeparator}ed_l'),
        useIsolate: false,
      );

      final inspected = await importer.inspectBytes(editedBytes);
      expect(
        inspected.warnings.any((w) => w.contains('Products')),
        isTrue,
      );

      await importer.restorePrepared(inspected);

      final invs = await dstDb.select(dstDb.invoices).get();
      final inv = invs.firstWhere((i) => i.uuid == sample.invoiceUuid);
      expect(inv.amountPaidMinor, 28379);
      expect(inv.status, 'PAID');

      final prodDs = ProductsLocalDataSource(database: dstDb);
      final nextBarcode = await prodDs.generateBarcode(
        settings: const BarcodeSettings(
          enabled: true,
          code128Prefix: 'MB',
          defaultType: BarcodeType.code128,
        ),
      );
      expect(nextBarcode.value, 'MB000013');
    });

    test('bad Info.format or missing headers surface clean validation errors', () async {
      final sample = await buildFullSampleBackup();
      SharedPreferences.setMockInitialValues({});
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());
      addTearDown(dstDb.close);

      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        useIsolate: false,
      );

      final badFormat = mutateWorkbookBytes(sample.bytes, (sheets) {
        sheets['Info']!.first[1] = const OoxmlCell.text('not-billx');
      });
      await expectLater(
        () => importer.inspectBytes(badFormat),
        throwsA(isA<ExcelBackupValidationException>()),
      );

      // Missing worksheet case
      final archive = ZipArchive.decode(sample.bytes);
      final strippedZip = Uint8List.fromList(
        ZipArchive.encode([
          for (final e in archive.entries)
            if (!e.key.endsWith('sheet12.xml'))
              ZipArchiveEntry(name: e.key, bytes: e.value),
        ]),
      );
      await expectLater(
        () => importer.inspectBytes(strippedZip),
        throwsA(isA<ExcelBackupValidationException>()),
      );
    });

    test('preserves incomplete onboarding step when backup profile is incomplete and ignores injected secret Business keys', () async {
      final sample = await buildFullSampleBackup();
      SharedPreferences.setMockInitialValues({'billx_is_authenticated': false});
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());
      addTearDown(dstDb.close);

      final incompleteBytes = mutateWorkbookBytes(sample.bytes, (sheets) {
        final biz = sheets['Business']!;
        for (final row in biz) {
          if (row.isEmpty) continue;
          final k = row[0]?.value?.toString();
          if (k == 'profile.storeName') row[1] = const OoxmlCell.text('');
          if (k == 'profile.name') row[1] = const OoxmlCell.text('');
          if (k == 'onboarding.isCompleted') row[1] = const OoxmlCell.boolean(false);
        }
        biz.removeWhere(
          (row) => row.isNotEmpty && row[0]?.value?.toString() == 'onboarding.step',
        );
        biz.add([const OoxmlCell.text('onboarding.step'), const OoxmlCell.text('locationTax')]);
        biz.add([const OoxmlCell.text('billx_is_authenticated'), const OoxmlCell.boolean(true)]);
        biz.add([const OoxmlCell.text('pinHash'), const OoxmlCell.text('tampered-hash')]);
        biz.add([const OoxmlCell.text('printerMac'), const OoxmlCell.text('FF:FF:FF:FF:FF:FF')]);
        biz.add([const OoxmlCell.text('authToken'), const OoxmlCell.text('secret-jwt')]);
      });

      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        getBackupsDirectory: () async =>
            Directory('${tempDir.path}${Platform.pathSeparator}inc_b'),
        getLogosDirectory: () async =>
            Directory('${tempDir.path}${Platform.pathSeparator}inc_l'),
        useIsolate: false,
      );

      final result = await importer.restoreBytes(incompleteBytes);
      expect(result.onboardingCompleted, isFalse);

      final prefDs = PreferencesLocalDataSourceImpl(dstPrefs);
      expect((await prefDs.getPreferences()).isOnboardingCompleted, isFalse);
      expect(await prefDs.getOnboardingStep(), OnboardingStep.locationTax);

      // Injected secret/device keys must never be persisted.
      expect(dstPrefs.getBool('billx_is_authenticated'), isFalse);
      expect(dstPrefs.getString('billx_pref_thermal_printer_mac'), isNull);
      expect(dstPrefs.containsKey('pinHash'), isFalse);
      expect(dstPrefs.containsKey('authToken'), isFalse);
    });
  });
}
