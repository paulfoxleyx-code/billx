import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/utils/invoice_number_formatter.dart';
import 'package:billx/core/utils/money.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_event.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_state.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/features/billing/data/datasources/billing_local_datasource.dart';
import 'package:billx/features/billing/data/datasources/billing_mock_datasource.dart';
import 'package:billx/features/billing/domain/entities/invoice_item.dart';
import 'package:billx/features/dashboard/data/datasources/dashboard_local_datasource.dart';
import 'package:billx/features/dashboard/data/datasources/dashboard_mock_datasource.dart';
import 'package:billx/features/invoice_preview/data/datasources/invoice_preview_local_datasource.dart';
import 'package:billx/features/parties/data/datasources/parties_local_datasource.dart';
import 'package:billx/features/parties/data/datasources/parties_mock_datasource.dart';
import 'package:billx/features/parties/data/models/party_item_model.dart';
import 'package:billx/features/parties/domain/entities/party_item.dart';
import 'package:billx/features/products/data/datasources/products_local_datasource.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/products/data/models/product_item_model.dart';
import 'package:billx/features/quick_bill/data/datasources/quick_bill_local_datasource.dart';
import 'package:billx/features/quick_bill/data/datasources/quick_bill_mock_datasource.dart';
import 'package:billx/features/quick_bill/data/models/bill_product_item_model.dart';
import 'package:billx/features/quick_bill/data/models/customer_selection_model.dart';
import 'package:billx/features/quick_bill/data/models/quick_bill_draft_model.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_draft.dart';

