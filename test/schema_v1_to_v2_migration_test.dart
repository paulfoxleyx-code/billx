import 'dart:io';
import 'dart:typed_data';

import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/utils/uuid_generator.dart';
import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;
import 'generated_migrations/schema_v2.dart' as v2;
import 'generated_migrations/schema_v3.dart' as v3;
import 'generated_migrations/schema_v4.dart' as v4;

void main() {
  late SchemaVerifier verifier;

  setUpAll(() {
    verifier = SchemaVerifier(GeneratedHelper());
  });

  group('Schema v1 -> v2 Migration Tests', () {
    test('SchemaVerifier validates v1 -> v2 structural upgrade', () async {
      final connection = await verifier.startAt(1);
      final db = AppDatabase(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 2);
    });

    test('Migrates real v1 SQLite database file with data to v2 cleanly', () async {
      final tempDir = Directory.systemTemp.createTempSync('billx_v1_mig_test_');
      v1.DatabaseAtV1? v1Db;
      AppDatabase? v2Db;
      addTearDown(() async {
        await v1Db?.close();
        await v2Db?.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final dbFile = File('${tempDir.path}/legacy_billx_v1.sqlite');

      // 1. Create and populate a genuine v1 SQLite database file
      v1Db = v1.DatabaseAtV1(NativeDatabase(dbFile));

      // Seed v1 rows including fractional decimals and overdue status
      await v1Db.customStatement(
        "INSERT INTO products (id, name, price, unit, stock_quantity, category, gst_rate) "
        "VALUES ('p1', 'Basmati Rice', 240.75, 'bag', 15, 'Grocery', 5.0), "
        "('p2', 'Ballpoint Pen', 19.995, 'pcs', 100, 'Stationery', 12.0);",
      );

      await v1Db.customStatement(
        "INSERT INTO parties (id, name, phone_number, initials, balance, status, gstin) "
        "VALUES ('c1', 'Kavya Traders', '+91 98765 43210', 'KT', 1500.50, 'owesYou', '32AABCK1234F1Z5'), "
        "('c2', 'Walk-in Friend', '+91 91111 22222', 'WF', 0.0, 'settled', NULL);",
      );

      // Two invoices across Mar 31 (FY 2025-26) and Nov 10 (overdue)
      final marDateSec = DateTime(2026, 3, 31, 18, 0).millisecondsSinceEpoch ~/ 1000;
      final pastOverdueSec =
          DateTime(2025, 11, 10, 12, 0).millisecondsSinceEpoch ~/ 1000;
      await v1Db.customStatement(
        "INSERT INTO invoices (id, client_name, invoice_number, invoice_date, amount, status) VALUES "
        "('inv_1', 'Kavya Traders', 'INV-001', $marDateSec, 3540.25, 'paid'), "
        "('inv_2', 'Rohan Stores', 'INV-002', $pastOverdueSec, 999.99, 'overdue');",
      );

      await v1Db.close();
      v1Db = null;

      // 2. Reopen the exact same SQLite file using AppDatabase (v2)
      v2Db = AppDatabase(NativeDatabase(dbFile));

      // Verify Products migrated with minor-unit rounding and unique valid UUIDs
      final migratedProducts = await v2Db.getAllProducts();
      expect(migratedProducts, hasLength(2));
      final p1 = migratedProducts.firstWhere((e) => e.id == 'p1');
      final p2 = migratedProducts.firstWhere((e) => e.id == 'p2');
      expect(p1.priceMinor, 24075);
      expect(p2.priceMinor, 2000); // 19.995 * 100 rounds cleanly to 2000
      expect(p1.lowStockThreshold, 5);
      expect(p1.isService, isFalse);
      expect(UuidGenerator.isValidUuidV4(p1.uuid), isTrue);
      expect(UuidGenerator.isValidUuidV4(p2.uuid), isTrue);
      expect(p1.uuid, isNot(p2.uuid));

      // Verify Parties replaced gstin -> taxId/taxIdType, rounded balanceMinor, dropped initials/status
      final partyCols = await v2Db
          .customSelect("PRAGMA table_info('parties')")
          .get();
      final colNames = partyCols.map((r) => r.read<String>('name')).toSet();
      expect(colNames, isNot(contains('initials')));
      expect(colNames, isNot(contains('status')));
      expect(colNames, isNot(contains('gstin')));
      expect(colNames, containsAll(['tax_id', 'tax_id_type', 'country_code', 'state_code', 'balance_minor', 'uuid']));

      final migratedParties = await v2Db.getAllParties();
      expect(migratedParties, hasLength(2));
      final c1 = migratedParties.firstWhere((e) => e.id == 'c1');
      final c2 = migratedParties.firstWhere((e) => e.id == 'c2');
      expect(c1.balanceMinor, 150050);
      expect(c1.taxId, '32AABCK1234F1Z5');
      expect(c1.taxIdType, 'GSTIN');
      expect(c2.taxId, isNull);
      expect(c2.taxIdType, isNull);
      expect(UuidGenerator.isValidUuidV4(c1.uuid), isTrue);
      expect(UuidGenerator.isValidUuidV4(c2.uuid), isTrue);
      expect(c1.uuid, isNot(c2.uuid));

      // Verify Invoices migrated minor units, normalized OVERDUE -> PENDING + past dueDate
      final migratedInvoices = await v2Db.getAllInvoices();
      expect(migratedInvoices, hasLength(2));
      final i1 = migratedInvoices.firstWhere((e) => e.id == 'inv_1');
      final i2 = migratedInvoices.firstWhere((e) => e.id == 'inv_2');

      expect(i1.totalMinor, 354025);
      expect(i1.amountPaidMinor, 354025);
      expect(i1.status, 'PAID');
      expect(i1.financialYear, '2025-26');
      expect(AppDatabase.deriveEffectiveStatus(i1), 'PAID');

      expect(i2.totalMinor, 99999);
      expect(i2.amountPaidMinor, 0);
      expect(i2.status, 'PENDING');
      expect(i2.dueDate, isNotNull);
      expect(AppDatabase.deriveEffectiveStatus(i2), 'OVERDUE');
      expect(i2.customerNameSnapshot, 'Rohan Stores');

      // Verify all new tables exist and accept writes post-migration
      final seriesSeq = await v2Db.allocateNextSeriesNumber(
        series: 'INV',
        financialYear: '2026-27',
      );
      expect(seriesSeq, 1);

      final quotes = await v2Db.getAllQuotes();
      expect(quotes, isEmpty);
    });
  });

  group('Schema v2 -> v3 & v1 -> v3 Migration Tests', () {
    test('SchemaVerifier validates v2 -> v3 structural upgrade', () async {
      final connection = await verifier.startAt(2);
      final db = AppDatabase(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 3);
    });

    test('SchemaVerifier validates v1 -> v3 end-to-end structural upgrade', () async {
      final connection = await verifier.startAt(1);
      final db = AppDatabase(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 3);
    });

    test('Migrates real v2 SQLite database file with data to v3 cleanly', () async {
      final tempDir = Directory.systemTemp.createTempSync('billx_v2_v3_mig_');
      v2.DatabaseAtV2? v2Db;
      AppDatabase? v3Db;
      addTearDown(() async {
        await v2Db?.close();
        await v3Db?.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final dbFile = File('${tempDir.path}/legacy_billx_v2.sqlite');

      // 1. Create and populate an authentic v2 database file
      v2Db = v2.DatabaseAtV2(NativeDatabase(dbFile));
      final prodUuid = UuidGenerator.newUuidV4();
      await v2Db.customStatement(
        "INSERT INTO products (id, name, price_minor, unit, stock_quantity, category, gst_rate, low_stock_threshold, uuid) "
        "VALUES ('p_v2', 'Sugar 1kg', 5500, 'kg', 12, 'Staples', 5.0, 4, '$prodUuid');",
      );
      final movUuid = UuidGenerator.newUuidV4();
      await v2Db.customStatement(
        "INSERT INTO stock_movements (id, product_id, delta, reason, balance_after, uuid) "
        "VALUES ('m_v2', 'p_v2', 12, 'Opening Stock', 12, '$movUuid');",
      );
      await v2Db.close();
      v2Db = null;

      // 2. Reopen the same file with AppDatabase (schema v3)
      v3Db = AppDatabase(NativeDatabase(dbFile));

      final migratedProducts = await v3Db.getAllProducts();
      expect(migratedProducts, hasLength(1));
      final p = migratedProducts.single;
      expect(p.id, 'p_v2');
      expect(p.name, 'Sugar 1kg');
      expect(p.priceMinor, 5500);
      expect(p.stockQuantity, 12);
      expect(p.costPriceMinor, isNull);
      expect(p.shelfLocation, isNull);
      expect(p.maxStockLevel, isNull);
      expect(AppDatabase.resolveProductStockMilli(p), 12000);
      expect(AppDatabase.resolveThresholdMilli(p), 4000);

      // Verify product_batches table & new v3 columns accept batch restock + cost tracking
      final futureExpiry = DateTime.now().add(const Duration(days: 45));
      final adjusted = await v3Db.adjustStockTransaction(
        productId: 'p_v2',
        delta: 3,
        deltaMilli: 2500,
        reason: 'Purchase restock',
        reasonCode: 'PURCHASE_RESTOCK',
        batchNumber: 'LOT-SUG-01',
        expiryDate: futureExpiry,
        unitCostMinor: 4200,
      );
      expect(AppDatabase.resolveProductStockMilli(adjusted), 14500);

      final batches = await v3Db.getBatchesForProduct('p_v2');
      expect(batches, hasLength(1));
      expect(batches.single.batchNumber, 'LOT-SUG-01');
      expect(batches.single.quantityMilli, 2500);
      expect(batches.single.costPriceMinor, 4200);
    });
  });

  group('Schema v3 -> v4 & v1 -> v4 Migration Tests', () {
    test('SchemaVerifier validates v3 -> v4 structural upgrade', () async {
      final connection = await verifier.startAt(3);
      final db = AppDatabase(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 4);
    });

    test('SchemaVerifier validates v1 -> v4 end-to-end structural upgrade',
        () async {
      final connection = await verifier.startAt(1);
      final db = AppDatabase(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 4);
    });

    test('Migrates real v3 SQLite database file to v4 and stores uploaded Excel files',
        () async {
      final tempDir = Directory.systemTemp.createTempSync('billx_v3_v4_mig_');
      v3.DatabaseAtV3? v3Db;
      AppDatabase? v4Db;
      addTearDown(() async {
        await v3Db?.close();
        await v4Db?.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final dbFile = File('${tempDir.path}/legacy_billx_v3.sqlite');
      v3Db = v3.DatabaseAtV3(NativeDatabase(dbFile));
      final prodUuid = UuidGenerator.newUuidV4();
      await v3Db.customStatement(
        "INSERT INTO products (id, name, price_minor, unit, stock_quantity, stock_milli, category, gst_rate, low_stock_threshold, low_stock_threshold_milli, uuid) "
        "VALUES ('p_v3', 'Almond Milk', 22000, 'pack', 8, 8000, 'Dairy', 12.0, 2, 2000, '$prodUuid');",
      );
      await v3Db.close();
      v3Db = null;

      v4Db = AppDatabase(NativeDatabase(dbFile));
      final products = await v4Db.getAllProducts();
      expect(products, hasLength(1));
      expect(products.single.id, 'p_v3');

      final sampleBytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 10, 20]);
      await v4Db.upsertUploadedExcelFile(
        UploadedExcelFilesCompanion.insert(
          id: 'excel_batch_1',
          fileName: 'dairy_stock.xlsx',
          fileBytes: sampleBytes,
          importedAtUtc: DateTime.utc(2026, 12, 31, 10),
        ),
      );
      final stored = await v4Db.getUploadedExcelFileById('excel_batch_1');
      expect(stored, isNotNull);
      expect(stored!.fileName, 'dairy_stock.xlsx');
      expect(stored.fileBytes, sampleBytes);
    });
  });

  group('Schema v4 -> v5 & v1 -> v5 Migration Tests', () {
    test('SchemaVerifier validates v4 -> v5 structural upgrade', () async {
      final connection = await verifier.startAt(4);
      final db = AppDatabase(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 5);
    });

    test('SchemaVerifier validates v1 -> v5 end-to-end structural upgrade',
        () async {
      final connection = await verifier.startAt(1);
      final db = AppDatabase(connection);
      addTearDown(db.close);

      await verifier.migrateAndValidate(db, 5);
    });

    test(
        'Migrates real v4 SQLite database file to v5 and persists business settings & domain records',
        () async {
      final tempDir = Directory.systemTemp.createTempSync('billx_v4_v5_mig_');
      v4.DatabaseAtV4? v4Db;
      AppDatabase? v5Db;
      addTearDown(() async {
        await v4Db?.close();
        await v5Db?.close();
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final dbFile = File('${tempDir.path}/legacy_billx_v4.sqlite');
      v4Db = v4.DatabaseAtV4(NativeDatabase(dbFile));
      final prodUuid = UuidGenerator.newUuidV4();
      await v4Db.customStatement(
        "INSERT INTO products (id, name, price_minor, unit, stock_quantity, stock_milli, category, gst_rate, low_stock_threshold, low_stock_threshold_milli, uuid) "
        "VALUES ('p_v4', 'Paracetamol 500mg', 3200, 'strip', 15, 15000, 'Pharmacy', 12.0, 3, 3000, '$prodUuid');",
      );
      await v4Db.close();
      v4Db = null;

      v5Db = AppDatabase(NativeDatabase(dbFile));
      final products = await v5Db.getAllProducts();
      expect(products, hasLength(1));
      expect(products.single.id, 'p_v4');

      await v5Db.upsertBusinessSetting(
        'vertical_settings_pharmacy',
        '{"enableItemVerticalSpecs":true,"blockExpiredBatchSales":true}',
      );
      final settingJson =
          await v5Db.getBusinessSettingJson('vertical_settings_pharmacy');
      expect(settingJson, contains('"blockExpiredBatchSales":true'));

      await v5Db.upsertDomainRecord(
        id: 'pspec_p_v4',
        verticalKey: 'pharmacy',
        recordType: 'product_specs',
        referenceId: 'p_v4',
        payloadJson: '{"productId":"p_v4","verticalKey":"pharmacy"}',
      );
      final records = await v5Db.getDomainRecords(
        verticalKey: 'pharmacy',
        recordType: 'product_specs',
      );
      expect(records, hasLength(1));
      expect(records.single.referenceId, 'p_v4');
    });
  });
}
