import '../models/recent_bill_model.dart';
import '../models/sales_metrics_model.dart';
import '../models/sync_status_model.dart';

/// Data source interface for dashboard.
abstract class DashboardDataSource {
  Future<SalesMetricsModel> getSalesMetrics({String? month});
  Future<SyncStatusModel> getSyncStatus();
  Future<List<RecentBillModel>> getRecentBills();
  Future<void> triggerSync();
  void addRecentBill(RecentBillModel bill);
}

/// Pure in-memory [DashboardDataSource] starting empty unless initialized by tests.
class DashboardMockDataSource implements DashboardDataSource {
  int _offlineQueuedCount;
  bool _isPending;
  final Map<String, SalesMetricsModel> _monthlyMetrics;
  final List<RecentBillModel> _userBills;

  DashboardMockDataSource({
    List<RecentBillModel>? initialRecentBills,
    Map<String, SalesMetricsModel>? initialMonthlyMetrics,
    int initialOfflineQueuedCount = 0,
    bool initialIsPending = false,
  })  : _userBills = List<RecentBillModel>.from(initialRecentBills ?? const []),
        _monthlyMetrics = Map<String, SalesMetricsModel>.from(
          initialMonthlyMetrics ?? const {},
        ),
        _offlineQueuedCount = initialOfflineQueuedCount,
        _isPending = initialIsPending;

  @override
  Future<SalesMetricsModel> getSalesMetrics({String? month}) async {
    await Future.delayed(const Duration(milliseconds: 50));
    final targetMonth = month ?? 'Sep';

    for (final entry in _monthlyMetrics.entries) {
      if (entry.key.toLowerCase() == targetMonth.toLowerCase()) {
        return entry.value;
      }
    }

    double userMonthTotal = 0.0;
    for (final bill in _userBills) {
      userMonthTotal += bill.amount;
    }

    return SalesMetricsModel(
      currentMonthTotal: userMonthTotal,
      previousMonthTotal: 0.0,
      growthPercentage: 0.0,
      selectedMonth: targetMonth,
      sparklineTrend: const [],
    );
  }

  @override
  Future<SyncStatusModel> getSyncStatus() async {
    await Future.delayed(const Duration(milliseconds: 50));
    return SyncStatusModel(
      offlineQueuedSalesCount: _offlineQueuedCount,
      isPending: _isPending,
    );
  }

  @override
  Future<List<RecentBillModel>> getRecentBills() async {
    return List.unmodifiable(_userBills);
  }

  @override
  void addRecentBill(RecentBillModel bill) {
    _userBills.removeWhere((b) => b.id == bill.id || b.invoiceNumber == bill.invoiceNumber);
    _userBills.insert(0, bill);
  }

  @override
  Future<void> triggerSync() async {
    await Future.delayed(const Duration(milliseconds: 100));
    _offlineQueuedCount = 0;
    _isPending = false;
  }
}