void main() {
  late AppDatabase db;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    await InjectionContainer.closeDatabase();
  });

  group('Phase 1 Drift & Local DataSource Persistence', () {
    test('initProduction wires one AppDatabase and zero mock data sources', () {
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );

      expect(identical(InjectionContainer.database, db), isTrue);
      expect(
        InjectionContainer.preferencesLocalDataSource,
        isA<PreferencesLocalDataSourceImpl>(),
      );
      expect(InjectionContainer.accountDataSource, isA<AccountLocalDataSource>());
      expect(InjectionContainer.productsDataSource, isA<ProductsLocalDataSource>());
      expect(InjectionContainer.partiesDataSource, isA<PartiesLocalDataSource>());
      expect(InjectionContainer.billingDataSource, isA<BillingLocalDataSource>());
      expect(
        InjectionContainer.dashboardDataSource,
        isA<DashboardLocalDataSource>(),
      );
      expect(
        InjectionContainer.quickBillDataSource,
        isA<QuickBillLocalDataSource>(),
      );
      expect(
        InjectionContainer.invoicePreviewDataSource,
        isA<InvoicePreviewLocalDataSource>(),
      );

      final quickBillDs =
          InjectionContainer.quickBillDataSource as QuickBillLocalDataSource;
      final previewDs =
          InjectionContainer.invoicePreviewDataSource as InvoicePreviewLocalDataSource;
      final productsDs =
          InjectionContainer.productsDataSource as ProductsLocalDataSource;
      final partiesDs =
          InjectionContainer.partiesDataSource as PartiesLocalDataSource;
      final billingDs =
          InjectionContainer.billingDataSource as BillingLocalDataSource;
      final dashboardDs =
          InjectionContainer.dashboardDataSource as DashboardLocalDataSource;

      expect(identical(quickBillDs.database, db), isTrue);
      expect(identical(previewDs.database, db), isTrue);
      expect(identical(productsDs.database, db), isTrue);
      expect(identical(partiesDs.database, db), isTrue);
      expect(identical(billingDs.database, db), isTrue);
      expect(identical(dashboardDs.database, db), isTrue);
    });

    test('Products persist in Drift + SharedPreferences extras across restarts', () async {
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );

      const paper = ProductItemModel(
        id: 'prod_1',
        name: 'A4 Copier Paper',
        price: 250.0,
        mrp: 290.0,
        itemCode: 'A4-75GSM',
        unit: 'Ream',
        stockQuantity: 12,
        category: 'Stationery',
        subCategory: 'Paper',
        gstRate: 12.0,
      );
      const grooming = ProductItemModel(
        id: 'svc_1',
        name: 'Haircut & Styling',
        price: 499.0,
        unit: 'Session',
        stockQuantity: 0,
        category: 'Salon',
        isService: true,
        durationMinutes: 45,
        specialist: 'Maya',
        gstRate: 18.0,
      );

      await InjectionContainer.productsDataSource.addProduct(paper);
      await InjectionContainer.productsDataSource.addProduct(grooming);
      await InjectionContainer.productsDataSource.updateProduct(
        const ProductItemModel(
          id: 'prod_1',
          name: 'A4 Copier Paper 80GSM',
          price: 275.0,
          mrp: 310.0,
          itemCode: 'A4-80GSM',
          unit: 'Ream',
          stockQuantity: 8,
          category: 'Stationery',
          subCategory: 'Paper',
          gstRate: 12.0,
        ),
      );

      // Simulate restart by re-initializing container with new local data source instances
      final restartedPrefs = await SharedPreferences.getInstance();
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: restartedPrefs,
        db: db,
      );

      final loaded = await InjectionContainer.productsDataSource.getProducts();
      expect(loaded, hasLength(2));

      final reloadedPaper = loaded.firstWhere((p) => p.id == 'prod_1');
      expect(reloadedPaper.name, 'A4 Copier Paper 80GSM');
      expect(reloadedPaper.price, 275.0);
      expect(reloadedPaper.mrp, 310.0);
      expect(reloadedPaper.itemCode, 'A4-80GSM');
      expect(reloadedPaper.stockQuantity, 8);
      expect(reloadedPaper.isService, isFalse);

      final reloadedSvc = loaded.firstWhere((p) => p.id == 'svc_1');
      expect(reloadedSvc.isService, isTrue);
      expect(reloadedSvc.durationMinutes, 45);
      expect(reloadedSvc.specialist, 'Maya');

      final summary =
          await InjectionContainer.productsDataSource.getProductsSummary();
      expect(summary.totalProductsCount, 2);
      // Service stock value is excluded; only physical product 275.0 * 8 = 2200.0 counts
      expect(summary.totalStockValue, 2200.0);

      await InjectionContainer.productsDataSource.deleteProduct('svc_1');
      final afterDelete =
          await InjectionContainer.productsDataSource.getProducts();
      expect(afterDelete, hasLength(1));
      expect(afterDelete.first.id, 'prod_1');
    });

    test('Parties persist in Drift + businessName extra across restarts', () async {
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );

      const party = PartyItemModel(
        id: 'party_1',
        name: 'Vikram Singh',
        businessName: 'Vikram Stationery Mart',
        phoneNumber: '+91 99887 76655',
        initials: 'VS',
        balance: 1450.0,
        status: PartyStatus.owesYou,
        businessAddress: 'MG Road, Kochi',
        taxId: '32AABCV1234F1Z5',
        taxIdType: 'GSTIN',
        countryCode: 'IN',
        stateCode: 'KL',
        email: 'vikram@mart.in',
        pinCode: '682016',
        paymentTerms: 'Net 15',
      );

      await InjectionContainer.partiesDataSource.addParty(party);

      // Simulate restart
      final restartedPrefs = await SharedPreferences.getInstance();
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: restartedPrefs,
        db: db,
      );

      final parties = await InjectionContainer.partiesDataSource.getParties();
      expect(parties, hasLength(1));
      expect(parties.first.name, 'Vikram Singh');
      expect(parties.first.initials, 'VS');
      expect(parties.first.businessName, 'Vikram Stationery Mart');
      expect(parties.first.taxId, '32AABCV1234F1Z5');
      expect(parties.first.taxIdType, 'GSTIN');
      expect(parties.first.countryCode, 'IN');
      expect(parties.first.stateCode, 'KL');
      expect(parties.first.gstin, '32AABCV1234F1Z5');
      expect(parties.first.balance, 1450.0);
      expect(parties.first.status, PartyStatus.owesYou);

      final summary =
          await InjectionContainer.partiesDataSource.getPartiesSummary();
      expect(summary.totalOutstanding, 1450.0);
      expect(summary.unpaidInvoicesCount, 1);

      await InjectionContainer.partiesDataSource.deleteParty('party_1');
      expect(await InjectionContainer.partiesDataSource.getParties(), isEmpty);
    });

    test(
      'Saving a bill persists across QuickBill, Billing, Dashboard, InvoicePreview & deducts stock across restart',
      () async {
        InjectionContainer.initProduction(
          isAuthenticated: true,
          sharedPreferences: prefs,
          db: db,
        );

        await InjectionContainer.updateUserProfileUseCase(
          const UserProfile(
            id: 'usr_1',
            name: 'Paul',
            storeName: 'Paul General Store',
            initials: 'PG',
            phoneNumber: '+91 98765 00001',
            email: 'paul@store.in',
            gstin: '32ABCDE1234F1Z9',
            address: '12 Market Road, Kochi',
            upiId: 'paul@upi',
          ),
        );

        await InjectionContainer.productsDataSource.addProduct(
          const ProductItemModel(
            id: 'p_rice',
            name: 'Matta Rice 5kg',
            price: 400.0,
            unit: 'Bag',
            stockQuantity: 10,
            category: 'Grocery',
            gstRate: 5.0,
          ),
        );

        final billDate = DateTime.now();
        final fy = InvoiceNumberFormatter.indiaFinancialYear(billDate);
        final expectedBillNumber = InvoiceNumberFormatter.formatInvoiceNumber(
          series: 'INV',
          financialYear: fy,
          sequence: 1,
        );
        final expectedNextNumber = InvoiceNumberFormatter.formatInvoiceNumber(
          series: 'INV',
          financialYear: fy,
          sequence: 2,
        );

        final draftToSave = QuickBillDraftModel(
          invoiceNumber: expectedBillNumber,
          date: billDate,
          customer: const CustomerSelectionModel(
            id: 'cust_rohan',
            name: 'Rohan Enterprises',
            description: 'Kakkanad, Kochi',
            isWalkIn: false,
          ),
          products: const [
            BillProductItemModel(
              id: 'p_rice',
              name: 'Matta Rice 5kg',
              quantity: 3,
              unitPrice: 400.0,
              unit: 'Bag',
            ),
          ],
          paymentMethod: PaymentMethodType.upi,
          discount: 100.0,
          gstPercentage: 10.0,
        );

        // First test draft persistence mid-session across restart
        await InjectionContainer.quickBillDataSource.setDraft(draftToSave);
        final midRestartPrefs = await SharedPreferences.getInstance();
        InjectionContainer.initProduction(
          isAuthenticated: true,
          sharedPreferences: midRestartPrefs,
          db: db,
        );
        final loadedDraft =
            await InjectionContainer.quickBillDataSource.getDraftBill();
        expect(loadedDraft.invoiceNumber, expectedBillNumber);
        expect(loadedDraft.customer.name, 'Rohan Enterprises');
        expect(loadedDraft.products, hasLength(1));
        expect(loadedDraft.discount, 100.0);

        // Save completed bill
        await InjectionContainer.quickBillDataSource.saveBill(draftToSave);

        // Simulate full app restart after billing
        final restartedPrefs = await SharedPreferences.getInstance();
        InjectionContainer.initProduction(
          isAuthenticated: true,
          sharedPreferences: restartedPrefs,
          db: db,
        );

        // 1. Stock deducted in Drift Products table (10 - 3 = 7)
        final productsAfter =
            await InjectionContainer.productsDataSource.getProducts();
        expect(productsAfter.single.stockQuantity, 7);

        // 2. QuickBill advanced next sequential invoice number and retained last sale
        final nextDraft =
            await InjectionContainer.quickBillDataSource.getDraftBill();
        expect(nextDraft.invoiceNumber, expectedNextNumber);
        expect(nextDraft.products, isEmpty);
        final lastSale =
            InjectionContainer.quickBillDataSource.getLastCompletedSale();
        expect(lastSale.invoiceNumber, expectedBillNumber);
        expect(lastSale.grandTotal, 1210.0); // (1200 - 100) * 1.10

        // 3. Billing reflects real Drift invoice
        final invoices = await InjectionContainer.billingDataSource.getInvoices();
        expect(invoices, hasLength(1));
        expect(invoices.single.invoiceNumber, expectedBillNumber);
        expect(invoices.single.clientName, 'Rohan Enterprises');
        expect(invoices.single.amount, 1210.0);
        expect(invoices.single.status, InvoiceStatus.paid);

        final billingSummary =
            await InjectionContainer.billingDataSource.getBillingSummary();
        expect(billingSummary.totalInvoices, 1);
        expect(billingSummary.totalAmount, 1210.0);
        expect(billingSummary.paidCount, 1);

        // 4. Dashboard reflects live Drift metrics and clean sync state (no fake counts)
        final recentBills =
            await InjectionContainer.dashboardDataSource.getRecentBills();
        expect(recentBills, hasLength(1));
        expect(recentBills.single.clientName, 'Rohan Enterprises');
        expect(recentBills.single.amount, 1210.0);

        final salesMetrics =
            await InjectionContainer.dashboardDataSource.getSalesMetrics();
        expect(salesMetrics.currentMonthTotal, 1210.0);
        expect(salesMetrics.sparklineTrend, [1210.0]);

        final syncStatus =
            await InjectionContainer.dashboardDataSource.getSyncStatus();
        expect(syncStatus.offlineQueuedSalesCount, 0);
        expect(syncStatus.isPending, isFalse);

        // 5. InvoicePreview renders actual saved issuer, customer, and items
        final detail = await InjectionContainer.invoicePreviewDataSource
            .getInvoiceDetail(expectedBillNumber);
        expect(detail.issuer.name, 'Paul General Store');
        expect(detail.issuer.gstin, '32ABCDE1234F1Z9');
        expect(detail.client.clientName, 'Rohan Enterprises');
        expect(detail.items, hasLength(1));
        expect(detail.items.single.name, 'Matta Rice 5kg');
        expect(detail.items.single.quantity, 3);
        expect(detail.total, 1210.0);
      },
    );

    test('All mock data source demo flags default to false with empty/zero data', () async {
      expect(DashboardMockDataSource.enableDemoRecentBills, isFalse);
      expect(BillingMockDataSource.enableDemoInvoices, isFalse);
      expect(PartiesMockDataSource.enableDemoParties, isFalse);
      expect(ProductsMockDataSource.enableDemoProducts, isFalse);
      expect(QuickBillMockDataSource.enableDemoLastSale, isFalse);

      expect(await DashboardMockDataSource().getRecentBills(), isEmpty);
      final mockSync = await DashboardMockDataSource().getSyncStatus();
      expect(mockSync.offlineQueuedSalesCount, 0);
      expect(mockSync.isPending, isFalse);
      expect(await BillingMockDataSource().getInvoices(), isEmpty);
      expect(await PartiesMockDataSource().getParties(), isEmpty);
      expect(await ProductsMockDataSource().getProducts(), isEmpty);
    });

    test(
      'Double tap on SaveAndShareBillEvent with real AppDatabase creates only ONE invoice, stock deduction & party balance update',
      () async {
        InjectionContainer.initProduction(
          isAuthenticated: true,
          sharedPreferences: prefs,
          db: db,
        );

        await InjectionContainer.partiesDataSource.addParty(
          const PartyItemModel(
            id: 'party_dbl',
            name: 'Meera Stores',
            phoneNumber: '+91 90000 22222',
            initials: 'MS',
            balance: 0.0,
            status: PartyStatus.settled,
          ),
        );
        await InjectionContainer.productsDataSource.addProduct(
          const ProductItemModel(
            id: 'prod_dbl',
            name: 'Note Book',
            price: 100.0,
            unit: 'pcs',
            stockQuantity: 10,
            category: 'Stationery',
            gstRate: 0.0,
          ),
        );

        final bloc = InjectionContainer.createQuickBillBloc();
        addTearDown(bloc.close);
        await bloc.stream.firstWhere((s) => s is QuickBillLoadedState);

        final loaded = bloc.state as QuickBillLoadedState;
        bloc.add(
          SetBillDraftEvent(
            loaded.draft.copyWith(
              customer: const CustomerSelectionModel(
                id: 'party_dbl',
                name: 'Meera Stores',
                description: '+91 90000 22222',
                isWalkIn: false,
              ),
              products: const [
                BillProductItemModel(
                  id: 'prod_dbl',
                  name: 'Note Book',
                  quantity: 2,
                  unitPrice: 100.0,
                ),
              ],
              paymentMethod: PaymentMethodType.credit,
              gstPercentage: 0.0,
            ),
          ),
        );
        await bloc.stream.firstWhere(
          (s) => s is QuickBillLoadedState && s.draft.products.isNotEmpty,
        );

        // Simulate rapid double tap
        bloc.add(const SaveAndShareBillEvent());
        bloc.add(const SaveAndShareBillEvent());

        await bloc.stream.firstWhere(
          (s) => s is QuickBillLoadedState && s.isSavedSuccessfully,
        );
        await Future<void>.delayed(const Duration(milliseconds: 100));

        final invoices = await db.getAllInvoices();
        expect(invoices, hasLength(1));

        final product = (await db.getProductById('prod_dbl'))!;
        expect(product.stockQuantity, 8); // Deducted once (10 - 2)

        final movements = await db.getStockMovementsForProduct('prod_dbl');
        expect(movements, hasLength(1));
        expect(movements.single.delta, -2);

        final party = (await db.getPartyById('party_dbl'))!;
        expect(party.balanceMinor, Money.fromMajor(200.0).minorUnits);
      },
    );

    test(
      'BillingLocalDataSource & PartiesLocalDataSource compute OVERDUE at query time and update across payments',
      () async {
        InjectionContainer.initProduction(
          isAuthenticated: true,
          sharedPreferences: prefs,
          db: db,
        );

        await InjectionContainer.partiesDataSource.addParty(
          const PartyItemModel(
            id: 'party_od',
            name: 'Past Due Traders',
            phoneNumber: '+91 91234 56789',
            initials: 'PD',
            balance: 0.0,
            status: PartyStatus.settled,
          ),
        );

        final inv = await db.createBillTransaction(
          CreateBillRequest(
            series: 'INV',
            partyId: 'party_od',
            clientName: 'Past Due Traders',
            invoiceDate: DateTime.now().subtract(const Duration(days: 10)),
            dueDate: DateTime.now().subtract(const Duration(days: 2)),
            subtotalMinor: 100000,
            totalMinor: 100000,
            amountPaidMinor: 0,
            paymentMethod: 'CREDIT',
            items: const [],
          ),
        );

        // Stored DB status stays PENDING, but query-time datasources report OVERDUE
        expect(inv.status, 'PENDING');
        final invoices = await InjectionContainer.billingDataSource.getInvoices();
        expect(invoices.single.status, InvoiceStatus.overdue);

        final billingSummary =
            await InjectionContainer.billingDataSource.getBillingSummary();
        expect(billingSummary.overdueCount, 1);

        final parties = await InjectionContainer.partiesDataSource.getParties();
        expect(parties.single.status, PartyStatus.overdue);
        expect(parties.single.balance, 1000.0);

        // Partial payment -> stored PARTIALLY_PAID; still past due so query computes OVERDUE
        final partial = await db.recordPaymentTransaction(
          invoiceId: inv.id,
          amountMinor: 40000,
          method: 'UPI',
        );
        expect(partial.status, 'PARTIALLY_PAID');

        // Final payment settles invoice & party balance cleanly
        final settled = await db.recordPaymentTransaction(
          invoiceId: inv.id,
          amountMinor: 60000,
          method: 'CASH',
        );
        expect(settled.status, 'PAID');

        final invoicesAfter =
            await InjectionContainer.billingDataSource.getInvoices();
        expect(invoicesAfter.single.status, InvoiceStatus.paid);

        final partiesAfter =
            await InjectionContainer.partiesDataSource.getParties();
        expect(partiesAfter.single.status, PartyStatus.settled);
        expect(partiesAfter.single.balance, 0.0);
      },
    );
  });
}
