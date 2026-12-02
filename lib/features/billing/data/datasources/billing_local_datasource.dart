import 'package:intl/intl.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/invoice_item.dart';
import '../models/billing_summary_model.dart';
import '../models/invoice_item_model.dart';
import 'billing_mock_datasource.dart';

/// Drift SQLite-backed [BillingDataSource] querying persisted [Invoices].
class BillingLocalDataSource implements BillingDataSource {
  final AppDatabase database;

  const BillingLocalDataSource({required this.database});

  InvoiceStatus _parseStatus(String raw) {
    switch (raw.toLowerCase().trim()) {
      case 'pending':
        return InvoiceStatus.pending;
      case 'overdue':
        return InvoiceStatus.overdue;
      case 'paid':
      default:
        return InvoiceStatus.paid;
    }
  }

  InvoiceItemModel _rowToModel(InvoiceEntry row) {
    return InvoiceItemModel(
      id: row.id,
      clientName: row.clientName,
      invoiceNumber: row.invoiceNumber,
      dateTime: row.invoiceDate,
      amount: row.amount,
      status: _parseStatus(row.status),
    );
  }

  @override
  Future<BillingSummaryModel> getBillingSummary() async {
    final rows = await database.getAllInvoices();
    if (rows.isEmpty) {
      return const BillingSummaryModel(
        totalAmount: 0.0,
        totalInvoices: 0,
        periodLabel: 'This Month',
        paidCount: 0,
        pendingCount: 0,
        overdueCount: 0,
      );
    }

    double total = 0.0;
    int paidCount = 0;
    int pendingCount = 0;
    int overdueCount = 0;

    for (final row in rows) {
      total += row.amount;
      switch (_parseStatus(row.status)) {
        case InvoiceStatus.paid:
          paidCount++;
          break;
        case InvoiceStatus.pending:
        case InvoiceStatus.partiallyPaid:
          pendingCount++;
          break;
        case InvoiceStatus.overdue:
          overdueCount++;
          break;
      }
    }

    final latest = rows
        .map((r) => r.invoiceDate)
        .reduce((a, b) => a.isAfter(b) ? a : b);

    return BillingSummaryModel(
      totalAmount: total,
      totalInvoices: rows.length,
      periodLabel: DateFormat('MMMM yyyy').format(latest),
      paidCount: paidCount,
      pendingCount: pendingCount,
      overdueCount: overdueCount,
    );
  }

  @override
  Future<List<InvoiceItemModel>> getInvoices({
    String? searchQuery,
    InvoiceStatus? statusFilter,
    InvoiceSortOption sortOption = InvoiceSortOption.newest,
  }) async {
    final rows = await database.getAllInvoices();
    var items = rows.map(_rowToModel).toList();

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final query = searchQuery.trim().toLowerCase();
      items = items.where((inv) {
        return inv.clientName.toLowerCase().contains(query) ||
            inv.invoiceNumber.toLowerCase().contains(query);
      }).toList();
    }

    if (statusFilter != null) {
      items = items.where((inv) => inv.status == statusFilter).toList();
    }

    switch (sortOption) {
      case InvoiceSortOption.newest:
        items.sort((a, b) => b.dateTime.compareTo(a.dateTime));
        break;
      case InvoiceSortOption.oldest:
        items.sort((a, b) => a.dateTime.compareTo(b.dateTime));
        break;
      case InvoiceSortOption.amount:
        items.sort((a, b) => b.amount.compareTo(a.amount));
        break;
    }

    return items;
  }
}
