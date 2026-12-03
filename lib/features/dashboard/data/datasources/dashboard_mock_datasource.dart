import '../../../../core/config/feature_flags.dart';

import '../../domain/entities/recent_bill.dart';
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

/// Mock implementation providing values matching the Figma design screenshot.
class DashboardMockDataSource implements DashboardDataSource {
  int _offlineQueuedCount = 12;
  bool _isPending = true;

  static bool _enableDemoRecentBills = false;

  /// Controls whether hardcoded demo recent bills and sync numbers are returned.
  /// Only active in debug/test builds; always false in release builds.
  static bool get enableDemoRecentBills =>
      !FeatureFlags.isReleaseBuild &&
      (_enableDemoRecentBills || FeatureFlags.enableDemoData);
  static set enableDemoRecentBills(bool value) {
    if (FeatureFlags.isReleaseBuild) return;
    _enableDemoRecentBills = value;
  }

  static final List<RecentBillModel> _defaultRecentBills = [
    RecentBillModel(
      id: 'bill_048',
      clientName: 'Kavya Traders',
      invoiceNumber: '#048',
      date: DateTime(2026, 9, 17, 11, 42),
      amount: 3540.0,
      status: BillPaymentStatus.paid,
    ),
    RecentBillModel(
      id: 'bill_047',
      clientName: 'Rahul Menon',
      invoiceNumber: '#047',
      date: DateTime(2026, 9, 17, 10, 18),
      amount: 2150.0,
      status: BillPaymentStatus.pending,
    ),
    RecentBillModel(
      id: 'bill_046',
      clientName: 'Meera Stores',
      invoiceNumber: '#046',
      date: DateTime(2026, 9, 16, 16, 35),
      amount: 6800.0,
      status: BillPaymentStatus.paid,
    ),
    RecentBillModel(
      id: 'bill_045',
      clientName: 'City Mart',
      invoiceNumber: '#045',
      date: DateTime(2026, 9, 16, 9, 20),
      amount: 8400.0,
      status: BillPaymentStatus.pending,
    ),
    RecentBillModel(
      id: 'bill_044',
      clientName: 'Apex Hypermarket',
      invoiceNumber: '#044',
      date: DateTime(2026, 9, 15, 14, 10),
      amount: 14200.0,
      status: BillPaymentStatus.paid,
    ),
  ];

  final List<RecentBillModel> _userBills = [];

