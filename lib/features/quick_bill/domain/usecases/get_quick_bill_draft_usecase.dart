import '../entities/quick_bill_draft.dart';
import '../repositories/quick_bill_repository.dart';

/// Use case to fetch the current quick bill draft.
/// Follows Single Responsibility Principle (SRP).
class GetQuickBillDraftUseCase {
  final QuickBillRepository repository;

  const GetQuickBillDraftUseCase(this.repository);

  Future<QuickBillDraft> call() {
    return repository.getDraftBill();
  }
}
