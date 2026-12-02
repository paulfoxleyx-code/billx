import 'package:intl/intl.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/money.dart';
import '../../domain/entities/invoice_item.dart';
import '../models/billing_summary_model.dart';
import '../models/invoice_item_model.dart';
import 'billing_mock_datasource.dart';

/// Drift SQLite v2-backed [BillingDataSource] querying persisted [Invoices].
///
/// Stored statuses (`PENDING`, `PARTIALLY_PAID`, `PAID`) are evaluated at query
/// time so unpaid past-[dueDate] invoices are dynamically surfaced as [InvoiceStatus.overdue].
class BillingLocalDataSource implements BillingDataSource {
  final AppDatabase database;

  const BillingLocalDataSource({required this.database});

  InvoiceStatus _resolveQueryTimeStatus(InvoiceEntry row, DateTime now) {
    final effective = AppDatabase.deriveEffectiveStatus(row, now: now);
    switch (effective) {
      case 'PAID':
        return InvoiceStatus.paid;
      case 'OVERDUE':
        return InvoiceStatus.overdue;
      case 'PARTIALLY_PAID':
        return InvoiceStatus.partiallyPaid;
      case 'PENDING':
      default:
        return InvoiceStatus.pending;
    }
  }

  InvoiceItemModel _rowToModel(InvoiceEntry row, DateTime now) {
    return InvoiceItemModel(
      id: row.id,
      clientName: row.clientName,
      invoiceNumber: row.invoiceNumber,
      dateTime: row.invoiceDate,
      amount: Money.fromMinor(row.totalMinor, currency: row.currency).majorUnits,
      status: _resolveQueryTimeStatus(row, now),
      dueDate: row.dueDate,
      amountPaid:
          Money.fromMinor(row.amountPaidMinor, currency: row.currency).majorUnits,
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
        partiallyPaidCount: 0,
        overdueCount: 0,
      );
    }

    final now = DateTime.now();
    int totalMinor = 0;
    int paidCount = 0;
    int pendingCount = 0;
    int partiallyPaidCount = 0;
    int overdueCount = 0;

    for (final row in rows) {
      totalMinor += row.totalMinor;
      switch (_resolveQueryTimeStatus(row, now)) {
        case InvoiceStatus.paid:
          paidCount++;
          break;
        case InvoiceStatus.pending:
          pendingCount++;
          break;
        case InvoiceStatus.partiallyPaid:
          partiallyPaidCount++;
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
      totalAmount: Money.fromMinor(totalMinor).majorUnits,
      totalInvoices: rows.length,
      periodLabel: DateFormat('MMMM yyyy').format(latest),
      paidCount: paidCount,
      pendingCount: pendingCount,
      partiallyPaidCount: partiallyPaidCount,
      overdueCount: overdueCount,
    );
  }

  @override
  Future<List<InvoiceItemModel>> getInvoices({
    String? searchQuery,
    InvoiceStatus? statusFilter,
    InvoiceSortOption sortOption = InvoiceSortOption.newest,
  }) async {
    final now = DateTime.now();
    final rows = await database.getAllInvoices();
    var items = rows.map((r) => _rowToModel(r, now)).toList();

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