  static const Map<String, SalesMetricsModel> _monthlyMetrics = {
    'Jan': SalesMetricsModel(
      currentMonthTotal: 102400,
      previousMonthTotal: 98000,
      growthPercentage: 4.5,
      selectedMonth: 'Jan',
      sparklineTrend: [10, 12, 15, 18, 22, 25, 28, 32, 36, 50],
    ),
    'Feb': SalesMetricsModel(
      currentMonthTotal: 110000,
      previousMonthTotal: 102400,
      growthPercentage: 7.4,
      selectedMonth: 'Feb',
      sparklineTrend: [10, 14, 18, 22, 25, 28, 32, 36, 40, 54],
    ),
    'Mar': SalesMetricsModel(
      currentMonthTotal: 118000,
      previousMonthTotal: 110000,
      growthPercentage: 7.3,
      selectedMonth: 'Mar',
      sparklineTrend: [12, 16, 20, 24, 28, 30, 35, 40, 44, 58],
    ),
    'Apr': SalesMetricsModel(
      currentMonthTotal: 125500,
      previousMonthTotal: 118000,
      growthPercentage: 6.4,
      selectedMonth: 'Apr',
      sparklineTrend: [14, 18, 22, 26, 30, 32, 38, 42, 48, 62],
    ),
    'May': SalesMetricsModel(
      currentMonthTotal: 132000,
      previousMonthTotal: 125500,
      growthPercentage: 5.2,
      selectedMonth: 'May',
      sparklineTrend: [15, 20, 24, 28, 30, 35, 40, 45, 50, 65],
    ),
    'Jun': SalesMetricsModel(
      currentMonthTotal: 141200,
      previousMonthTotal: 132000,
      growthPercentage: 7.0,
      selectedMonth: 'Jun',
      sparklineTrend: [18, 22, 25, 29, 34, 38, 44, 48, 56, 70],
    ),
    'Jul': SalesMetricsModel(
      currentMonthTotal: 149800,
      previousMonthTotal: 141200,
      growthPercentage: 6.1,
      selectedMonth: 'Jul',
      sparklineTrend: [20, 25, 30, 32, 38, 42, 45, 55, 62, 75],
    ),
    'Aug': SalesMetricsModel(
      currentMonthTotal: 163340,
      previousMonthTotal: 149800,
      growthPercentage: 9.0,
      selectedMonth: 'Aug',
      sparklineTrend: [22, 30, 28, 35, 40, 48, 50, 60, 65, 80],
    ),
    'Sep': SalesMetricsModel(
      currentMonthTotal: 184250,
      previousMonthTotal: 163340,
      growthPercentage: 12.8,
      selectedMonth: 'Sep',
      sparklineTrend: [28, 38, 32, 45, 42, 58, 52, 68, 74, 92],
    ),
    'Oct': SalesMetricsModel(
      currentMonthTotal: 195000,
      previousMonthTotal: 184250,
      growthPercentage: 5.8,
      selectedMonth: 'Oct',
      sparklineTrend: [30, 40, 35, 48, 45, 62, 58, 72, 80, 95],
    ),
    'Nov': SalesMetricsModel(
      currentMonthTotal: 208000,
      previousMonthTotal: 195000,
      growthPercentage: 6.7,
      selectedMonth: 'Nov',
      sparklineTrend: [32, 42, 38, 50, 48, 65, 62, 76, 85, 98],
    ),
    'Dec': SalesMetricsModel(
      currentMonthTotal: 225000,
      previousMonthTotal: 208000,
      growthPercentage: 8.2,
      selectedMonth: 'Dec',
      sparklineTrend: [35, 45, 42, 55, 52, 70, 68, 82, 90, 100],
    ),
  };

  @override
  Future<SalesMetricsModel> getSalesMetrics({String? month}) async {
    // Simulate lightweight async delay
    await Future.delayed(const Duration(milliseconds: 150));
    final targetMonth = month ?? 'Sep';

    if (enableDemoRecentBills) {
      for (final entry in _monthlyMetrics.entries) {
        if (entry.key.toLowerCase() == targetMonth.toLowerCase()) {
          return entry.value;
        }
      }
      return SalesMetricsModel(
        currentMonthTotal: 184250,
        previousMonthTotal: 163340,
        growthPercentage: 12.8,
        selectedMonth: targetMonth,
        sparklineTrend: const [28, 38, 32, 45, 42, 58, 52, 68, 74, 92],
      );
    }

    // Live clean user slate: compute dynamically from actual user bills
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
    await Future.delayed(const Duration(milliseconds: 100));
    return SyncStatusModel(
      offlineQueuedSalesCount: enableDemoRecentBills ? _offlineQueuedCount : 0,
      isPending: enableDemoRecentBills ? _isPending : false,
    );
  }

  @override
  Future<List<RecentBillModel>> getRecentBills() async {
    if (enableDemoRecentBills) {
      return List.unmodifiable([..._userBills, ..._defaultRecentBills]);
    }
    return List.unmodifiable(_userBills);
  }

  @override
  void addRecentBill(RecentBillModel bill) {
    _userBills.removeWhere((b) => b.id == bill.id || b.invoiceNumber == bill.invoiceNumber);
    _userBills.insert(0, bill);
  }

  @override
  Future<void> triggerSync() async {
    await Future.delayed(const Duration(milliseconds: 400));
    _offlineQueuedCount = 0;
    _isPending = false;
  }
}
