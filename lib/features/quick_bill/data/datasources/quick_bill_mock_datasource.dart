import '../../../../core/config/feature_flags.dart';
import '../../../../core/utils/quantity_formatter.dart';

import '../../domain/entities/customer_selection.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../models/bill_product_item_model.dart';
import '../models/customer_selection_model.dart';
import '../models/quick_bill_draft_model.dart';

abstract class QuickBillDataSource {
  Future<QuickBillDraftModel> getDraftBill();
  Future<QuickBillDraftModel> updatePaymentMethod(PaymentMethodType method);
  Future<QuickBillDraftModel> updateProductQuantity(
    String productId,
    int quantity, {
    int? quantityMilli,
    String? name,
    double? unitPrice,
    bool? isService,
    int? durationMinutes,
    String? unit,
  });
  Future<QuickBillDraftModel> updateCustomer(CustomerSelection customer);
  Future<QuickBillDraftModel> updateDiscount(double discount);
  Future<void> saveBill(QuickBillDraft bill);
  QuickBillDraft getLastCompletedSale();
  Future<QuickBillDraftModel> setDraft(QuickBillDraft draft);
  QuickBillDraftModel resetDraft({
    List<BillProductItemModel>? products,
    String? invoiceNumber,
  });
}

class QuickBillMockDataSource implements QuickBillDataSource {
  static bool _enableDemoLastSale = false;

  /// Controls whether demo last sale is returned if none has occurred.
  /// Only active in debug/test builds; always false in release builds.
  static bool get enableDemoLastSale =>
      !FeatureFlags.isReleaseBuild &&
      (_enableDemoLastSale || FeatureFlags.enableDemoData);
  static set enableDemoLastSale(bool value) {
    if (FeatureFlags.isReleaseBuild) return;
    _enableDemoLastSale = value;
  }

  static final QuickBillDraft defaultLastSale = QuickBillDraftModel(
    invoiceNumber: '#048',
    date: DateTime(2026, 9, 17, 11, 42),
    customer: const CustomerSelectionModel(
      id: 'cust_001',
      name: 'Kavya Traders',
      description: 'Market Road, Irinjalakuda • GSTIN: 32ABCDE1234F1Z5',
      isWalkIn: false,
    ),
    products: const [
      BillProductItemModel(
        id: 'prod_a4_paper',
        name: 'A4 Copier Paper',
        quantity: 5,
        unitPrice: 400.0,
        unit: 'pack',
      ),
      BillProductItemModel(
        id: 'prod_pens',
        name: 'Ballpoint Pens',
        quantity: 10,
        unitPrice: 100.0,
        unit: 'box',
      ),
    ],
    paymentMethod: PaymentMethodType.upi,
    discount: 0.0,
    gstPercentage: 18.0,
  );

  QuickBillDraft? _lastCompletedSale;

  QuickBillDraftModel _draft = QuickBillDraftModel(
    invoiceNumber: 'INV-2026-049',
    date: DateTime(2026, 9, 17),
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

  @override
  Future<QuickBillDraftModel> getDraftBill() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _draft;
  }

  @override
  Future<QuickBillDraftModel> updatePaymentMethod(PaymentMethodType method) async {
    _draft = QuickBillDraftModel(
      invoiceNumber: _draft.invoiceNumber,
      date: _draft.date,
      customer: _draft.customer,
      products: _draft.products,
      paymentMethod: method,
      discount: _draft.discount,
      gstPercentage: _draft.gstPercentage,
    );
    return _draft;
  }

