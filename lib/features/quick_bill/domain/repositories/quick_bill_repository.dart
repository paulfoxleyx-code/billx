import '../entities/customer_selection.dart';
import '../entities/quick_bill_draft.dart';

/// Abstract repository contract for Quick Bill operations.
/// Follows Dependency Inversion Principle (DIP).
abstract class QuickBillRepository {
  Future<QuickBillDraft> getDraftBill();
  Future<QuickBillDraft> updatePaymentMethod(PaymentMethodType method);
  Future<QuickBillDraft> updateProductQuantity(
    String productId,
    int quantity, {
    int? quantityMilli,
    String? name,
    double? unitPrice,
    bool? isService,
    int? durationMinutes,
    String? unit,
  });
  Future<QuickBillDraft> updateCustomer(CustomerSelection customer);
  Future<QuickBillDraft> updateDiscount(double discount);
  Future<void> saveBill(QuickBillDraft bill);
  QuickBillDraft getLastCompletedSale();
  Future<QuickBillDraft> setDraft(QuickBillDraft draft);
  Future<QuickBillDraft> resetDraft({String? invoiceNumber});
}
