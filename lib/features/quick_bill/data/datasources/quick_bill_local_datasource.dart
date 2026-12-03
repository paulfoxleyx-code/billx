import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/tax/tax_calculator.dart';
import '../../../../core/tax/tax_rules_catalog.dart';
import '../../../../core/utils/invoice_number_formatter.dart';
import '../../../../core/utils/money.dart';
import '../../../account/data/datasources/account_mock_datasource.dart';
import '../../domain/entities/customer_selection.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../models/bill_product_item_model.dart';
import '../models/customer_selection_model.dart';
import '../models/quick_bill_draft_model.dart';
import 'quick_bill_mock_datasource.dart';

/// Durable Drift v2-backed [QuickBillDataSource].
///
/// Persists completed bills in a single SQLite transaction via
/// [AppDatabase.createBillTransaction] (invoice + line items + stock deduction +
/// stock movement audit + payment + party balance + atomic FY document series).
/// Active unsaved drafts remain in [SharedPreferences].
class QuickBillLocalDataSource implements QuickBillDataSource {
  static const String _keyDraft = 'billx_quick_bill_draft_v1';
  static const String _keyLastSale = 'billx_quick_bill_last_sale_v1';

  final AppDatabase database;
  final AccountDataSource accountDataSource;
  final SharedPreferences? sharedPreferences;

  QuickBillDraftModel _draft;
  QuickBillDraft? _lastCompletedSale;

  QuickBillLocalDataSource({
    required this.database,
    required this.accountDataSource,
    this.sharedPreferences,
  }) : _draft = _createInitialDraft(_fallbackPreviewNumber(DateTime.now())) {
    _hydrateSync();
  }

  static String _fallbackPreviewNumber(DateTime date) {
    final fy = InvoiceNumberFormatter.indiaFinancialYear(date);
    return InvoiceNumberFormatter.formatInvoiceNumber(
      series: 'INV',
      financialYear: fy,
      sequence: 1,
    );
  }

  static QuickBillDraftModel _createInitialDraft(String invoiceNumber) {
    return QuickBillDraftModel(
      invoiceNumber: invoiceNumber,
      date: DateTime.now(),
      customer: const CustomerSelectionModel(
        id: 'cust_walkin',
        name: 'Walk-in Customer',
        description: 'No party selected • Cash sale',
        isWalkIn: true,
      ),
      products: const [],
      paymentMethod: PaymentMethodType.cash,
      discount: 0.0,
      gstPercentage: 18.0,
    );
  }

  void _hydrateSync() {
    final prefs = sharedPreferences;
    if (prefs == null) return;

    final savedDraft = prefs.getString(_keyDraft);
    if (savedDraft != null && savedDraft.isNotEmpty) {
      try {
        _draft = QuickBillDraftModel.fromJson(
          jsonDecode(savedDraft) as Map<String, dynamic>,
        );
      } catch (_) {}
    }

    final savedLast = prefs.getString(_keyLastSale);
    if (savedLast != null && savedLast.isNotEmpty) {
      try {
        _lastCompletedSale = QuickBillDraftModel.fromJson(
          jsonDecode(savedLast) as Map<String, dynamic>,
        );
      } catch (_) {}
    }
  }

