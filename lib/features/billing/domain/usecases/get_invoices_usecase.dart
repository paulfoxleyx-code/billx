import '../entities/invoice_item.dart';
import '../repositories/billing_repository.dart';

/// Use case to fetch filtered and sorted invoices.
/// Follows Single Responsibility Principle (SRP).
class GetInvoicesUseCase {
  final BillingRepository repository;

  const GetInvoicesUseCase(this.repository);

  Future<List<InvoiceItem>> call({
    String? searchQuery,
    InvoiceStatus? statusFilter,
    InvoiceSortOption sortOption = InvoiceSortOption.newest,
  }) {
    return repository.getInvoices(
      searchQuery: searchQuery,
      statusFilter: statusFilter,
      sortOption: sortOption,
    );
  }
}
