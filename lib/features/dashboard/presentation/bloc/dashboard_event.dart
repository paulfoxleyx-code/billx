import 'package:equatable/equatable.dart';

abstract class DashboardEvent extends Equatable {
  const DashboardEvent();

  @override
  List<Object?> get props => [];
}

/// Triggered when the dashboard is initialized or refreshed.
class LoadDashboardDataEvent extends DashboardEvent {
  final String? month;

  const LoadDashboardDataEvent({this.month});

  @override
  List<Object?> get props => [month];
}

/// Triggered when user selects a different month filter.
class ChangeMonthFilterEvent extends DashboardEvent {
  final String selectedMonth;

  const ChangeMonthFilterEvent(this.selectedMonth);

  @override
  List<Object?> get props => [selectedMonth];
}

/// Triggered when user taps on sync status to synchronize offline queue.
class TriggerSyncEvent extends DashboardEvent {
  const TriggerSyncEvent();
}

/// Triggered when a new bill transaction is completed to immediately update recent bills.
class AddRecentBillEvent extends DashboardEvent {
  final dynamic bill;

  const AddRecentBillEvent(this.bill);

  @override
  List<Object?> get props => [bill];
}
