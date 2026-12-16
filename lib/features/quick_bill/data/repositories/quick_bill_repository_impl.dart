import '../../domain/entities/customer_selection.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../../domain/repositories/quick_bill_repository.dart';
import '../datasources/quick_bill_mock_datasource.dart';

class QuickBillRepositoryImpl implements QuickBillRepository {
  final QuickBillDataSource dataSource;

  QuickBillRepositoryImpl({required this.dataSource});

  @override
  Future<QuickBillDraft> getDraftBill() {
    return dataSource.getDraftBill();
  }

  @override
  Future<QuickBillDraft> updatePaymentMethod(PaymentMethodType method) {
    return dataSource.updatePaymentMethod(method);
  }

  @override
  Future<QuickBillDraft> updateProductQuantity(
    String productId,
    int quantity, {
    int? quantityMilli,
    String? name,
    double? unitPrice,
    bool? isService,
    int? durationMinutes,
    String? unit,
  }) {
    return dataSource.updateProductQuantity(
      productId,
      quantity,
      quantityMilli: quantityMilli,
      name: name,
      unitPrice: unitPrice,
      isService: isService,
      durationMinutes: durationMinutes,
      unit: unit,
    );
  }

  @override
  Future<QuickBillDraft> updateCustomer(CustomerSelection customer) {
    return dataSource.updateCustomer(customer);
  }

  @override
  Future<QuickBillDraft> updateDiscount(double discount) {
    return dataSource.updateDiscount(discount);
  }

  @override
  Future<void> saveBill(QuickBillDraft bill) {
    return dataSource.saveBill(bill);
  }

  @override
  QuickBillDraft getLastCompletedSale() {
    return dataSource.getLastCompletedSale();
  }

  @override
  Future<QuickBillDraft> setDraft(QuickBillDraft draft) {
    return dataSource.setDraft(draft);
  }

  @override
  Future<QuickBillDraft> resetDraft({String? invoiceNumber}) async {
    return dataSource.resetDraft(invoiceNumber: invoiceNumber);
  }
}