  Future<SharedPreferences?> _getPrefs() async {
    if (sharedPreferences != null) return sharedPreferences;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  Future<void> _persistDraft() async {
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await prefs.setString(_keyDraft, jsonEncode(_draft.toJson()));
  }

  Future<String> _previewNextInvoiceNumber(DateTime forDate) async {
    final fy = InvoiceNumberFormatter.indiaFinancialYear(forDate);
    final nextSeq = await database.previewNextSeriesNumber(
      series: 'INV',
      financialYear: fy,
    );
    return InvoiceNumberFormatter.formatInvoiceNumber(
      series: 'INV',
      financialYear: fy,
      sequence: nextSeq,
    );
  }

  Future<QuickBillDraftModel> _syncDraftTaxPreferences(
    QuickBillDraftModel draft,
    SharedPreferences? prefs,
  ) async {
    if (prefs == null) return draft;
    final country = prefs.getString('billx_pref_country') ?? 'India';
    final code = TaxRulesCatalog.normalizeCountryCode(country);
    final currency = TaxRulesCatalog.resolveCurrencyForCountry(code);
    final sellerState = prefs.getString('billx_pref_state');
    final pricingMode =
        prefs.getString('billx_pref_tax_pricing_mode') ?? 'exclusive';
    final customRate = prefs.getDouble('billx_pref_custom_tax_rate');

    double defaultRate = draft.gstPercentage;
    if (TaxRulesCatalog.isCustomRateCountry(code) && customRate != null) {
      defaultRate = customRate;
    } else if (draft.products.isEmpty) {
      final regime = TaxRulesCatalog.activeRegimeFor(
        countryCodeOrName: code,
        date: draft.date,
      );
      defaultRate = regime.defaultRate;
    }

    return QuickBillDraftModel(
      invoiceNumber: draft.invoiceNumber,
      date: draft.date,
      customer: CustomerSelectionModel(
        id: draft.customer.id,
        name: draft.customer.name,
        description: draft.customer.description,
        isWalkIn: draft.customer.isWalkIn,
      ),
      products: draft.products
          .map(
            (p) => p is BillProductItemModel
                ? p
                : BillProductItemModel(
                    id: p.id,
                    name: p.name,
                    quantity: p.quantity,
                    unitPrice: p.unitPrice,
                    isService: p.isService,
                    durationMinutes: p.durationMinutes,
                    unit: p.unit,
                    hsnSac: p.hsnSac,
                    gstRate: p.gstRate,
                  ),
          )
          .toList(),
      paymentMethod: draft.paymentMethod,
      discount: draft.discount,
      gstPercentage: defaultRate,
      taxPricingMode: pricingMode,
      sellerState: (sellerState != null && sellerState.trim().isNotEmpty)
          ? sellerState.trim()
          : draft.sellerState,
      placeOfSupply: draft.placeOfSupply,
      countryCode: code,
      currency: currency,
    );
  }

  @override
  Future<QuickBillDraftModel> getDraftBill() async {
    final prefs = await _getPrefs();
    bool hasPersistedDraft = false;
    if (prefs != null) {
      final savedDraft = prefs.getString(_keyDraft);
      if (savedDraft != null && savedDraft.isNotEmpty) {
        try {
          _draft = QuickBillDraftModel.fromJson(
            jsonDecode(savedDraft) as Map<String, dynamic>,
          );
          hasPersistedDraft = true;
        } catch (_) {}
      }
      final savedLast = prefs.getString(_keyLastSale);
      if (savedLast != null && savedLast.isNotEmpty) {
        try {
          _lastCompletedSale = QuickBillDraftModel.fromJson(
            jsonDecode(savedLast) as Map<String, dynamic>,
          );
        } catch (_) {}
      }
    }

    if (!hasPersistedDraft || _draft.products.isEmpty) {
      final nextNumber = await _previewNextInvoiceNumber(DateTime.now());
      if (_draft.invoiceNumber != nextNumber && _draft.products.isEmpty) {
        _draft = _createInitialDraft(nextNumber);
      }
    }
    _draft = await _syncDraftTaxPreferences(_draft, prefs);
    return _draft;
  }

  QuickBillDraftModel _cloneWith({
    String? invoiceNumber,
    DateTime? date,
    CustomerSelectionModel? customer,
    List<BillProductItemModel>? products,
    PaymentMethodType? paymentMethod,
    double? discount,
    double? gstPercentage,
    String? taxPricingMode,
    String? sellerState,
    String? placeOfSupply,
    String? countryCode,
    String? currency,
  }) {
    return QuickBillDraftModel(
      invoiceNumber: invoiceNumber ?? _draft.invoiceNumber,
      date: date ?? _draft.date,
      customer: customer ??
          CustomerSelectionModel(
            id: _draft.customer.id,
            name: _draft.customer.name,
            description: _draft.customer.description,
            isWalkIn: _draft.customer.isWalkIn,
          ),
      products: products ??
          _draft.products
              .map(
                (p) => p is BillProductItemModel
                    ? p
                    : BillProductItemModel(
                        id: p.id,
                        name: p.name,
                        quantity: p.quantity,
                        unitPrice: p.unitPrice,
                        isService: p.isService,
                        durationMinutes: p.durationMinutes,
                        unit: p.unit,
                        hsnSac: p.hsnSac,
                        gstRate: p.gstRate,
                      ),
              )
              .toList(),
      paymentMethod: paymentMethod ?? _draft.paymentMethod,
      discount: discount ?? _draft.discount,
      gstPercentage: gstPercentage ?? _draft.gstPercentage,
      taxPricingMode: taxPricingMode ?? _draft.taxPricingMode,
      sellerState: sellerState ?? _draft.sellerState,
      placeOfSupply: placeOfSupply ?? _draft.placeOfSupply,
      countryCode: countryCode ?? _draft.countryCode,
      currency: currency ?? _draft.currency,
    );
  }

  @override
  Future<QuickBillDraftModel> updatePaymentMethod(
    PaymentMethodType method,
  ) async {
    _draft = _cloneWith(paymentMethod: method);
    await _persistDraft();
    return _draft;
  }

  @override
  Future<QuickBillDraftModel> updateProductQuantity(
    String productId,
    int quantity, {
    String? name,
    double? unitPrice,
    bool? isService,
    int? durationMinutes,
    String? unit,
  }) async {
    final existingIndex = _draft.products.indexWhere((p) => p.id == productId);
    List<BillProductItemModel> updatedProducts;

    if (existingIndex != -1) {
      if (quantity <= 0) {
        updatedProducts = _draft.products
            .where((p) => p.id != productId)
            .map(
              (p) => p is BillProductItemModel
                  ? p
                  : BillProductItemModel(
                      id: p.id,
                      name: p.name,
                      quantity: p.quantity,
                      unitPrice: p.unitPrice,
                      isService: p.isService,
                      durationMinutes: p.durationMinutes,
                      unit: p.unit,
                      hsnSac: p.hsnSac,
                      gstRate: p.gstRate,
                    ),
            )
            .toList();
      } else {
        final productRow = await database.getProductById(productId);
        updatedProducts = _draft.products.map((p) {
          if (p.id == productId) {
            return BillProductItemModel(
              id: p.id,
              name: name ?? p.name,
              quantity: quantity,
              unitPrice: unitPrice ?? p.unitPrice,
              isService: isService ?? p.isService,
              durationMinutes: durationMinutes ?? p.durationMinutes,
              unit: unit ?? p.unit,
              hsnSac: p.hsnSac ?? productRow?.hsnSac,
              gstRate: p.gstRate ?? productRow?.gstRate,
            );
          }
          return p is BillProductItemModel
              ? p
              : BillProductItemModel(
                  id: p.id,
                  name: p.name,
                  quantity: p.quantity,
                  unitPrice: p.unitPrice,
                  isService: p.isService,
                  durationMinutes: p.durationMinutes,
                  unit: p.unit,
                  hsnSac: p.hsnSac,
                  gstRate: p.gstRate,
                );
        }).toList();
      }
    } else if (quantity > 0) {
      final productRow = await database.getProductById(productId);
      updatedProducts = [
        ..._draft.products.map(
          (p) => p is BillProductItemModel
              ? p
              : BillProductItemModel(
                  id: p.id,
                  name: p.name,
                  quantity: p.quantity,
                  unitPrice: p.unitPrice,
                  isService: p.isService,
                  durationMinutes: p.durationMinutes,
                  unit: p.unit,
                  hsnSac: p.hsnSac,
                  gstRate: p.gstRate,
                ),
        ),
        BillProductItemModel(
          id: productId,
          name: name ?? productRow?.name ?? 'Item',
          quantity: quantity,
          unitPrice: unitPrice ??
              (productRow != null
                  ? Money.fromMinor(productRow.priceMinor).majorUnits
                  : 0.0),
          isService: isService ?? productRow?.isService ?? false,
          durationMinutes: durationMinutes ?? productRow?.durationMinutes,
          unit: unit ?? productRow?.unit ?? 'pcs',
          hsnSac: productRow?.hsnSac,
          gstRate: productRow?.gstRate,
        ),
      ];
    } else {
      updatedProducts = _cloneWith().products.cast<BillProductItemModel>();
    }

    _draft = _cloneWith(products: updatedProducts);
    await _persistDraft();
    return _draft;
  }

  @override
  Future<QuickBillDraftModel> updateCustomer(CustomerSelection customer) async {
    String? placeOfSupply;
    if (!customer.isWalkIn && customer.id.trim().isNotEmpty) {
      final partyRow = await database.getPartyById(customer.id.trim());
      if (partyRow != null) {
        final stateToken = partyRow.stateCode?.trim();
        placeOfSupply = (stateToken != null && stateToken.isNotEmpty)
            ? stateToken
            : partyRow.businessAddress;
      }
    }
    _draft = _cloneWith(
      customer: CustomerSelectionModel(
        id: customer.id,
        name: customer.name,
        description: customer.description,
        isWalkIn: customer.isWalkIn,
      ),
      placeOfSupply: placeOfSupply ?? '',
    );
    await _persistDraft();
    return _draft;
  }

  @override
  Future<QuickBillDraftModel> updateDiscount(double discount) async {
    _draft = _cloneWith(discount: discount);
    await _persistDraft();
    return _draft;
  }

  @override
  QuickBillDraft getLastCompletedSale() {
    return _lastCompletedSale ?? _draft;
  }

  @override
  Future<QuickBillDraftModel> setDraft(QuickBillDraft draft) async {
    _draft = _toModel(draft);
    await _persistDraft();
    return _draft;
  }

  QuickBillDraftModel _toModel(QuickBillDraft draft) {
    return QuickBillDraftModel(
      invoiceNumber: draft.invoiceNumber,
      date: draft.date,
      customer: CustomerSelectionModel(
        id: draft.customer.id,
        name: draft.customer.name,
        description: draft.customer.description,
        isWalkIn: draft.customer.isWalkIn,
      ),
      products: draft.products
          .map(
            (p) => BillProductItemModel(
              id: p.id,
              name: p.name,
              quantity: p.quantity,
              unitPrice: p.unitPrice,
              isService: p.isService,
              durationMinutes: p.durationMinutes,
              unit: p.unit,
              hsnSac: p.hsnSac,
              gstRate: p.gstRate,
            ),
          )
          .toList(),
      paymentMethod: draft.paymentMethod,
      discount: draft.discount,
      gstPercentage: draft.gstPercentage,
      taxPricingMode: draft.taxPricingMode,
      sellerState: draft.sellerState,
      placeOfSupply: draft.placeOfSupply,
      countryCode: draft.countryCode,
      currency: draft.currency,
    );
  }

  @override
  Future<void> saveBill(QuickBillDraft bill) async {
    final profile = await accountDataSource.getUserProfile();
    final prefs = await _getPrefs();
    final partyId = bill.customer.isWalkIn ? null : bill.customer.id;
    final partyRow =
        partyId != null ? await database.getPartyById(partyId) : null;

    final prefCountry = prefs?.getString('billx_pref_country');
    final countrySource = (prefCountry != null && prefCountry.trim().isNotEmpty)
        ? prefCountry
        : bill.countryCode;
    final countryCode = TaxRulesCatalog.normalizeCountryCode(countrySource);
    final resolvedCurrency = bill.currency.trim().isNotEmpty &&
            (prefCountry == null || prefCountry.trim().isEmpty)
        ? bill.currency.toUpperCase()
        : TaxRulesCatalog.resolveCurrencyForCountry(countryCode);

    final prefState = prefs?.getString('billx_pref_state');
    final sellerState = (bill.sellerState != null && bill.sellerState!.trim().isNotEmpty)
        ? bill.sellerState!.trim()
        : (prefState ?? '');
    final placeOfSupply =
        (bill.placeOfSupply != null && bill.placeOfSupply!.trim().isNotEmpty)
            ? bill.placeOfSupply!.trim()
            : (partyRow?.stateCode ?? partyRow?.businessAddress);

    final taxReg = prefs?.getString('billx_pref_tax_registration') ?? 'Registered';
    final regLower = taxReg.toLowerCase();
    final taxRegistered = !regLower.contains('unregistered') &&
        !regLower.contains('exempt') &&
        !regLower.contains('not registered') &&
        !regLower.contains('no tax');

    final prefPricingMode = prefs?.getString('billx_pref_tax_pricing_mode');
    final pricingMode = TaxPricingMode.fromStorage(
      bill.taxPricingMode != 'exclusive'
          ? bill.taxPricingMode
          : (prefPricingMode ?? bill.taxPricingMode),
    );

    final customRate = prefs?.getDouble('billx_pref_custom_tax_rate');

    final taxInputs = <TaxLineInput>[];
    final catalogProducts = <ProductEntry?>[];
    for (final p in bill.products) {
      final catalogProduct =
          p.id.trim().isNotEmpty ? await database.getProductById(p.id.trim()) : null;
      catalogProducts.add(catalogProduct);
      final double effectiveRate = p.gstRate ??
          ((TaxRulesCatalog.isCustomRateCountry(countryCode) &&
                  customRate != null &&
                  bill.gstPercentage == 18.0)
              ? customRate
              : bill.gstPercentage);
      taxInputs.add(
        TaxLineInput(
          description: p.name,
          hsnSac: p.hsnSac ?? catalogProduct?.hsnSac,
          quantity: p.quantity,
          unitPriceMinor:
              Money.fromMajor(p.unitPrice, currency: resolvedCurrency)
                  .minorUnits,
          taxRatePercent: effectiveRate,
        ),
      );
    }

    final discountMinor =
        Money.fromMajor(bill.discount, currency: resolvedCurrency).minorUnits;
    final breakdown = TaxCalculator.calculate(
      countryCodeOrName: countryCode,
      lines: taxInputs,
      pricingMode: pricingMode,
      discountMinor: discountMinor,
      sellerState: sellerState,
      placeOfSupplyState: placeOfSupply,
      taxRegistered: taxRegistered,
    );

    final List<BillLineInput> lineInputs = [];
    for (var i = 0; i < bill.products.length; i++) {
      final p = bill.products[i];
      final lineTax = breakdown.lines[i];
      final catalogProduct = catalogProducts[i];
      lineInputs.add(
        BillLineInput(
          productId: p.id,
          description: p.name,
          unit: p.unit ?? 'pcs',
          hsnSac: lineTax.hsnSac ?? catalogProduct?.hsnSac,
          quantity: p.quantity,
          isService: p.isService,
          unitPriceMinor: lineTax.unitPriceMinor,
          discountMinor: lineTax.discountMinor,
          gstRate: lineTax.taxRatePercent,
          taxAmountMinor: lineTax.taxMinor,
          lineTotalMinor: lineTax.lineTotalMinor,
        ),
      );
    }

    final isCredit = bill.paymentMethod == PaymentMethodType.credit;
    final amountPaidMinor = isCredit ? 0 : breakdown.grandTotalMinor;
    final dueDate = isCredit ? bill.date.add(const Duration(days: 30)) : null;

    final savedInvoice = await database.createBillTransaction(
      CreateBillRequest(
        series: 'INV',
        useAtomicSeriesNumber: true,
        partyId: partyRow?.id,
        clientName: bill.customer.name.trim().isEmpty
            ? 'Walk-in Customer'
            : bill.customer.name.trim(),
        invoiceDate: bill.date,
        dueDate: dueDate,
        subtotalMinor: breakdown.subtotalMinor,
        discountTotalMinor: breakdown.discountMinor,
        taxTotalMinor: breakdown.taxTotalMinor,
        totalMinor: breakdown.grandTotalMinor,
        amountPaidMinor: amountPaidMinor,
        currency: breakdown.currency,
        paymentMethod: bill.paymentMethod.name.toUpperCase(),
        notes: 'Thank you for your business.',
        businessNameSnapshot:
            profile.storeName.isNotEmpty ? profile.storeName : 'Your Store',
        businessTaxIdSnapshot: profile.gstin,
        businessAddressSnapshot:
            profile.address.trim().isNotEmpty ? profile.address : sellerState,
        businessPhoneSnapshot: profile.phoneNumber,
        customerNameSnapshot: bill.customer.name.trim().isNotEmpty
            ? bill.customer.name.trim()
            : 'Walk-in Customer',
        customerPhoneSnapshot: partyRow?.phoneNumber ?? '',
        customerAddressSnapshot:
            partyRow?.businessAddress ?? bill.customer.description,
        customerTaxIdSnapshot: partyRow?.taxId ?? '',
        items: lineInputs,
      ),
    );

    final completed = QuickBillDraftModel(
      invoiceNumber: savedInvoice.invoiceNumber,
      date: bill.date,
      customer: _toModel(bill).customer,
      products: _toModel(bill).products,
      paymentMethod: bill.paymentMethod,
      discount: bill.discount,
      gstPercentage: bill.gstPercentage,
      taxPricingMode: pricingMode.name,
      sellerState: sellerState,
      placeOfSupply: placeOfSupply,
      countryCode: countryCode,
      currency: breakdown.currency,
    );
    _lastCompletedSale = completed;

    if (prefs != null) {
      await prefs.setString(_keyLastSale, jsonEncode(completed.toJson()));
    }

    final nextPreview = await _previewNextInvoiceNumber(DateTime.now());
    resetDraft(invoiceNumber: nextPreview);
    await _persistDraft();
  }

  @override
  QuickBillDraftModel resetDraft({
    List<BillProductItemModel>? products,
    String? invoiceNumber,
  }) {
    _draft = QuickBillDraftModel(
      invoiceNumber: invoiceNumber ?? _draft.invoiceNumber,
      date: DateTime.now(),
      customer: const CustomerSelectionModel(
        id: 'cust_walkin',
        name: 'Walk-in Customer',
        description: 'No party selected • Cash sale',
        isWalkIn: true,
      ),
      products: products ?? const [],
      paymentMethod: PaymentMethodType.cash,
      discount: 0.0,
      gstPercentage: 18.0,
    );
    return _draft;
  }
}
