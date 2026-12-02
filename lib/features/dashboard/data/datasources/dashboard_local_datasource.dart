import 'dart:async';
import 'package:drift/drift.dart' as drift;
import '../../../../core/database/app_database.dart';
import '../../domain/entities/recent_bill.dart';
import '../models/recent_bill_model.dart';
import '../models/sales_metrics_model.dart';
import '../models/sync_status_model.dart';
import 'dashboard_mock_datasource.dart';

/// Drift SQLite-backed [DashboardDataSource] computing live metrics and
/// recent billing activity from persisted [Invoices].
class DashboardLocalDataSource implements DashboardDataSource {
  static const List<String> _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
  ];

  final AppDatabase database;

  DashboardLocalDataSource({required this.database});

  int _resolveMonthNumber(String? month, List<InvoiceEntry> rows) {
    if (month != null && month.trim().isNotEmpty) {
      final clean = month.trim().toLowerCase();
      for (int i = 0; i < _monthNames.length; i++) {
        if (clean.startsWith(_monthNames[i].toLowerCase())) {
          return i + 1;
        }
      }
    }
    if (rows.isNotEmpty) {
      final latest = rows
          .map((r) => r.invoiceDate)
          .reduce((a, b) => a.isAfter(b) ? a : b);
      return latest.month;
    }
    return DateTime.now().month;
  }

  String _formatMonthLabel(int monthNum, String? requested) {
    if (requested != null && requested.trim().isNotEmpty) {
      return requested.trim();
    }
    return _monthNames[(monthNum - 1).clamp(0, 11)];
  }

  @override
  Future<SalesMetricsModel> getSalesMetrics({String? month}) async {
    final rows = await database.getAllInvoices();
    final targetMonth = _resolveMonthNumber(month, rows);
    final selectedLabel = _formatMonthLabel(targetMonth, month);

    if (rows.isEmpty) {
      return SalesMetricsModel(
        currentMonthTotal: 0.0,
        previousMonthTotal: 0.0,
        growthPercentage: 0.0,
        selectedMonth: selectedLabel,
        sparklineTrend: const [],
      );
    }

    final latestYear = rows
        .map((r) => r.invoiceDate.year)
        .reduce((a, b) => a > b ? a : b);
    final prevMonth = targetMonth == 1 ? 12 : targetMonth - 1;
    final prevYear = targetMonth == 1 ? latestYear - 1 : latestYear;

    double currentTotal = 0.0;
    double prevTotal = 0.0;
    final List<double> currentMonthAmounts = [];

    final sortedRows = List<InvoiceEntry>.from(rows)
      ..sort((a, b) => a.invoiceDate.compareTo(b.invoiceDate));

    for (final row in sortedRows) {
      if (row.invoiceDate.year == latestYear &&
          row.invoiceDate.month == targetMonth) {
        currentTotal += row.amount;
        currentMonthAmounts.add(row.amount);
      } else if (row.invoiceDate.year == prevYear &&
          row.invoiceDate.month == prevMonth) {
        prevTotal += row.amount;
      }
    }

    final growth = prevTotal > 0
        ? ((currentTotal - prevTotal) / prevTotal) * 100.0
        : 0.0;

    return SalesMetricsModel(
      currentMonthTotal: currentTotal,
      previousMonthTotal: prevTotal,
      growthPercentage: double.parse(growth.toStringAsFixed(1)),
      selectedMonth: selectedLabel,
      sparklineTrend: currentMonthAmounts,
    );
  }

  @override
  Future<SyncStatusModel> getSyncStatus() async {
    return const SyncStatusModel(
      offlineQueuedSalesCount: 0,
      isPending: false,
    );
  }

  @override
  Future<List<RecentBillModel>> getRecentBills() async {
    final rows = await database.getAllInvoices();
    final sorted = List<InvoiceEntry>.from(rows)
      ..sort((a, b) => b.invoiceDate.compareTo(a.invoiceDate));
    final bills = sorted.take(10).map((row) {
      return RecentBillModel(
        id: row.id,
        clientName: row.clientName,
        invoiceNumber: row.invoiceNumber,
        date: row.invoiceDate,
        amount: row.amount,
        status: row.status.toLowerCase() == 'pending'
            ? BillPaymentStatus.pending
            : BillPaymentStatus.paid,
      );
    }).toList();
    return List.unmodifiable(bills);
  }

  @override
  void addRecentBill(RecentBillModel bill) {
    unawaited(_persistRecentBill(bill));
  }

  Future<void> _persistRecentBill(RecentBillModel bill) async {
    try {
      await database.insertInvoice(
        InvoicesCompanion(
          id: drift.Value(bill.id),
          clientName: drift.Value(bill.clientName),
          invoiceNumber: drift.Value(bill.invoiceNumber),
          invoiceDate: drift.Value(bill.date),
          amount: drift.Value(bill.amount),
          status: drift.Value(
            bill.status == BillPaymentStatus.paid ? 'paid' : 'pending',
          ),
        ),
      );
    } catch (_) {
      // Ignore if database was closed during teardown.
    }
  }

  @override
  Future<void> triggerSync() async {
    // Sync implementation is scheduled for later phases.
  }
}
