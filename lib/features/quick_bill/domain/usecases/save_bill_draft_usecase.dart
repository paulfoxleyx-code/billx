import '../entities/quick_bill_draft.dart';
import '../repositories/quick_bill_repository.dart';

/// Use case to save and finalize the bill.
/// Follows Single Responsibility Principle (SRP).
class SaveBillDraftUseCase {
  final QuickBillRepository repository;

  const SaveBillDraftUseCase(this.repository);

  Future<void> call(QuickBillDraft bill) {
    return repository.saveBill(bill);
  }
}
