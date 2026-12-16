import 'dart:io';

import 'package:billx/core/backup/excel/excel_backup_codecs.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/backup/excel/excel_backup_schema.dart';
import 'package:billx/core/backup/excel/ooxml_workbook.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/security/pin_storage_service.dart';
import 'package:billx/core/utils/uuid_generator.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/models/user_profile_model.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('ExcelBackupExporter', () {
    late AppDatabase db;
    late Directory tempDir;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      tempDir = await Directory.systemTemp.createTemp('billx_excel_exp_');
    });

    tearDown(() async {
      await db.close();
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('exports Info, Business (no secrets), chunked _Assets logo, all tables with soft-deletes & UUID relations', () async {
      final prefs = await SharedPreferences.getInstance();
      final prefDs = PreferencesLocalDataSourceImpl(prefs);
      final accountDs = AccountLocalDataSource(
        sharedPreferences: prefs,
        preferencesDataSource: prefDs,
      );

      // Save secret/device data that MUST be excluded from backup
      final pinStore = InMemorySecureKeyValueStore();
      final pinStorage = PinStorageService(store: pinStore);
      await pinStorage.setPin(newPin: '4829');
      await prefs.setBool('billx_is_authenticated', true);
      await prefs.setString('billx_last_auth_phone_v1', '+919876543210');
      await prefs.setString('billx_pref_thermal_printer_mac', 'AA:BB:CC:DD:EE:FF');
      await prefs.setString('billx_pref_thermal_printer_name', 'EPSON-BT');
      await prefs.setBool('billx_pref_thermal_auto_reconnect', true);

      // Save oversized store logo (900x900)
      final logoImg = img.Image(width: 900, height: 900);
      img.fill(logoImg, color: img.ColorRgb8(15, 62, 153));
      final logoFile = File('${tempDir.path}${Platform.pathSeparator}logo.png');
      await logoFile.writeAsBytes(img.encodePng(logoImg));

      await accountDs.updateUserProfile(
        const UserProfileModel(
          id: 'usr_1',
          name: 'Asha Nair',
          storeName: 'Malabar Traders & Co',
          initials: 'AN',
          phoneNumber: '00919876543210',
          email: 'asha@malabar.in',
          gstin: '32AABCM1234F1Z9',
          address: 'MG Road, Kochi',
          upiId: 'malabar@okaxis',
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
          ),
        ),
      );
      await prefDs.saveBankDetails({
        'holder': 'Malabar Traders',
        'bankName': 'Federal Bank',
        'accountNumber': '000123456789',
        'ifsc': 'FDRL0001234',
      });
      await prefDs.saveUpiDetails({
        'upiId': 'malabar@okaxis',
        'displayName': 'Malabar',
        'showOnInvoices': true,
      });

      // Seed DB with active + soft-deleted rows, leading zeros, and formula-like text
      const prodUuid = '11111111-1111-4111-8111-111111111111';
      const deletedProdUuid = '22222222-2222-4222-8222-222222222222';
      const partyUuid = '33333333-3333-4333-8333-333333333333';
      const negPartyUuid = '44444444-4444-4444-8444-444444444444';

      await db.insertProduct(
        ProductsCompanion(
          id: const drift.Value('prod-local-1'),
          uuid: const drift.Value(prodUuid),
          name: const drift.Value('Basmati Rice'),
          priceMinor: const drift.Value(24050),
          unit: const drift.Value('kg'),
          stockQuantity: const drift.Value(20),
          category: const drift.Value('Grains'),
          hsnSac: const drift.Value('0910'),
          barcode: const drift.Value('012345678905'),
          barcodeType: const drift.Value('upca'),
        ),
      );
      await db.insertProduct(
        ProductsCompanion(
          id: const drift.Value('prod-local-deleted'),
          uuid: const drift.Value(deletedProdUuid),
          name: const drift.Value('Retired Item'),
          priceMinor: const drift.Value(1000),
          deletedAt: drift.Value(DateTime.utc(2026, 9, 10, 12, 0, 0)),
        ),
      );
      await db.insertParty(
        PartiesCompanion(
          id: const drift.Value('party-local-1'),
          uuid: const drift.Value(partyUuid),
          name: const drift.Value('=SUM(1,1)'),
          phoneNumber: const drift.Value('04842345678'),
          balanceMinor: const drift.Value(-15025),
          stateCode: const drift.Value('07'),
          pinCode: const drift.Value('012345'),
        ),
      );
      await db.insertParty(
        PartiesCompanion(
          id: const drift.Value('party-local-neg'),
          uuid: const drift.Value(negPartyUuid),
          name: const drift.Value('Advance Credit Party'),
          phoneNumber: const drift.Value('09123456789'),
          balanceMinor: const drift.Value(-15025),
        ),
      );

      final createdInvoice = await db.createBillTransaction(
        CreateBillRequest(
          invoiceId: 'inv-local-1',
          partyId: 'party-local-1',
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
              productId: 'prod-local-1',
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

      await db.createQuoteTransaction(
        CreateQuoteRequest(
          quoteId: 'qt-local-1',
          partyId: 'party-local-1',
          clientName: '=SUM(1,1)',
          quoteDate: DateTime(2026, 9, 18),
          validUntil: DateTime(2026, 9, 30),
          subtotalMinor: 24050,
          taxTotalMinor: 4329,
          totalMinor: 28379,
          items: const [
            QuoteLineInput(
              productId: 'prod-local-1',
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
        getDatabase: () async => db,
        getSharedPreferences: () async => prefs,
        getAppVersion: () => '1.0.0+4',
        clock: () => DateTime(2026, 12, 5, 17, 0, 0),
        // In-memory NativeDatabase cannot be opened across isolates, so use
        // Isolate.run when backing real data and test isolate execution separately.
        useIsolate: false,
      );

      final result = await exporter.exportBytes();
      expect(
        result.fileName,
        equals('BillX_Backup_Malabar-Traders-Co_2026-12-05.xlsx'),
      );
      expect(result.bytes.sublist(0, 2), equals([0x50, 0x4B])); // PK

      final wb = OoxmlWorkbookReader.read(result.bytes);
      expect(wb.sheetOrder, equals(ExcelBackupSchema.allExpectedSheetNames));

      // Verify Info sheet
      final infoRows = <String, Object?>{
        for (final r in wb['Info']!.rows.skip(1)) r[0].toString(): r[1],
      };
      expect(infoRows['format'], equals('billx-backup'));
      expect(infoRows['formatVersion'], equals(1));
      expect(infoRows['schemaVersion'], equals(AppDatabase.currentSchemaVersion));
      expect(infoRows['businessName'], equals('Malabar Traders & Co'));
      expect(infoRows['rows.Products'], equals(2)); // includes soft-deleted product!
      expect(infoRows['rows.Parties'], equals(2));
      expect(infoRows['rows.Invoices'], equals(1));
      expect(infoRows['rows.InvoiceItems'], equals(1));
      expect(infoRows['rows.Payments'], equals(1));
      expect(infoRows['rows.StockMovements'], equals(1));
      expect(infoRows['rows.Quotes'], equals(1));
      expect(infoRows['rows.QuoteItems'], equals(1));
      expect(infoRows['rows.DocumentSeries'], equals(2));

      // Verify Business sheet excludes secrets & device settings
      final businessMap = <String, Object?>{
        for (final r in wb['Business']!.rows.skip(1)) r[0].toString(): r[1],
      };
      expect(businessMap['profile.phoneNumber'], equals('00919876543210'));
      expect(businessMap['bank.accountNumber'], equals('000123456789'));
      expect(businessMap['business.language'], equals('മലയാളം'));
      for (final forbidden in ExcelBackupSchema.forbiddenSecretOrDeviceKeys) {
        expect(businessMap.containsKey(forbidden), isFalse);
      }
      final joinedBusinessText = businessMap.values.join(' ');
      expect(joinedBusinessText, isNot(contains('AA:BB:CC:DD:EE:FF')));
      expect(joinedBusinessText, isNot(contains('EPSON-BT')));
      expect(joinedBusinessText, isNot(contains('4829')));
      expect(
        joinedBusinessText,
        isNot(contains(pinStore.rawEntries[PinStorageService.keyPinHash]!)),
      );

      // Verify _Assets logo downscale + <=30,000 char chunking
      final assetRows = wb['_Assets']!.rows.skip(1).toList();
      expect(assetRows, isNotEmpty);
      final chunks = assetRows.map((r) => r[4].toString()).toList();
      for (final c in chunks) {
        expect(c.length, lessThanOrEqualTo(30000));
      }
      final restoredLogoBytes = LogoAssetCodec.decodeChunkedBase64(chunks);
      final restoredImg = img.decodeImage(restoredLogoBytes)!;
      expect(restoredImg.width, lessThanOrEqualTo(512));
      expect(restoredImg.height, lessThanOrEqualTo(512));

      // Verify Products leading zeros + soft deleted row
      final prodSheet = wb['Products']!;
      final prodHeaders = prodSheet.rows.first;
      expect(prodSheet.dataRowCount, equals(2));
      final p1Row = prodSheet.rows.skip(1).firstWhere((r) => r[0] == prodUuid);
      expect(p1Row[prodHeaders.indexOf('price')], equals(240.5));
      expect(p1Row[prodHeaders.indexOf('hsnSac')], equals('0910'));
      expect(p1Row[prodHeaders.indexOf('barcode')], equals('012345678905'));

      // Verify Parties formula safety, leading zeros, negative balance & bill balance
      final partyRow =
          wb['Parties']!.rows.skip(1).firstWhere((r) => r[0] == partyUuid);
      expect(partyRow[1], equals('=SUM(1,1)'));
      expect(partyRow[3], equals('04842345678'));
      expect(partyRow[4], equals(33.54)); // -150.25 + 183.79 unpaid bill
      expect(partyRow[9], equals('07'));
      expect(partyRow[11], equals('012345'));

      final negPartyRow =
          wb['Parties']!.rows.skip(1).firstWhere((r) => r[0] == negPartyUuid);
      expect(negPartyRow[4], equals(-150.25));

      // Verify Invoices references Party by UUID (not local id) and uses Excel date
      final invRow = wb['Invoices']!.rows[1];
      expect(invRow[0], equals(createdInvoice.uuid));
      expect(invRow[4], equals(partyUuid));
      expect(invRow[6], equals(46282)); // 2026-09-17 Excel serial
      expect(invRow[11], equals(283.79));
    });

    test('post-build memory verification throws when Info row count disagrees with parsed sheet rows', () async {
      final prefs = await SharedPreferences.getInstance();
      await db.insertProduct(
        ProductsCompanion(
          id: const drift.Value('p1'),
          uuid: drift.Value(UuidGenerator.newUuidV4()),
          name: const drift.Value('Item A'),
          priceMinor: const drift.Value(1000),
        ),
      );

      final exporter = ExcelBackupExporter(
        getDatabase: () async => db,
        getSharedPreferences: () async => prefs,
        useIsolate: false,
        postBuildBytesTransform: (bytes) {
          // Tamper workbook by rewriting Info to claim 999 products
          final wb = OoxmlWorkbookReader.read(bytes);
          final rebuilt = <OoxmlSheetData>[];
          for (final name in wb.sheetOrder) {
            final s = wb[name]!;
            final headers = s.rows.first.map((e) => e.toString()).toList();
            final dataRows = s.rows.skip(1).map((r) {
              if (name == 'Info' && r[0] == 'rows.Products') {
                return [const OoxmlCell.text('rows.Products'), const OoxmlCell.integer(999)];
              }
              return r.map((cell) {
                if (cell == null) return null;
                if (cell is bool) return OoxmlCell.boolean(cell);
                if (cell is int) return OoxmlCell.integer(cell);
                if (cell is double) return OoxmlCell.decimal(cell);
                return OoxmlCell.text(cell.toString());
              }).toList();
            }).toList();
            rebuilt.add(OoxmlSheetData(name: name, headers: headers, rows: dataRows));
          }
          return OoxmlWorkbookWriter.write(rebuilt);
        },
      );

      await expectLater(exporter.exportBytes(), throwsA(isA<StateError>()));
    });

    test('Isolate.run background build & 1,000-row paging works end-to-end; 10,000 invoices with items under 10 s', () async {
      final prefs = await SharedPreferences.getInstance();

      // Seed 10,000 invoices + 20,000 invoice items (and 250 products + 200 parties)
      // in a single batch transaction, spanning multiple 1,000-row pages!
      await db.batch((batch) {
        final productCompanions = List.generate(
          250,
          (i) => ProductsCompanion(
            id: drift.Value('prod-$i'),
            uuid: drift.Value(UuidGenerator.newUuidV4()),
            name: drift.Value('Product $i'),
            priceMinor: drift.Value(1000 + i * 25),
            stockQuantity: const drift.Value(500),
          ),
        );
        batch.insertAll(db.products, productCompanions);

        final partyCompanions = List.generate(
          200,
          (i) => PartiesCompanion(
            id: drift.Value('party-$i'),
            uuid: drift.Value(UuidGenerator.newUuidV4()),
            name: drift.Value('Party $i'),
            phoneNumber: drift.Value('098765${i.toString().padLeft(4, '0')}'),
          ),
        );
        batch.insertAll(db.parties, partyCompanions);

        final invCompanions = <InvoicesCompanion>[];
        final itemCompanions = <InvoiceItemsCompanion>[];
        final baseDate = DateTime(2026, 4, 1);

        for (var i = 0; i < 10000; i++) {
          final invId = 'inv-${i.toString().padLeft(5, '0')}';
          final invNum = 'INV-26-27-${(i + 1).toString().padLeft(5, '0')}';
          final partyId = 'party-${i % 200}';
          invCompanions.add(
            InvoicesCompanion(
              id: drift.Value(invId),
              uuid: drift.Value(UuidGenerator.newUuidV4()),
              series: const drift.Value('INV'),
              financialYear: const drift.Value('2026-27'),
              invoiceNumber: drift.Value(invNum),
              partyId: drift.Value(partyId),
              clientName: drift.Value('Party ${i % 200}'),
              invoiceDate: drift.Value(baseDate.add(Duration(days: i % 180))),
              subtotalMinor: const drift.Value(20000),
              taxTotalMinor: const drift.Value(3600),
              totalMinor: const drift.Value(23600),
              amountPaidMinor: const drift.Value(23600),
              status: const drift.Value('PAID'),
            ),
          );
          for (var j = 0; j < 2; j++) {
            itemCompanions.add(
              InvoiceItemsCompanion(
                id: drift.Value('item-$i-$j'),
                uuid: drift.Value(UuidGenerator.newUuidV4()),
                invoiceId: drift.Value(invId),
                productId: drift.Value('prod-${(i + j) % 250}'),
                descriptionSnapshot: drift.Value('Product ${(i + j) % 250}'),
                quantity: const drift.Value(1),
                unitPriceMinor: const drift.Value(10000),
                gstRate: const drift.Value(18.0),
                taxAmountMinor: const drift.Value(1800),
                lineTotalMinor: const drift.Value(11800),
              ),
            );
          }
        }
        batch.insertAll(db.invoices, invCompanions);
        batch.insertAll(db.invoiceItems, itemCompanions);
      });

      final exporter = ExcelBackupExporter(
        getDatabase: () async => db,
        getSharedPreferences: () async => prefs,
        useIsolate: true,
      );

      final sw = Stopwatch()..start();
      final result = await exporter.exportBytes();
      sw.stop();

      // ignore: avoid_print
      print(
        '10,000 invoices + 20,000 items export + verify took '
        '${sw.elapsedMilliseconds} ms (${(result.bytes.length / 1024).toStringAsFixed(1)} KB)',
      );

      expect(result.sheetRowCounts['Invoices'], equals(10000));
      expect(result.sheetRowCounts['InvoiceItems'], equals(20000));
      expect(result.sheetRowCounts['Products'], equals(250));
      expect(result.sheetRowCounts['Parties'], equals(200));
      expect(sw.elapsedMilliseconds, lessThan(10000));
    });
  });
}
