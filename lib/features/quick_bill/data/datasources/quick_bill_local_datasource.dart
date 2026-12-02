import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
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
                      ),
              )
              .toList(),
      paymentMethod: paymentMethod ?? _draft.paymentMethod,
      discount: discount ?? _draft.discount,
      gstPercentage: gstPercentage ?? _draft.gstPercentage,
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
                    ),
            )
            .toList();
      } else {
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
                );
        }).toList();
      }
    } else if (quantity > 0) {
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
                ),
        ),
        BillProductItemModel(
          id: productId,
          name: name ?? 'Item',
          quantity: quantity,
          unitPrice: unitPrice ?? 0.0,
          isService: isService ?? false,
          durationMinutes: durationMinutes,
          unit: unit ?? 'pcs',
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
    _draft = _cloneWith(
      customer: CustomerSelectionModel(
        id: customer.id,
        name: customer.name,
        description: customer.description,
        isWalkIn: customer.isWalkIn,
      ),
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
            ),
          )
          .toList(),
      paymentMethod: draft.paymentMethod,
      discount: draft.discount,
      gstPercentage: draft.gstPercentage,
    );
  }

  @override
  Future<void> saveBill(QuickBillDraft bill) async {
    final profile = await accountDataSource.getUserProfile();
    final partyId = bill.customer.isWalkIn ? null : bill.customer.id;
    final partyRow =
        partyId != null ? await database.getPartyById(partyId) : null;

    int subtotalMinor = 0;
    final List<BillLineInput> lineInputs = [];
    for (final p in bill.products) {
      final unitMoney = Money.fromMajor(p.unitPrice);
      final lineMoney = unitMoney.multiply(p.quantity);
      subtotalMinor += lineMoney.minorUnits;
      lineInputs.add(
        BillLineInput(
          productId: p.id,
          description: p.name,
          unit: p.unit ?? 'pcs',
          quantity: p.quantity,
          isService: p.isService,
          unitPriceMinor: unitMoney.minorUnits,
          gstRate: bill.gstPercentage,
          lineTotalMinor: lineMoney.minorUnits,
        ),
      );
    }

    final discountMinor = Money.fromMajor(bill.discount)
        .minorUnits
        .clamp(0, subtotalMinor);
    final taxableMinor = subtotalMinor - discountMinor;
    final taxTotalMinor =
        Money.fromMinor(taxableMinor).percentage(bill.gstPercentage).minorUnits;
    final totalMinor = taxableMinor + taxTotalMinor;

    final isCredit = bill.paymentMethod == PaymentMethodType.credit;
    final amountPaidMinor = isCredit ? 0 : totalMinor;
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
        subtotalMinor: subtotalMinor,
        discountTotalMinor: discountMinor,
        taxTotalMinor: taxTotalMinor,
        totalMinor: totalMinor,
        amountPaidMinor: amountPaidMinor,
        currency: 'INR',
        paymentMethod: bill.paymentMethod.name.toUpperCase(),
        notes: 'Thank you for your business.',
        businessNameSnapshot:
            profile.storeName.isNotEmpty ? profile.storeName : 'Your Store',
        businessTaxIdSnapshot: profile.gstin,
        businessAddressSnapshot: profile.address,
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
    );
    _lastCompletedSale = completed;

    final prefs = await _getPrefs();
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
