import '../entities/sales_metrics.dart';
import '../entities/sync_status_info.dart';
import '../entities/recent_bill.dart';

/// Abstract repository contract for Dashboard data operations.
/// Follows Dependency Inversion Principle (DIP).
abstract class DashboardRepository {
  Future<SalesMetrics> getSalesMetrics({String? month});
  Future<SyncStatusInfo> getSyncStatus();
  Future<List<RecentBill>> getRecentBills({int limit = 10});
  Future<void> triggerSync();
  void addRecentBill(RecentBill bill);
}
