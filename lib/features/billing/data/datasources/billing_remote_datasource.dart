import '../../../../core/network/api_endpoints.dart';
import '../../../../core/network/dio_client.dart';
import '../../domain/entities/invoice_item.dart';
import '../models/billing_summary_model.dart';
import '../models/invoice_item_model.dart';
import 'billing_mock_datasource.dart';

/// Clean Architecture Remote DataSource for Billing & Invoices.
/// Communicates with Node.js/Express backend via [DioClient] with automatic JWT Bearer authentication.
class BillingRemoteDataSource implements BillingDataSource {
  final DioClient dioClient;
  final BillingMockDataSource? fallbackMock;

  BillingRemoteDataSource({
    required this.dioClient,
    this.fallbackMock,
  });

  Future<InvoiceItemModel?> createInvoice(Map<String, dynamic> invoiceData) async {
    try {
      final response = await dioClient.post(
        ApiEndpoints.invoices,
        data: invoiceData,
      );
      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = response.data['data'] as Map<String, dynamic>?;
        if (data != null) {
          return InvoiceItemModel.fromJson(data);
        }
      }
    } catch (_) {}
    return null;
  }

  @override
  Future<List<InvoiceItemModel>> getInvoices({
    String? searchQuery,
    InvoiceStatus? statusFilter,
    InvoiceSortOption sortOption = InvoiceSortOption.newest,
  }) async {
    try {
      final response = await dioClient.get(ApiEndpoints.invoices);
      if (response.statusCode == 200 && response.data != null) {
        final list = response.data['data'] as List<dynamic>?;
        if (list != null && list.isNotEmpty) {
          var items = list
              .map((e) => InvoiceItemModel.fromJson(e as Map<String, dynamic>))
              .toList();

          if (searchQuery != null && searchQuery.isNotEmpty) {
            final query = searchQuery.toLowerCase();
            items = items
                .filter((inv) =>
                    inv.clientName.toLowerCase().contains(query) ||
                    inv.invoiceNumber.toLowerCase().contains(query))
                .toList();
          }

          if (statusFilter != null) {
            items = items.where((inv) => inv.status == statusFilter).toList();
          }

          return items;
        }
      }
    } catch (_) {}

    if (fallbackMock != null) {
      return fallbackMock!.getInvoices(
        searchQuery: searchQuery,
        statusFilter: statusFilter,
        sortOption: sortOption,
      );
    }
    return [];
  }

  @override
  Future<BillingSummaryModel> getBillingSummary() async {
    try {
      final response = await dioClient.get(ApiEndpoints.invoices);
      if (response.statusCode == 200 && response.data != null) {
        final summary = response.data['summary'] as Map<String, dynamic>?;
        if (summary != null) {
          return BillingSummaryModel(
            totalAmount: (summary['totalSales'] as num?)?.toDouble() ?? 0.0,
            totalInvoices: (summary['totalInvoices'] as num?)?.toInt() ?? 0,
            periodLabel: summary['periodLabel'] as String? ?? 'This Month',
            paidCount: (summary['paidCount'] as num?)?.toInt() ?? 0,
            pendingCount: (summary['pendingCount'] as num?)?.toInt() ?? 0,
            overdueCount: (summary['overdueCount'] as num?)?.toInt() ?? 0,
          );
        }
      }
    } catch (_) {}

    if (fallbackMock != null) {
      return fallbackMock!.getBillingSummary();
    }
    return const BillingSummaryModel(
      totalAmount: 0.0,
      totalInvoices: 0,
      periodLabel: 'This Month',
      paidCount: 0,
      pendingCount: 0,
      overdueCount: 0,
    );
  }
}

extension _IterableExt<T> on Iterable<T> {
  Iterable<T> filter(bool Function(T element) test) => where(test);
}
