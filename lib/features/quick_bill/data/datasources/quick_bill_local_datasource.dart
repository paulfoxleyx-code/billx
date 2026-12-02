import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../account/data/datasources/account_mock_datasource.dart';
import '../../../invoice_preview/data/models/business_entity_model.dart';
import '../../../invoice_preview/data/models/client_address_model.dart';
import '../../../invoice_preview/data/models/invoice_detail_model.dart';
import '../../../invoice_preview/data/models/invoice_line_item_model.dart';
import '../../domain/entities/customer_selection.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../models/bill_product_item_model.dart';
import '../models/customer_selection_model.dart';
import '../models/quick_bill_draft_model.dart';
import 'quick_bill_mock_datasource.dart';

/// Durable local [QuickBillDataSource] backed by [AppDatabase] and [SharedPreferences].
///
/// Persists the active POS draft, last completed sale, sequential invoice number,
/// completed invoice header in Drift `Invoices`, stock quantity deduction in Drift
/// `Products`, and rich line-item snapshot for [InvoicePreviewLocalDataSource].
class QuickBillLocalDataSource implements QuickBillDataSource {
  static const String _keyDraft = 'billx_quick_bill_draft_v1';
  static const String _keyLastSale = 'billx_quick_bill_last_sale_v1';
  static const String _keyNextInvoiceNum = 'billx_quick_bill_next_invoice_num_v1';
  static const String keyInvoiceDetailsMap = 'billx_invoice_details_map_v1';

  final AppDatabase database;
  final AccountDataSource accountDataSource;
  final SharedPreferences? sharedPreferences;

  QuickBillDraftModel _draft;
  QuickBillDraft? _lastCompletedSale;

  QuickBillLocalDataSource({
    required this.database,
    required this.accountDataSource,
    this.sharedPreferences,
  }) : _draft = _createInitialDraft('INV-2026-049') {
    _hydrateSync();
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
    } else {
      final savedNum = prefs.getString(_keyNextInvoiceNum);
      if (savedNum != null && savedNum.isNotEmpty) {
        _draft = _createInitialDraft(savedNum);
      }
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
    await prefs.setString(_keyNextInvoiceNum, _draft.invoiceNumber);
  }

  @override
  Future<QuickBillDraftModel> getDraftBill() async {
    final prefs = await _getPrefs();
    if (prefs != null) {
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
    return _draft;
  }

  @override
  Future<QuickBillDraftModel> updatePaymentMethod(PaymentMethodType method) async {
    _draft = QuickBillDraftModel(
      invoiceNumber: _draft.invoiceNumber,
      date: _draft.date,
      customer: CustomerSelectionModel(
        id: _draft.customer.id,
        name: _draft.customer.name,
        description: _draft.customer.description,
        isWalkIn: _draft.customer.isWalkIn,
      ),
      products: _draft.products
          .map((p) => p is BillProductItemModel
              ? p
              : BillProductItemModel(
                  id: p.id,
                  name: p.name,
                  quantity: p.quantity,
                  unitPrice: p.unitPrice,
                  isService: p.isService,
                  durationMinutes: p.durationMinutes,
                  unit: p.unit,
                ))
          .toList(),
      paymentMethod: method,
      discount: _draft.discount,
      gstPercentage: _draft.gstPercentage,
    );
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
            .map((p) => p is BillProductItemModel
                ? p
                : BillProductItemModel(
                    id: p.id,
                    name: p.name,
                    quantity: p.quantity,
                    unitPrice: p.unitPrice,
                    isService: p.isService,
                    durationMinutes: p.durationMinutes,
                    unit: p.unit,
                  ))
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
    } else {
      updatedProducts = _draft.products
          .map((p) => p is BillProductItemModel
              ? p
              : BillProductItemModel(
                  id: p.id,
                  name: p.name,
                  quantity: p.quantity,
                  unitPrice: p.unitPrice,
                  isService: p.isService,
                  durationMinutes: p.durationMinutes,
                  unit: p.unit,
                ))
          .toList();
      if (quantity > 0) {
        updatedProducts.add(
          BillProductItemModel(
            id: productId,
            name: name ?? 'Item $productId',
            quantity: quantity,
            unitPrice: unitPrice ?? 0.0,
            isService: isService ?? false,
            durationMinutes: durationMinutes,
            unit: unit,
          ),
        );
      }
    }

    _draft = QuickBillDraftModel(
      invoiceNumber: _draft.invoiceNumber,
      date: _draft.date,
      customer: CustomerSelectionModel(
        id: _draft.customer.id,
        name: _draft.customer.name,
        description: _draft.customer.description,
        isWalkIn: _draft.customer.isWalkIn,
      ),
      products: updatedProducts,
      paymentMethod: _draft.paymentMethod,
      discount: _draft.discount,
      gstPercentage: _draft.gstPercentage,
    );
    await _persistDraft();
    return _draft;
  }

  @override
  Future<QuickBillDraftModel> updateCustomer(CustomerSelection customer) async {
    _draft = QuickBillDraftModel(
      invoiceNumber: _draft.invoiceNumber,
      date: _draft.date,
      customer: CustomerSelectionModel(
        id: customer.id,
        name: customer.name,
        description: customer.description,
        isWalkIn: customer.isWalkIn,
      ),
      products: _draft.products
          .map((p) => p is BillProductItemModel
              ? p
              : BillProductItemModel(
                  id: p.id,
                  name: p.name,
                  quantity: p.quantity,
                  unitPrice: p.unitPrice,
                  isService: p.isService,
                  durationMinutes: p.durationMinutes,
                  unit: p.unit,
                ))
          .toList(),
      paymentMethod: _draft.paymentMethod,
      discount: _draft.discount,
      gstPercentage: _draft.gstPercentage,
    );
    await _persistDraft();
    return _draft;
  }

