import '../entities/billing_summary.dart';
import '../entities/invoice_item.dart';

/// Abstract repository contract for Billing data operations.
/// Follows Dependency Inversion Principle (DIP).
abstract class BillingRepository {
  Future<BillingSummary> getBillingSummary();
  Future<List<InvoiceItem>> getInvoices({
    String? searchQuery,
    InvoiceStatus? statusFilter,
    InvoiceSortOption sortOption = InvoiceSortOption.newest,
  });
}
