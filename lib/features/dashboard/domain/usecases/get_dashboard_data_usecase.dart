import 'package:equatable/equatable.dart';
import '../entities/recent_bill.dart';
import '../entities/sales_metrics.dart';
import '../entities/sync_status_info.dart';
import '../repositories/dashboard_repository.dart';

/// Aggregated domain data container returned by the use case.
class DashboardData extends Equatable {
  final SalesMetrics salesMetrics;
  final SyncStatusInfo syncStatus;
  final List<RecentBill> recentBills;

  const DashboardData({
    required this.salesMetrics,
    required this.syncStatus,
    required this.recentBills,
  });

  @override
  List<Object?> get props => [salesMetrics, syncStatus, recentBills];
}

/// Use case to fetch aggregated dashboard data.
/// Follows Single Responsibility Principle (SRP).
class GetDashboardDataUseCase {
  final DashboardRepository repository;

  const GetDashboardDataUseCase(this.repository);

  Future<DashboardData> call({String? month}) async {
    final results = await Future.wait([
      repository.getSalesMetrics(month: month),
      repository.getSyncStatus(),
      repository.getRecentBills(),
    ]);

    return DashboardData(
      salesMetrics: results[0] as SalesMetrics,
      syncStatus: results[1] as SyncStatusInfo,
      recentBills: results[2] as List<RecentBill>,
    );
  }
}
