import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/billing/data/datasources/payment_history_datasource.dart';
import 'package:billx/features/billing/data/repositories/payment_history_repository_impl.dart';
import 'package:billx/features/billing/domain/entities/payment_transaction_record.dart';
import 'package:billx/features/billing/presentation/pages/payment_details_page.dart';
import 'package:billx/features/billing/presentation/pages/payment_history_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/record_payment_page.dart';
import 'package:billx/features/quick_bill/data/datasources/quick_bill_mock_datasource.dart';
import 'package:billx/features/quick_bill/data/models/bill_product_item_model.dart';
import 'package:billx/main.dart';

void main() {
  group('PaymentReferenceGenerator & channel classification', () {
    test('classifies online vs offline methods accurately', () {
      expect(classifyPaymentMethod('UPI'), PaymentChannel.online);
      expect(classifyPaymentMethod('Card'), PaymentChannel.online);
      expect(classifyPaymentMethod('BANK_TRANSFER'), PaymentChannel.online);
      expect(classifyPaymentMethod('NetBanking'), PaymentChannel.online);
      expect(classifyPaymentMethod('Wallet'), PaymentChannel.online);
      expect(classifyPaymentMethod('CASH'), PaymentChannel.offline);
      expect(classifyPaymentMethod('Cheque'), PaymentChannel.offline);
    });

    test('generates distinct Online (PAY-ONL) and Offline (PAY-OFL) IDs', () {
      final ts = DateTime(2026, 9, 17, 10, 30);
      final onl1 = PaymentReferenceGenerator.generate(method: 'UPI', paidAt: ts);
      final onl2 = PaymentReferenceGenerator.generate(method: 'UPI', paidAt: ts);
      final ofl = PaymentReferenceGenerator.generate(method: 'CASH', paidAt: ts);

      expect(onl1, startsWith('PAY-ONL-20260917-'));
      expect(onl2, startsWith('PAY-ONL-20260917-'));
      expect(onl1, isNot(equals(onl2)));
      expect(ofl, startsWith('PAY-OFL-20260917-'));
    });

    test('resolveOrGenerate keeps custom UTR/reference or generates fallback', () {
      expect(
        PaymentReferenceGenerator.resolveOrGenerate(
          explicitReference: '  UTR99887766  ',
          method: 'UPI',
        ),
        'UTR99887766',
      );
      expect(
        PaymentReferenceGenerator.resolveOrGenerate(
          explicitReference: '   ',
          method: 'CASH',
        ),
        startsWith('PAY-OFL-'),
      );
    });
  });

  group('SQLite AppDatabase + PaymentHistoryLocalDataSource tracking', () {
    late AppDatabase db;
    late PaymentHistoryRepositoryImpl repo;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      repo = PaymentHistoryRepositoryImpl(
        dataSource: PaymentHistoryLocalDataSource(database: db),
      );
    });

    tearDown(() async {
      await db.close();
    });

    test(
      'persists Online & Offline Reference IDs with full purchased items and tracks by Reference ID',
      () async {
        await db.insertParty(
          const PartiesCompanion(
            id: drift.Value('party-1'),
            name: drift.Value('Meera Cosmetics Studio'),
            phoneNumber: drift.Value('+91 98765 43210'),
            businessAddress: drift.Value('MG Road, Bengaluru'),
          ),
        );
        await db.insertProduct(
          const ProductsCompanion(
            id: drift.Value('prod-serum'),
            name: drift.Value('Vitamin C Glow Serum'),
            priceMinor: drift.Value(50000),
            stockQuantity: drift.Value(20),
            hsnSac: drift.Value('3304'),
          ),
        );
        await db.insertProduct(
          const ProductsCompanion(
            id: drift.Value('prod-tint'),
            name: drift.Value('Matte Lip Tint'),
            priceMinor: drift.Value(30000),
            stockQuantity: drift.Value(25),
            hsnSac: drift.Value('3304'),
          ),
        );

        final createdInv = await db.createBillTransaction(
          CreateBillRequest(
            series: 'INV',
            partyId: 'party-1',
            clientName: 'Meera Cosmetics Studio',
            invoiceDate: DateTime(2026, 9, 17, 11, 15),
            subtotalMinor: 130000,
            discountTotalMinor: 0,
            taxTotalMinor: 0,
            totalMinor: 130000,
            amountPaidMinor: 80000,
            paymentMethod: 'UPI',
            paymentReference: 'UPI-UTR-445566',
            paymentNotes: 'Advance via PhonePe',
            businessNameSnapshot: 'Glow Beauty Hub',
            items: const [
              BillLineInput(
                productId: 'prod-serum',
                description: 'Vitamin C Glow Serum',
                quantity: 2,
                unitPriceMinor: 50000,
                gstRate: 0,
                taxAmountMinor: 0,
                lineTotalMinor: 100000,
                hsnSac: '3304',
              ),
              BillLineInput(
                productId: 'prod-tint',
                description: 'Matte Lip Tint',
                quantity: 1,
                unitPriceMinor: 30000,
                gstRate: 0,
                taxAmountMinor: 0,
                lineTotalMinor: 30000,
                hsnSac: '3304',
              ),
            ],
          ),
        );

        // Track first online payment directly by its Reference ID
        final onlinePayment = await repo.findByReferenceId('upi-utr-445566');
        expect(onlinePayment, isNotNull);
        expect(onlinePayment!.referenceId, 'UPI-UTR-445566');
        expect(onlinePayment.channel, PaymentChannel.online);
        expect(onlinePayment.methodLabel, 'UPI');
        expect(onlinePayment.amount, closeTo(800.0, 0.01));
        expect(onlinePayment.invoiceTotal, closeTo(1300.0, 0.01));
        expect(onlinePayment.balanceDue, closeTo(500.0, 0.01));
        expect(onlinePayment.invoiceStatus, 'Partially Paid');
        expect(onlinePayment.clientName, 'Meera Cosmetics Studio');
        expect(onlinePayment.customerPhone, '+91 98765 43210');
        expect(onlinePayment.items, hasLength(2));
        expect(
          onlinePayment.items.map((e) => e.productName),
          containsAll(['Vitamin C Glow Serum', 'Matte Lip Tint']),
        );

        // Record remaining 500 via offline CASH with auto-generated Reference ID
        final offlineRecord = await repo.recordInvoicePayment(
          invoiceNumberOrId: createdInv.invoiceNumber,
          amount: 500.0,
          method: 'CASH',
          notes: 'Settled at counter',
        );
        expect(offlineRecord.referenceId, startsWith('PAY-OFL-'));
        expect(offlineRecord.channel, PaymentChannel.offline);
        expect(offlineRecord.methodLabel, 'Cash');
        expect(offlineRecord.invoiceStatus, 'Paid');
        expect(offlineRecord.balanceDue, closeTo(0.0, 0.01));
        expect(offlineRecord.invoicePaymentsCount, 2);
        expect(offlineRecord.items, hasLength(2));

        // Verify channel filtering returns Online vs Offline cleanly
        final onlineOnly =
            await repo.getAllPayments(channelFilter: PaymentChannel.online);
        final offlineOnly =
            await repo.getAllPayments(channelFilter: PaymentChannel.offline);
        expect(onlineOnly, hasLength(1));
        expect(onlineOnly.single.referenceId, 'UPI-UTR-445566');
        expect(offlineOnly, hasLength(1));
        expect(offlineOnly.single.referenceId, offlineRecord.referenceId);

        // Product search returns matching payments
        final productFiltered =
            await repo.getAllPayments(searchQuery: 'Matte Lip Tint');
        expect(productFiltered, hasLength(2));
      },
    );
  });

  group('Payment History & Reference ID Tracking UI flows', () {
    setUp(() {
      InjectionContainer.init();
      QuickBillMockDataSource.enableDemoLastSale = true;
    });

    tearDown(() {
      QuickBillMockDataSource.enableDemoLastSale = false;
    });

    testWidgets(
      'QuickCounterBill -> custom Reference ID & Online UPI -> PaymentCollectedPage -> PaymentDetailsPage',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final mockQuickBill =
            InjectionContainer.quickBillDataSource as QuickBillMockDataSource;
        mockQuickBill.resetDraft(
          products: const [
            BillProductItemModel(
              id: 'prod_rice',
              name: 'Daawat Basmati Rice',
              quantity: 2,
              unitPrice: 140.0,
            ),
          ],
        );

        await tester.pumpWidget(const BillXApp());
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        await tester.tap(find.byIcon(Icons.add));
        await tester.pumpAndSettle();
        await tester.tap(find.text('View Bill'));
        await tester.pumpAndSettle();

        // Select UPI (Online Payment) and enter custom Reference ID
        await tester.tap(find.text('UPI'));
        await tester.pumpAndSettle();
        expect(find.text('Online Payment'), findsOneWidget);

        await tester.enterText(
          find.byKey(const ValueKey('quick_bill_reference_input')),
          'UTR-PHONEPE-9001',
        );
        await tester.pumpAndSettle();

        // Collect Payment -> PaymentCollectedPage displays channel & Reference ID
        await tester.tap(find.text('Collect Payment'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));
        await tester.pumpAndSettle();

        expect(find.text('Payment Collected'), findsOneWidget);
        expect(find.text('Online Payment'), findsOneWidget);
        expect(find.text('UTR-PHONEPE-9001'), findsOneWidget);

        // Open Track Payment Details -> PaymentDetailsPage shows purchased item
        final trackBtn =
            find.byKey(const ValueKey('payment_collected_history_btn'));
        await tester.ensureVisible(trackBtn);
        await tester.tap(trackBtn);
        await tester.pumpAndSettle();

        expect(find.byType(PaymentDetailsPage), findsOneWidget);
        expect(find.text('UTR-PHONEPE-9001'), findsAtLeast(1));
        expect(find.text('Online Payment'), findsAtLeast(1));
        expect(find.text('Daawat Basmati Rice'), findsOneWidget);
      },
    );

    testWidgets(
      'RecordPaymentPage saves Offline Cash payment with Reference ID and shows in PaymentDetailsPage',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        await tester.pumpWidget(
          const MaterialApp(
            home: RecordPaymentPage(
              invoiceNumber: 'INV-2026-088',
              clientName: 'Royal Mart',
              outstandingBalance: 1500.0,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final textFields = find.byType(TextField);
        await tester.enterText(textFields.at(0), '1500');
        await tester.enterText(textFields.at(1), 'Cash');
        await tester.pumpAndSettle();
        expect(find.text('Offline Payment'), findsOneWidget);

        await tester.enterText(textFields.at(3), 'CASH-REG-8801');
        await tester.pumpAndSettle();

        await tester.tap(find.text('Save Payment'));
        await tester.pumpAndSettle();

        expect(find.text('Payment Received'), findsOneWidget);
        expect(find.text('Offline Payment'), findsOneWidget);
        expect(find.text('CASH-REG-8801'), findsOneWidget);

        final trackBtn =
            find.byKey(const ValueKey('payment_received_track_btn'));
        await tester.ensureVisible(trackBtn);
        await tester.tap(trackBtn);
        await tester.pumpAndSettle();

        expect(find.byType(PaymentDetailsPage), findsOneWidget);
        expect(find.text('CASH-REG-8801'), findsAtLeast(1));
        expect(find.text('Offline Payment'), findsAtLeast(1));
        expect(find.text('Royal Mart'), findsOneWidget);
      },
    );

    testWidgets(
      'PaymentHistoryPage tracks by Reference ID and filters Online vs Offline payments',
      (tester) async {
        tester.view.physicalSize = const Size(430, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() => tester.view.resetPhysicalSize());

        final dataSource = InMemoryPaymentHistoryDataSource();
        final repo = PaymentHistoryRepositoryImpl(dataSource: dataSource);
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(() async => db.close());

        await db.createBillTransaction(
          CreateBillRequest(
            series: 'INV',
            clientName: 'Ananya Studio',
            invoiceDate: DateTime(2026, 9, 17, 14, 0),
            subtotalMinor: 120000,
            totalMinor: 120000,
            amountPaidMinor: 120000,
            paymentMethod: 'UPI',
            paymentReference: 'PAY-ONL-20260917-AAA111',
            businessNameSnapshot: 'Glow Beauty',
            items: const [
              BillLineInput(
                description: 'Hydra Facial Kit',
                quantity: 1,
                unitPriceMinor: 120000,
                gstRate: 0,
                taxAmountMinor: 0,
                lineTotalMinor: 120000,
              ),
            ],
          ),
        );
        await db.createBillTransaction(
          CreateBillRequest(
            series: 'INV',
            clientName: 'Rohan Traders',
            invoiceDate: DateTime(2026, 9, 17, 15, 0),
            subtotalMinor: 50000,
            totalMinor: 50000,
            amountPaidMinor: 50000,
            paymentMethod: 'CASH',
            paymentReference: 'PAY-OFL-20260917-BBB222',
            businessNameSnapshot: 'Glow Beauty',
            items: const [
              BillLineInput(
                description: 'Herbal Face Wash',
                quantity: 2,
                unitPriceMinor: 25000,
                gstRate: 0,
                taxAmountMinor: 0,
                lineTotalMinor: 50000,
              ),
            ],
          ),
        );

        final localRepo = PaymentHistoryRepositoryImpl(
          dataSource: PaymentHistoryLocalDataSource(database: db),
        );

        // Ensure InMemory repo isn't left unreferenced if needed; pump with localRepo
        expect(await repo.getAllPayments(), isEmpty);

        await tester.pumpWidget(
          MaterialApp(
            home: PaymentHistoryPage(repository: localRepo),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Payment History'), findsOneWidget);
        expect(find.text('PAY-ONL-20260917-AAA111'), findsOneWidget);
        expect(find.text('PAY-OFL-20260917-BBB222'), findsOneWidget);
        expect(find.text('Hydra Facial Kit'), findsOneWidget);
        expect(find.text('Herbal Face Wash'), findsOneWidget);

        // Filter Online only
        await tester.tap(find.byKey(const ValueKey('payment_filter_online')));
        await tester.pumpAndSettle();
        expect(find.text('PAY-ONL-20260917-AAA111'), findsOneWidget);
        expect(find.text('PAY-OFL-20260917-BBB222'), findsNothing);

        // Filter Offline only
        await tester.tap(find.byKey(const ValueKey('payment_filter_offline')));
        await tester.pumpAndSettle();
        expect(find.text('PAY-ONL-20260917-AAA111'), findsNothing);
        expect(find.text('PAY-OFL-20260917-BBB222'), findsOneWidget);

        // Reset filter & test unknown Reference ID message
        await tester.tap(find.byKey(const ValueKey('payment_filter_all')));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('payment_tracker_ref_input')),
          'NON-EXISTENT-999',
        );
        await tester.tap(find.byKey(const ValueKey('payment_tracker_lookup_btn')));
        await tester.pumpAndSettle();
        expect(
          find.text('No payment found for Reference ID "NON-EXISTENT-999".'),
          findsOneWidget,
        );

        // Track valid Online Reference ID -> jumps straight to PaymentDetailsPage
        await tester.enterText(
          find.byKey(const ValueKey('payment_tracker_ref_input')),
          'PAY-ONL-20260917-AAA111',
        );
        await tester.tap(find.byKey(const ValueKey('payment_tracker_lookup_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(PaymentDetailsPage), findsOneWidget);
        expect(find.text('PAY-ONL-20260917-AAA111'), findsAtLeast(1));
        expect(find.text('Online Payment'), findsAtLeast(1));
        expect(find.text('Ananya Studio'), findsOneWidget);
        expect(find.text('Hydra Facial Kit'), findsOneWidget);
      },
    );
  });
}
