import '../entities/quick_bill_draft.dart';
import '../repositories/quick_bill_repository.dart';

/// Use case to switch the payment method.
/// Follows Single Responsibility Principle (SRP).
class UpdatePaymentMethodUseCase {
  final QuickBillRepository repository;

  const UpdatePaymentMethodUseCase(this.repository);

  Future<QuickBillDraft> call(PaymentMethodType method) {
    return repository.updatePaymentMethod(method);
  }
}
