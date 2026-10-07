import '../../domain/entities/billing_summary.dart';
import '../../domain/entities/invoice_item.dart';
import '../../domain/repositories/billing_repository.dart';
import '../datasources/billing_mock_datasource.dart';

/// Implementation of BillingRepository following Dependency Inversion Principle.
class BillingRepositoryImpl implements BillingRepository {
  final BillingDataSource dataSource;

  BillingRepositoryImpl({required this.dataSource});

  @override
  Future<BillingSummary> getBillingSummary() {
    return dataSource.getBillingSummary();
  }

  @override
  Future<List<InvoiceItem>> getInvoices({
    String? searchQuery,
    InvoiceStatus? statusFilter,
    InvoiceSortOption sortOption = InvoiceSortOption.newest,
  }) {
    return dataSource.getInvoices(
      searchQuery: searchQuery,
      statusFilter: statusFilter,
      sortOption: sortOption,
    );
  }
}
