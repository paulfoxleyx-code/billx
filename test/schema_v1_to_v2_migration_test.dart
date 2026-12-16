import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift_dev/api/migrations_native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/utils/uuid_generator.dart';
import 'generated_migrations/schema.dart';
import 'generated_migrations/schema_v1.dart' as v1;
import 'generated_migrations/schema_v2.dart' as v2;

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
}