  @override
  Future<QuickBillDraftModel> updateDiscount(double discount) async {
    _draft = QuickBillDraftModel(
      invoiceNumber: _draft.invoiceNumber,
      date: _draft.date,
      customer: CustomerSelectionModel(
        id: _draft.customer.id,
        name: _draft.customer.name,
        description: _draft.customer.description,
        isWalkIn: _draft.customer.isWalkIn,
      ),
      products: _draft.products
          .map((p) => p is BillProductItemModel
              ? p
              : BillProductItemModel(
                  id: p.id,
                  name: p.name,
                  quantity: p.quantity,
                  unitPrice: p.unitPrice,
                  isService: p.isService,
                  durationMinutes: p.durationMinutes,
                  unit: p.unit,
                ))
          .toList(),
      paymentMethod: _draft.paymentMethod,
      discount: discount,
      gstPercentage: _draft.gstPercentage,
    );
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

  String _generateNextInvoiceNumber(String currentNumber) {
    final match = RegExp(r'^(.*?)(\d+)$').firstMatch(currentNumber);
    if (match != null) {
      final prefix = match.group(1)!;
      final numStr = match.group(2)!;
      final nextNum = int.parse(numStr) + 1;
      return '$prefix${nextNum.toString().padLeft(numStr.length, '0')}';
    }
    return 'INV-${DateTime.now().year}-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';
  }

  @override
  Future<void> saveBill(QuickBillDraft bill) async {
    final billModel = _toModel(bill);
    _lastCompletedSale = billModel;

    final isCredit = bill.paymentMethod == PaymentMethodType.credit;
    final statusStr = isCredit ? 'pending' : 'paid';
    final displayInvoiceNo = bill.invoiceNumber.startsWith('#')
        ? bill.invoiceNumber
        : bill.invoiceNumber;

    await database.transaction(() async {
      await database.insertInvoice(
        InvoicesCompanion(
          id: drift.Value(bill.invoiceNumber),
          clientName: drift.Value(
            bill.customer.name.trim().isEmpty
                ? 'Walk-in Customer'
                : bill.customer.name.trim(),
          ),
          invoiceNumber: drift.Value(displayInvoiceNo),
          invoiceDate: drift.Value(bill.date),
          amount: drift.Value(bill.grandTotal),
          status: drift.Value(statusStr),
        ),
      );

      for (final item in bill.products) {
        if (item.isService) continue;
        final existing = await database.getProductById(item.id);
        if (existing != null) {
          final updatedQty =
              (existing.stockQuantity - item.quantity).clamp(0, 9999999);
          await database.updateProduct(
            existing.copyWith(stockQuantity: updatedQty),
          );
        }
      }
    });

    final prefs = await _getPrefs();
    if (prefs != null) {
      await prefs.setString(_keyLastSale, jsonEncode(billModel.toJson()));

      // Persist rich invoice preview snapshot so preview renders actual items & issuer
      final profile = await accountDataSource.getUserProfile();
      final detailModel = InvoiceDetailModel(
        invoiceNumber: bill.invoiceNumber,
        issuer: BusinessEntityModel(
          name: profile.storeName.isNotEmpty ? profile.storeName : 'Your Store',
          initials: profile.initials.isNotEmpty ? profile.initials : 'YS',
          gstin: profile.gstin,
          address: profile.address,
        ),
        client: ClientAddressModel(
          clientName: bill.customer.name.trim().isEmpty
              ? 'Walk-in Customer'
              : bill.customer.name.trim(),
          address: bill.customer.description,
          invoiceDate: bill.date,
        ),
        items: bill.products
            .map(
              (p) => InvoiceLineItemModel(
                name: p.name,
                quantity: p.quantity,
                rate: p.unitPrice,
                amount: p.lineTotal,
              ),
            )
            .toList(),
        subtotal: bill.subtotal,
        discount: bill.discount,
        gstPercentage: bill.gstPercentage,
        gstAmount: bill.gstAmount,
        total: bill.grandTotal,
        isPaid: !isCredit,
        paymentMethod: bill.paymentMethod.name.toUpperCase(),
        paymentDate: bill.date,
        note: 'Thank you for your business.',
      );

      Map<String, dynamic> detailsMap = {};
      final existingDetailsRaw = prefs.getString(keyInvoiceDetailsMap);
      if (existingDetailsRaw != null && existingDetailsRaw.isNotEmpty) {
        try {
          detailsMap = jsonDecode(existingDetailsRaw) as Map<String, dynamic>;
        } catch (_) {}
      }
      final normalizedKey = bill.invoiceNumber.replaceFirst(RegExp(r'^#'), '');
      detailsMap[normalizedKey] = detailModel.toJson();
      await prefs.setString(keyInvoiceDetailsMap, jsonEncode(detailsMap));
    }

    final nextNumber = _generateNextInvoiceNumber(bill.invoiceNumber);
    resetDraft(invoiceNumber: nextNumber);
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
