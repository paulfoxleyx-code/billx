/// Standardized supermarket & retail stock adjustment / shrinkage reason codes.
enum StockAdjustmentReasonCode {
  purchaseRestock(
    code: 'PURCHASE_RESTOCK',
    label: 'Purchase / New stock',
    isAddition: true,
  ),
  openingBalance(
    code: 'OPENING_BALANCE',
    label: 'Opening balance',
    isAddition: true,
  ),
  customerReturn(
    code: 'CUSTOMER_RETURN',
    label: 'Customer return (resellable)',
    isAddition: true,
  ),
  expired(
    code: 'EXPIRED',
    label: 'Expired / Spoiled',
    isAddition: false,
    isShrinkage: true,
  ),
  damaged(
    code: 'DAMAGED',
    label: 'Damaged in store',
    isAddition: false,
    isShrinkage: true,
  ),
  theftShrinkage(
    code: 'THEFT_SHRINKAGE',
    label: 'Theft / Missing stock',
    isAddition: false,
    isShrinkage: true,
  ),
  internalUse(
    code: 'INTERNAL_USE',
    label: 'Internal store use / Sample',
    isAddition: false,
    isShrinkage: true,
  ),
  returnedToSupplier(
    code: 'RETURNED_TO_SUPPLIER',
    label: 'Returned to supplier',
    isAddition: false,
  ),
  cycleCount(
    code: 'CYCLE_COUNT',
    label: 'Cycle count variance',
    isAddition: false,
    isShrinkage: true,
  ),
  sale(
    code: 'SALE',
    label: 'POS Sale',
    isAddition: false,
  ),
  catalogEdit(
    code: 'CATALOG_EDIT',
    label: 'Catalog edit',
    isAddition: false,
  ),
  other(
    code: 'OTHER',
    label: 'Other adjustment',
    isAddition: false,
  );

  final String code;
  final String label;
  final bool isAddition;
  final bool isShrinkage;

  const StockAdjustmentReasonCode({
    required this.code,
    required this.label,
    required this.isAddition,
    this.isShrinkage = false,
  });

  static const List<StockAdjustmentReasonCode> additionOptions = [
    purchaseRestock,
    openingBalance,
    customerReturn,
    other,
  ];

  static const List<StockAdjustmentReasonCode> removalOptions = [
    expired,
    damaged,
    theftShrinkage,
    internalUse,
    returnedToSupplier,
    other,
  ];

  static StockAdjustmentReasonCode fromCode(String? rawCode) {
    final normalized = (rawCode ?? '').trim().toUpperCase();
    for (final item in StockAdjustmentReasonCode.values) {
      if (item.code == normalized) return item;
    }
    return StockAdjustmentReasonCode.other;
  }
}
