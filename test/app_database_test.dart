import 'package:flutter_test/flutter_test.dart';
import 'package:drift/native.dart';
import 'package:drift/drift.dart' as drift;
import 'package:billx/core/database/app_database.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    // Open in-memory database for fast, isolated testing
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('Drift AppDatabase Tests', () {
    test('Products: insert, query, update, delete', () async {
      // 1. Initial should be empty
      final initialProducts = await db.getAllProducts();
      expect(initialProducts, isEmpty);

      // 2. Insert product
      await db.insertProduct(
        ProductsCompanion(
          id: const drift.Value('prod-1'),
          name: const drift.Value('A4 Paper 75GSM'),
          price: const drift.Value(240.0),
          unit: const drift.Value('ream'),
          stockQuantity: const drift.Value(45),
          category: const drift.Value('Paper'),
          gstRate: const drift.Value(18.0),
        ),
      );

      final productsAfterInsert = await db.getAllProducts();
      expect(productsAfterInsert.length, 1);
      expect(productsAfterInsert.first.name, 'A4 Paper 75GSM');
      expect(productsAfterInsert.first.price, 240.0);

      // 3. Update product
      final updated = productsAfterInsert.first.copyWith(
        price: 255.0,
        stockQuantity: 40,
      );
      await db.updateProduct(updated);

      final fetched = await db.getProductById('prod-1');
      expect(fetched?.price, 255.0);
      expect(fetched?.stockQuantity, 40);

      // 4. Delete product
      await db.deleteProductById('prod-1');
      final productsAfterDelete = await db.getAllProducts();
      expect(productsAfterDelete, isEmpty);
    });

    test('Parties: insert and query', () async {
      await db.insertParty(
        PartiesCompanion(
          id: const drift.Value('party-1'),
          name: const drift.Value('Kavya Traders'),
          phoneNumber: const drift.Value('+91 98765 43210'),
          initials: const drift.Value('KT'),
          balance: const drift.Value(15000.0),
          status: const drift.Value('owesYou'),
          gstin: const drift.Value('32XYZPA9876Q1Z2'),
        ),
      );

      final parties = await db.getAllParties();
      expect(parties.length, 1);
      expect(parties.first.name, 'Kavya Traders');
      expect(parties.first.balance, 15000.0);
    });

    test('Invoices: insert and reactive stream', () async {
      final now = DateTime.now();

      final stream = db.watchAllInvoices();
      final initial = await stream.first;
      expect(initial, isEmpty);

      await db.insertInvoice(
        InvoicesCompanion(
          id: const drift.Value('inv-1'),
          clientName: const drift.Value('Kavya Traders'),
          invoiceNumber: const drift.Value('INV-2026-001'),
          invoiceDate: drift.Value(now),
          amount: const drift.Value(3450.0),
          status: const drift.Value('paid'),
        ),
      );

      final updated = await stream.first;
      expect(updated.length, 1);
      expect(updated.first.invoiceNumber, 'INV-2026-001');
    });
  });
}
