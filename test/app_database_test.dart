import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/utils/invoice_number_formatter.dart';
import 'package:billx/core/utils/uuid_generator.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  group('Drift AppDatabase v2 Tests', () {
    test('Products: insert, query, update, soft delete & active barcode uniqueness', () async {
      expect(await db.getAllProducts(), isEmpty);

      await db.insertProduct(
        ProductsCompanion(
          id: const drift.Value('prod-1'),
          name: const drift.Value('A4 Paper 75GSM'),
          priceMinor: const drift.Value(24050),
          mrpMinor: const drift.Value(29000),
          unit: const drift.Value('ream'),
          stockQuantity: const drift.Value(45),
          category: const drift.Value('Paper'),
          gstRate: const drift.Value(18.0),
          hsnSac: const drift.Value('4802'),
          barcode: const drift.Value('8901234567890'),
          barcodeType: const drift.Value('ean13'),
        ),
      );

      final products = await db.getAllProducts();
      expect(products, hasLength(1));
      expect(products.first.priceMinor, 24050);
      expect(products.first.mrpMinor, 29000);
      expect(products.first.hsnSac, '4802');
      expect(UuidGenerator.isValidUuidV4(products.first.uuid), isTrue);

      // Duplicate active barcode must fail partial unique index
      await expectLater(
        () => db.insertProduct(
          const ProductsCompanion(
            id: drift.Value('prod-dup'),
            name: drift.Value('Duplicate Barcode Item'),
            priceMinor: drift.Value(10000),
            barcode: drift.Value('8901234567890'),
            barcodeType: drift.Value('ean13'),
          ),
        ),
        throwsA(isA<SqliteException>()),
      );

      // Soft-deleting prod-1 frees the active barcode for reuse
      await db.deleteProductById('prod-1');
      expect(await db.getAllProducts(), isEmpty);

      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('prod-2'),
          name: drift.Value('Reused Barcode Item'),
          priceMinor: drift.Value(15000),
          barcode: drift.Value('8901234567890'),
          barcodeType: drift.Value('ean13'),
        ),
      );
      expect((await db.getAllProducts()).single.id, 'prod-2');

      // Archiving also frees the barcode for another active product
      final prod2 = (await db.getProductById('prod-2'))!;
      await db.updateProduct(prod2.copyWith(archivedAt: drift.Value(DateTime.now())));
      expect(await db.getAllProducts(), isEmpty);

      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('prod-3'),
          name: drift.Value('New Active Item'),
          priceMinor: drift.Value(18000),
          barcode: drift.Value('8901234567890'),
        ),
      );
      expect((await db.getAllProducts()).single.id, 'prod-3');
    });

    test('Parties: stores taxId, taxIdType, countryCode, stateCode, balanceMinor', () async {
      await db.insertParty(
        const PartiesCompanion(
          id: drift.Value('party-1'),
          name: drift.Value('Kavya Traders'),
          businessName: drift.Value('Kavya Traders LLP'),
          phoneNumber: drift.Value('+91 98765 43210'),
          balanceMinor: drift.Value(1500000),
          taxId: drift.Value('32XYZPA9876Q1Z2'),
          taxIdType: drift.Value('GSTIN'),
          countryCode: drift.Value('IN'),
          stateCode: drift.Value('KL'),
        ),
      );

      final parties = await db.getAllParties();
      expect(parties, hasLength(1));
      expect(parties.first.taxId, '32XYZPA9876Q1Z2');
      expect(parties.first.taxIdType, 'GSTIN');
      expect(parties.first.countryCode, 'IN');
      expect(parties.first.stateCode, 'KL');
      expect(parties.first.balanceMinor, 1500000);
      expect(UuidGenerator.isValidUuidV4(parties.first.uuid), isTrue);
    });

    test('createBillTransaction updates invoice, items, stock movements, payments & party balance atomically and enforces FK RESTRICT', () async {
      await db.insertParty(
        const PartiesCompanion(
          id: drift.Value('party-1'),
          name: drift.Value('Anil Distributors'),
          phoneNumber: drift.Value('+91 90000 11111'),
          balanceMinor: drift.Value(10000), // Rs. 100 opening balance
        ),
      );
      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('prod-pen'),
          name: drift.Value('Gel Pen Box'),
          priceMinor: drift.Value(5000),
          stockQuantity: drift.Value(20),
          hsnSac: drift.Value('9608'),
        ),
      );

      final invDate = DateTime(2026, 6, 15, 10, 0);
      final due = invDate.subtract(const Duration(days: 1)); // already past due!

      final created = await db.createBillTransaction(
        CreateBillRequest(
          series: 'INV',
          partyId: 'party-1',
          clientName: 'Anil Distributors',
          invoiceDate: invDate,
          dueDate: due,
          subtotalMinor: 15000,
          discountTotalMinor: 0,
          taxTotalMinor: 2700,
          totalMinor: 17700,
          amountPaidMinor: 7700, // Partial payment!
          paymentMethod: 'UPI',
          businessNameSnapshot: 'My Shop',
          items: const [
            BillLineInput(
              productId: 'prod-pen',
              description: 'Gel Pen Box',
              quantity: 3,
              unitPriceMinor: 5000,
              gstRate: 18.0,
              taxAmountMinor: 2700,
              lineTotalMinor: 15000,
            ),
          ],
        ),
      );

      expect(created.invoiceNumber, 'INV-26-27-0001');
      expect(created.status, 'PARTIALLY_PAID'); // OVERDUE is NOT stored
      expect(
        AppDatabase.deriveEffectiveStatus(created, now: DateTime(2026, 6, 16)),
        'OVERDUE',
      );
      expect(
        AppDatabase.deriveEffectiveStatus(created, now: DateTime(2026, 6, 14)),
        'PARTIALLY_PAID',
      );
      expect(await db.getOverduePartyIds(asOf: DateTime(2026, 6, 16)), {'party-1'});

      // Line item, stock deduction, stock movement, payment, party balance all persisted
      final items = await db.getInvoiceItemsForInvoice(created.id);
      expect(items, hasLength(1));
      expect(items.single.hsnSacSnapshot, '9608');

      final prod = (await db.getProductById('prod-pen'))!;
      expect(prod.stockQuantity, 17);

      final movements = await db.getStockMovementsForProduct('prod-pen');
      expect(movements, hasLength(1));
      expect(movements.single.delta, -3);
      expect(movements.single.balanceAfter, 17);
      expect(movements.single.reason, 'SALE');

      final paymentsList = await db.getPaymentsForInvoice(created.id);
      expect(paymentsList, hasLength(1));
      expect(paymentsList.single.amountMinor, 7700);

      final party = (await db.getPartyById('party-1'))!;
      // Opening 10000 + unpaid (17700 - 7700 = 10000) = 20000 minor units
      expect(party.balanceMinor, 20000);

      // Paying remaining 10000 minor settles invoice and lowers party balance back to 10000
      final settled = await db.recordPaymentTransaction(
        invoiceId: created.id,
        amountMinor: 10000,
        method: 'CASH',
      );
      expect(settled.status, 'PAID');
      expect(settled.amountPaidMinor, 17700);
      expect((await db.getPartyById('party-1'))!.balanceMinor, 10000);

      // ON DELETE RESTRICT forbids physical deletion of referenced party
      await expectLater(
        () => db.customStatement("DELETE FROM parties WHERE id = 'party-1'"),
        throwsA(isA<SqliteException>()),
      );
    });

    test('DocumentSeries numbers are atomic per series and India FY (Apr-Mar) and <= 16 chars', () async {
      // Mar 31 2026 belongs to FY 2025-26
      final fy25Inv1 = await db.createBillTransaction(
        CreateBillRequest(
          series: 'INV',
          clientName: 'Year End Client',
          invoiceDate: DateTime(2026, 3, 31, 23, 55),
          subtotalMinor: 10000,
          totalMinor: 10000,
          amountPaidMinor: 10000,
          paymentMethod: 'CASH',
          items: const [],
        ),
      );
      final fy25Inv2 = await db.createBillTransaction(
        CreateBillRequest(
          series: 'INV',
          clientName: 'Year End Client 2',
          invoiceDate: DateTime(2026, 3, 31, 23, 59),
          subtotalMinor: 10000,
          totalMinor: 10000,
          amountPaidMinor: 10000,
          paymentMethod: 'CASH',
          items: const [],
        ),
      );

      // Soft-deleting fy25Inv2 must NEVER reuse #2
      await db.deleteInvoiceById(fy25Inv2.id);

      // Apr 1 2026 rolls over cleanly to FY 2026-27 starting at #1
      final fy26Inv1 = await db.createBillTransaction(
        CreateBillRequest(
          series: 'INV',
          clientName: 'New FY Client',
          invoiceDate: DateTime(2026, 4, 1, 0, 5),
          subtotalMinor: 10000,
          totalMinor: 10000,
          amountPaidMinor: 10000,
          paymentMethod: 'CASH',
          items: const [],
        ),
      );

      // Different series ('POS') maintains independent sequence in same FY
      final posInv1 = await db.createBillTransaction(
        CreateBillRequest(
          series: 'POS',
          clientName: 'Counter Sale',
          invoiceDate: DateTime(2026, 4, 1, 9, 0),
          subtotalMinor: 5000,
          totalMinor: 5000,
          amountPaidMinor: 5000,
          paymentMethod: 'CASH',
          items: const [],
        ),
      );

      expect(fy25Inv1.invoiceNumber, 'INV-25-26-0001');
      expect(fy25Inv2.invoiceNumber, 'INV-25-26-0002');
      expect(fy26Inv1.invoiceNumber, 'INV-26-27-0001');
      expect(posInv1.invoiceNumber, 'POS-26-27-0001');

      for (final numStr in [
        fy25Inv1.invoiceNumber,
        fy25Inv2.invoiceNumber,
        fy26Inv1.invoiceNumber,
        posInv1.invoiceNumber,
      ]) {
        expect(
          numStr.length,
          lessThanOrEqualTo(InvoiceNumberFormatter.gstMaxLength),
        );
      }

      // Unique (series, invoiceNumber) constraint rejects collision
      await expectLater(
        () => db.createBillTransaction(
          CreateBillRequest(
            series: 'INV',
            useAtomicSeriesNumber: false,
            invoiceNumber: 'INV-26-27-0001',
            clientName: 'Collision Test',
            invoiceDate: DateTime(2026, 4, 2),
            subtotalMinor: 1000,
            totalMinor: 1000,
            amountPaidMinor: 1000,
            paymentMethod: 'CASH',
            items: const [],
          ),
        ),
        throwsA(isA<SqliteException>()),
      );
    });

    test('Quotes and QuoteItems persist atomically with minor units', () async {
      final quote = await db.createQuoteTransaction(
        CreateQuoteRequest(
          clientName: 'Studio Client',
          quoteDate: DateTime(2026, 8, 10),
          validUntil: DateTime(2026, 8, 25),
          subtotalMinor: 50000,
          taxTotalMinor: 9000,
          totalMinor: 59000,
          items: const [
            QuoteLineInput(
              description: 'Brand Kit Package',
              unit: 'service',
              quantity: 1,
              unitPriceMinor: 50000,
              gstRate: 18.0,
              lineTotalMinor: 50000,
            ),
          ],
        ),
      );

      expect(quote.quoteNumber, 'QT-26-27-0001');
      expect((await db.getAllQuotes()).single.totalMinor, 59000);
      final qItems = await db.getQuoteItemsForQuote(quote.id);
      expect(qItems, hasLength(1));
      expect(qItems.single.descriptionSnapshot, 'Brand Kit Package');
    });
  });
}
