import '../entities/billing_summary.dart';
import '../repositories/billing_repository.dart';

/// Use case to fetch overall billing totals and status counts.
/// Follows Single Responsibility Principle (SRP).
class GetBillingSummaryUseCase {
  final BillingRepository repository;

  const GetBillingSummaryUseCase(this.repository);

  Future<BillingSummary> call() {
    return repository.getBillingSummary();
  }
}
