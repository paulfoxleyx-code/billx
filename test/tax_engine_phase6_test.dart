import 'dart:io';

import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/tax/tax_calculator.dart';
import 'package:billx/core/tax/tax_rules_catalog.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/country_tax_config.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/invoice_preview/data/datasources/invoice_preview_local_datasource.dart';
import 'package:billx/features/parties/data/datasources/parties_local_datasource.dart';
import 'package:billx/features/parties/data/models/party_item_model.dart';
import 'package:billx/features/parties/domain/entities/party_item.dart';
import 'package:billx/features/products/data/datasources/products_local_datasource.dart';
import 'package:billx/features/products/data/models/product_item_model.dart';
import 'package:billx/features/quick_bill/data/datasources/quick_bill_local_datasource.dart';
import 'package:billx/features/quick_bill/data/models/bill_product_item_model.dart';
import 'package:billx/features/quick_bill/data/models/customer_selection_model.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_draft.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    TaxRulesCatalog.resetCacheForTesting();
  });

  group('Phase 6.1 Versioned Tax Rules Catalog', () {
    test('loads catalog JSON asset with India GST 2.0 Sep 2025 reform slabs', () {
      final rawJson =
          File('assets/data/tax_rates_catalog.json').readAsStringSync();
      TaxRulesCatalog.loadFromJsonString(rawJson);

      final postReformDate = DateTime.utc(2025, 9, 22);
      final newRates = TaxRulesCatalog.offeredRatesForInvoice(
        countryCodeOrName: 'IN',
        invoiceDate: postReformDate,
      );
      expect(newRates, equals([0.0, 5.0, 18.0, 40.0]));
      expect(newRates.contains(12.0), isFalse);
      expect(newRates.contains(28.0), isFalse);
      expect(
        TaxRulesCatalog.isRetiredHistoricalSlab(
          countryCodeOrName: 'India',
          rate: 12.0,
          date: postReformDate,
        ),
        isTrue,
      );
      expect(
        TaxRulesCatalog.isRetiredHistoricalSlab(
          countryCodeOrName: 'India',
          rate: 28.0,
          date: postReformDate,
        ),
        isTrue,
      );
    });

    test('retains legacy India GST 12% and 28% only for pre-reform or existing invoices', () {
      final preReformDate = DateTime.utc(2025, 9, 21);
      final preReformRates = TaxRulesCatalog.offeredRatesForInvoice(
        countryCodeOrName: 'India',
        invoiceDate: preReformDate,
      );
      expect(preReformRates, equals([0.0, 5.0, 12.0, 18.0, 28.0]));

      // Existing invoice originally stamped at legacy 12% remains editable on post-reform date.
      final existingPostReform = TaxRulesCatalog.offeredRatesForInvoice(
        countryCodeOrName: 'IN',
        invoiceDate: DateTime.utc(2026, 2, 1),
        isExistingInvoice: true,
        existingInvoiceRate: 12.0,
      );
      expect(existingPostReform, equals([0.0, 5.0, 12.0, 18.0, 40.0]));
    });

    test('CountryTaxConfig delegates versioned slabs & US/CA custom business rates', () {
      final india = CountryTaxConfig.fromIsoOrPhone('IN');
      final us = CountryTaxConfig.fromIsoOrPhone('US');
      final ca = CountryTaxConfig.fromIsoOrPhone('CA');
      final ae = CountryTaxConfig.fromIsoOrPhone('AE');
      final sa = CountryTaxConfig.fromIsoOrPhone('SA');

      expect(india.currencyCode, 'INR');
      expect(india.allowsCustomBusinessRate, isFalse);
      expect(
        india.offeredRatesForInvoice(invoiceDate: DateTime.utc(2025, 10, 1)),
        equals([0.0, 5.0, 18.0, 40.0]),
      );

      expect(us.currencyCode, 'USD');
      expect(us.allowsCustomBusinessRate, isTrue);
      expect(us.offeredRatesForInvoice(), isEmpty);

      expect(ca.currencyCode, 'CAD');
      expect(ca.allowsCustomBusinessRate, isTrue);
      expect(ca.offeredRatesForInvoice(), isEmpty);

      expect(ae.currencyCode, 'AED');
      expect(ae.offeredRatesForInvoice(), equals([0.0, 5.0]));

      expect(sa.currencyCode, 'SAR');
      expect(sa.offeredRatesForInvoice(), equals([0.0, 15.0]));
    });
  });

  group('Phase 6.1 TaxCalculator CGST+SGST, IGST, Inclusive/Exclusive & Rounding', () {
    test('intra-state supply splits into CGST + SGST even on odd minor units', () {
      // 1 unit * Rs. 1.00 = 100 paise @ 5% -> 5 paise tax (odd number)
      // Rounding rule: cgst = 5 ~/ 2 = 2, sgst = 5 - 2 = 3 (exact paisa reconciliation)
      final breakdown = TaxCalculator.calculate(
        countryCodeOrName: 'IN',
        lines: const [
          TaxLineInput(
            description: 'Staples',
            hsnSac: '1006',
            quantity: 1,
            unitPriceMinor: 100,
            taxRatePercent: 5.0,
          ),
        ],
        pricingMode: TaxPricingMode.exclusive,
        sellerState: 'Maharashtra',
        placeOfSupplyState: '27', // Same state via GST state code 27
      );

      expect(breakdown.supplyType, SupplyType.intraState);
      expect(breakdown.taxTotalMinor, 5);
      expect(breakdown.cgstMinor, 2);
      expect(breakdown.sgstMinor, 3);
      expect(breakdown.cgstMinor + breakdown.sgstMinor, breakdown.taxTotalMinor);
      expect(breakdown.igstMinor, 0);
      expect(breakdown.grandTotalMinor, 105);
    });

    test('inter-state supply assigns 100% of GST to IGST', () {
      final breakdown = TaxCalculator.calculate(
        countryCodeOrName: 'IN',
        lines: const [
          TaxLineInput(
            description: 'IT Consulting',
            hsnSac: '998314',
            quantity: 1,
            unitPriceMinor: 100000, // Rs 1000.00
            taxRatePercent: 18.0,
          ),
        ],
        pricingMode: TaxPricingMode.exclusive,
        sellerState: 'Maharashtra',
        placeOfSupplyState: 'Karnataka',
      );

      expect(breakdown.supplyType, SupplyType.interState);
      expect(breakdown.taxTotalMinor, 18000);
      expect(breakdown.igstMinor, 18000);
      expect(breakdown.cgstMinor, 0);
      expect(breakdown.sgstMinor, 0);
      expect(breakdown.grandTotalMinor, 118000);
    });

    test('inclusive tax mode backs out taxable base using Half-Up rounding', () {
      // Rs. 118.00 inclusive @ 18% -> taxable Rs 100.00 (10000), GST Rs 18.00 (1800)
      final breakdown = TaxCalculator.calculate(
        countryCodeOrName: 'IN',
        lines: const [
          TaxLineInput(
            description: 'Widget',
            hsnSac: '8471',
            quantity: 1,
            unitPriceMinor: 11800,
            taxRatePercent: 18.0,
          ),
        ],
        pricingMode: TaxPricingMode.inclusive,
        sellerState: 'Delhi',
        placeOfSupplyState: 'Delhi',
      );

      expect(breakdown.grandTotalMinor, 11800);
      expect(breakdown.taxableTotalMinor, 10000);
      expect(breakdown.taxTotalMinor, 1800);
      expect(breakdown.cgstMinor, 900);
      expect(breakdown.sgstMinor, 900);
      expect(breakdown.subtotalMinor - breakdown.discountMinor + breakdown.taxTotalMinor,
          breakdown.grandTotalMinor);
    });

    test('documented half-up rounding & unregistered business zero tax', () {
      expect(TaxCalculator.roundHalfUp(1, 2), 1); // 0.5 -> 1
      expect(TaxCalculator.roundHalfUp(5, 10), 1); // 0.5 -> 1
      expect(TaxCalculator.roundHalfUp(4, 10), 0); // 0.4 -> 0

      final unregistered = TaxCalculator.calculate(
        countryCodeOrName: 'IN',
        lines: const [
          TaxLineInput(
            description: 'Chair',
            quantity: 1,
            unitPriceMinor: 50000,
            taxRatePercent: 18.0,
          ),
        ],
        taxRegistered: false,
      );
      expect(unregistered.taxTotalMinor, 0);
      expect(unregistered.cgstMinor, 0);
      expect(unregistered.sgstMinor, 0);
      expect(unregistered.igstMinor, 0);
      expect(unregistered.grandTotalMinor, 50000);
    });

    test('distributes bill discount proportionally across mixed slab lines', () {
      // Line A: 1000.00 @ 5%, Line B: 1000.00 @ 18%, Bill discount: 200.00 -> 100 off each
      final breakdown = TaxCalculator.calculate(
        countryCodeOrName: 'IN',
        lines: const [
          TaxLineInput(
            description: 'Item A',
            hsnSac: '0401',
            quantity: 1,
            unitPriceMinor: 100000,
            taxRatePercent: 5.0,
          ),
          TaxLineInput(
            description: 'Item B',
            hsnSac: '8471',
            quantity: 1,
            unitPriceMinor: 100000,
            taxRatePercent: 18.0,
          ),
        ],
        discountMinor: 20000,
      );

      expect(breakdown.lines[0].taxableMinor, 90000);
      expect(breakdown.lines[0].taxMinor, 4500);
      expect(breakdown.lines[1].taxableMinor, 90000);
      expect(breakdown.lines[1].taxMinor, 16200);
      expect(breakdown.taxTotalMinor, 20700);
      expect(breakdown.grandTotalMinor, 200700);
    });
  });

  group('Phase 6.1 End-to-End Persistence & Preview Wiring', () {
    late AppDatabase db;
    late SharedPreferences prefs;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('persists pricing mode & US custom rate and computes inter-state IGST + HSN on invoice', () async {
      final prefsDs = PreferencesLocalDataSourceImpl(prefs);
      await prefsDs.savePreferences(
        const OnboardingPreferences(
          country: 'India',
          state: 'Maharashtra',
          city: 'Mumbai',
          taxRegistration: 'Registered',
          taxId: '27ABCDE1234F1Z5',
          taxPricingMode: 'inclusive',
          customTaxRate: 8.25,
          isOnboardingCompleted: true,
        ),
      );

      // Re-read preferences in a clean instance to confirm persistence.
      final prefsDs2 = PreferencesLocalDataSourceImpl(prefs);
      final loadedPrefs = await prefsDs2.getPreferences();
      expect(loadedPrefs.taxPricingMode, 'inclusive');
      expect(loadedPrefs.customTaxRate, 8.25);

      final accountDs = AccountLocalDataSource(
        sharedPreferences: prefs,
        preferencesDataSource: prefsDs2,
      );
      final productsDs = ProductsLocalDataSource(database: db);
      final partiesDs = PartiesLocalDataSource(database: db);

      await productsDs.addProduct(
        const ProductItemModel(
          id: 'p_hsn',
          name: 'Laptop Charger',
          price: 1180.0,
          unit: 'pcs',
          stockQuantity: 10,
          category: 'Electronics',
          gstRate: 18.0,
          hsnSac: '850440',
        ),
      );

      await partiesDs.addParty(
        const PartyItemModel(
          id: 'party_ka',
          name: 'Bengaluru Tech',
          initials: 'BT',
          phoneNumber: '9876543210',
          balance: 0.0,
          status: PartyStatus.settled,
          businessAddress: 'MG Road, Bengaluru',
          stateCode: '29', // Karnataka -> inter-state with Maharashtra (27)
          taxId: '29AABCU9603R1ZM',
        ),
      );

      final quickBillDs = QuickBillLocalDataSource(
        database: db,
        accountDataSource: accountDs,
        sharedPreferences: prefs,
      );
      final draft = QuickBillDraft(
        invoiceNumber: 'INV-2526-0001',
        date: DateTime(2025, 10, 10),
        customer: const CustomerSelectionModel(
          id: 'party_ka',
          name: 'Bengaluru Tech',
          description: 'MG Road, Bengaluru',
          isWalkIn: false,
        ),
        products: const [
          BillProductItemModel(
            id: 'p_hsn',
            name: 'Laptop Charger',
            quantity: 1,
            unitPrice: 1180.0,
            unit: 'pcs',
            hsnSac: '850440',
            gstRate: 18.0,
          ),
        ],
        paymentMethod: PaymentMethodType.upi,
        gstPercentage: 18.0,
        taxPricingMode: 'inclusive',
      );

      await quickBillDs.saveBill(draft);
      final savedNumber = quickBillDs.getLastCompletedSale().invoiceNumber;

      final previewDs = InvoicePreviewLocalDataSource(
        database: db,
        accountDataSource: accountDs,
        sharedPreferences: prefs,
      );
      final inv = await previewDs.getInvoiceDetail(savedNumber);

      expect(inv.currency, 'INR');
      expect(inv.taxPricingMode, 'inclusive');
      expect(inv.items.first.hsnSac, '850440');
      expect(inv.items.first.gstRate, 18.0);
      expect(inv.subtotal, 1000.0);
      expect(inv.gstAmount, 180.0);
      expect(inv.total, 1180.0);
      expect(inv.igstAmount, 180.0);
      expect(inv.cgstAmount, 0.0);
      expect(inv.sgstAmount, 0.0);
    });

    test('US business custom sales tax rate persists into USD invoice', () async {
      final prefsDs = PreferencesLocalDataSourceImpl(prefs);
      await prefsDs.savePreferences(
        const OnboardingPreferences(
          country: 'United States',
          state: 'California',
          city: 'San Jose',
          taxRegistration: 'Sales Tax Registered',
          taxId: '12-3456789',
          taxPricingMode: 'exclusive',
          customTaxRate: 8.25,
          isOnboardingCompleted: true,
        ),
      );

      final accountDs = AccountLocalDataSource(
        sharedPreferences: prefs,
        preferencesDataSource: prefsDs,
      );
      final quickBillDs = QuickBillLocalDataSource(
        database: db,
        accountDataSource: accountDs,
        sharedPreferences: prefs,
      );

      final loadedDraft = await quickBillDs.getDraftBill();
      expect(loadedDraft.currency, 'USD');
      expect(loadedDraft.countryCode, 'US');
      expect(loadedDraft.gstPercentage, 8.25);

      await quickBillDs.saveBill(
        QuickBillDraft(
          invoiceNumber: 'INV-US-0001',
          date: DateTime(2026, 1, 15),
          customer: const CustomerSelectionModel(
            id: 'cust_walkin',
            name: 'Walk-in Customer',
            description: 'Cash sale',
            isWalkIn: true,
          ),
          products: const [
            BillProductItemModel(
              id: 'item_us_1',
              name: 'USB-C Hub',
              quantity: 1,
              unitPrice: 100.0,
            ),
          ],
          paymentMethod: PaymentMethodType.cash,
          gstPercentage: 8.25,
        ),
      );

      final previewDs = InvoicePreviewLocalDataSource(
        database: db,
        accountDataSource: accountDs,
        sharedPreferences: prefs,
      );
      final inv = await previewDs.getInvoiceDetail('');
      expect(inv.currency, 'USD');
      expect(inv.taxLabel, 'Sales Tax');
      expect(inv.gstPercentage, 8.25);
      expect(inv.gstAmount, 8.25);
      expect(inv.total, 108.25);
      expect(inv.cgstAmount, 0.0);
      expect(inv.igstAmount, 0.0);
    });
  });
}
