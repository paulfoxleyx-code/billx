import '../../domain/entities/recent_bill.dart';
import '../../domain/entities/sales_metrics.dart';
import '../../domain/entities/sync_status_info.dart';
import '../../domain/repositories/dashboard_repository.dart';
import '../datasources/dashboard_mock_datasource.dart';
import '../models/recent_bill_model.dart';

/// Implementation of DashboardRepository following Dependency Inversion Principle.
class DashboardRepositoryImpl implements DashboardRepository {
  final DashboardDataSource dataSource;

  DashboardRepositoryImpl({required this.dataSource});

  @override
  Future<SalesMetrics> getSalesMetrics({String? month}) {
    return dataSource.getSalesMetrics(month: month);
  }

  @override
  Future<SyncStatusInfo> getSyncStatus() {
    return dataSource.getSyncStatus();
  }

  @override
  Future<List<RecentBill>> getRecentBills({int limit = 10}) {
    return dataSource.getRecentBills();
  }

  @override
  Future<void> triggerSync() {
    return dataSource.triggerSync();
  }

  @override
  void addRecentBill(RecentBill bill) {
    dataSource.addRecentBill(RecentBillModel(
      id: bill.id,
      clientName: bill.clientName,
      invoiceNumber: bill.invoiceNumber,
      date: bill.date,
      amount: bill.amount,
      status: bill.status,
    ));
  }
}