  @override
  Future<QuickBillDraftModel> updateProductQuantity(
    String productId,
    int quantity, {
    int? quantityMilli,
    String? name,
    double? unitPrice,
    bool? isService,
    int? durationMinutes,
    String? unit,
  }) async {
    final effectiveMilli =
        quantityMilli ?? (quantity * QuantityFormatter.scale);
    final resolvedQty = QuantityFormatter.toLegacyInt(
      effectiveMilli,
      minimumOneIfPositive: true,
    );
    final existingIndex = _draft.products.indexWhere((p) => p.id == productId);
    List<BillProductItemModel> updatedProducts;

    if (existingIndex != -1) {
      if (effectiveMilli <= 0) {
        updatedProducts = _draft.products
            .where((p) => p.id != productId)
            .map((p) => p as BillProductItemModel)
            .toList();
      } else {
        updatedProducts = _draft.products.map((p) {
          if (p.id == productId) {
            return BillProductItemModel(
              id: p.id,
              name: name ?? p.name,
              quantity: resolvedQty,
              quantityMilli: effectiveMilli,
              unitPrice: unitPrice ?? p.unitPrice,
              isService: isService ?? p.isService,
              durationMinutes: durationMinutes ?? p.durationMinutes,
              unit: unit ?? p.unit,
              hsnSac: p.hsnSac,
              gstRate: p.gstRate,
            );
          }
          return p as BillProductItemModel;
        }).toList();
      }
    } else {
      updatedProducts = List<BillProductItemModel>.from(_draft.products);
      if (effectiveMilli > 0) {
        updatedProducts.add(
          BillProductItemModel(
            id: productId,
            name: name ?? 'Item $productId',
            quantity: resolvedQty,
            quantityMilli: effectiveMilli,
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
      customer: _draft.customer,
      products: updatedProducts,
      paymentMethod: _draft.paymentMethod,
      discount: _draft.discount,
      gstPercentage: _draft.gstPercentage,
    );
    return _draft;
  }

  @override
  Future<QuickBillDraftModel> updateCustomer(CustomerSelection customer) async {
    _draft = QuickBillDraftModel(
      invoiceNumber: _draft.invoiceNumber,
      date: _draft.date,
      customer: customer,
      products: _draft.products,
      paymentMethod: _draft.paymentMethod,
      discount: _draft.discount,
      gstPercentage: _draft.gstPercentage,
    );
    return _draft;
  }

  @override
  Future<QuickBillDraftModel> updateDiscount(double discount) async {
    _draft = QuickBillDraftModel(
      invoiceNumber: _draft.invoiceNumber,
      date: _draft.date,
      customer: _draft.customer,
      products: _draft.products,
      paymentMethod: _draft.paymentMethod,
      discount: discount,
      gstPercentage: _draft.gstPercentage,
    );
    return _draft;
  }

  @override
  QuickBillDraft getLastCompletedSale() {
    return _lastCompletedSale ?? (enableDemoLastSale ? defaultLastSale : _draft);
  }

  @override
  Future<QuickBillDraftModel> setDraft(QuickBillDraft draft) async {
    _draft = QuickBillDraftModel(
      invoiceNumber: draft.invoiceNumber,
      date: draft.date,
      customer: CustomerSelectionModel(
        id: draft.customer.id,
        name: draft.customer.name,
        description: draft.customer.description,
        isWalkIn: draft.customer.isWalkIn,
      ),
      products: draft.products
          .map((p) => BillProductItemModel(
                id: p.id,
                name: p.name,
                quantity: p.quantity,
                quantityMilli: p.quantityMilli,
                unitPrice: p.unitPrice,
                isService: p.isService,
                durationMinutes: p.durationMinutes,
                unit: p.unit,
                hsnSac: p.hsnSac,
                gstRate: p.gstRate,
              ))
          .toList(),
      paymentMethod: draft.paymentMethod,
      discount: draft.discount,
      gstPercentage: draft.gstPercentage,
    );
    return _draft;
  }

  String _generateNextInvoiceNumber(String currentNumber) {
    final match = RegExp(r'^(.*?)(\d+)$').firstMatch(currentNumber);
    if (match != null) {
      final prefix = match.group(1)!;
      final numStr = match.group(2)!;
      final nextNum = int.parse(numStr) + 1;
      return '$prefix${nextNum.toString().padLeft(numStr.length, '0')}';
    }
    return 'INV-2026-${DateTime.now().millisecondsSinceEpoch.toString().substring(8)}';
  }

  @override
  Future<void> saveBill(QuickBillDraft bill) async {
    _lastCompletedSale = bill;
    final nextNumber = _generateNextInvoiceNumber(bill.invoiceNumber);
    resetDraft(invoiceNumber: nextNumber);
  }

  @override
  QuickBillDraftModel resetDraft({
    List<BillProductItemModel>? products,
    String? invoiceNumber,
  }) {
    _draft = QuickBillDraftModel(
      invoiceNumber: invoiceNumber ?? 'INV-2026-049',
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
