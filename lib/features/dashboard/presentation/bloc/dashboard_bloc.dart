import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/config/feature_flags.dart';
import '../../domain/entities/recent_bill.dart';
import '../../domain/usecases/get_dashboard_data_usecase.dart';
import '../../domain/usecases/trigger_sync_usecase.dart';
import 'dashboard_event.dart';
import 'dashboard_state.dart';

/// BLoC to coordinate Dashboard events and produce states.
class DashboardBloc extends Bloc<DashboardEvent, DashboardState> {
  final GetDashboardDataUseCase getDashboardDataUseCase;
  final TriggerSyncUseCase triggerSyncUseCase;

  DashboardBloc({
    required this.getDashboardDataUseCase,
    required this.triggerSyncUseCase,
  }) : super(const DashboardInitialState()) {
    on<LoadDashboardDataEvent>(_onLoadDashboardData);
    on<ChangeMonthFilterEvent>(_onChangeMonthFilter);
    on<TriggerSyncEvent>(_onTriggerSync);
    on<AddRecentBillEvent>(_onAddRecentBill);
  }

  Future<void> _onLoadDashboardData(
    LoadDashboardDataEvent event,
    Emitter<DashboardState> emit,
  ) async {
    emit(const DashboardLoadingState());
    try {
      final data = await getDashboardDataUseCase(month: event.month);
      emit(DashboardLoadedState(data: data));
    } catch (e) {
      emit(DashboardErrorState('Failed to load dashboard: ${e.toString()}'));
    }
  }

  Future<void> _onChangeMonthFilter(
    ChangeMonthFilterEvent event,
    Emitter<DashboardState> emit,
  ) async {
    if (state is DashboardLoadedState) {
      final current = state as DashboardLoadedState;
      emit(current.copyWith(isSyncing: true));
      try {
        final newData = await getDashboardDataUseCase(month: event.selectedMonth);
        emit(DashboardLoadedState(data: newData));
      } catch (e) {
        emit(current.copyWith(isSyncing: false));
      }
    }
  }

  Future<void> _onTriggerSync(
    TriggerSyncEvent event,
    Emitter<DashboardState> emit,
  ) async {
    if (!FeatureFlags.enableSync) {
      return;
    }
    if (state is DashboardLoadedState) {
      final current = state as DashboardLoadedState;
      emit(current.copyWith(isSyncing: true));
      try {
        await triggerSyncUseCase();
        final refreshedData = await getDashboardDataUseCase(
          month: current.data.salesMetrics.selectedMonth,
        );
        emit(DashboardLoadedState(data: refreshedData));
      } catch (e) {
        emit(current.copyWith(isSyncing: false));
      }
    }
  }

  Future<void> _onAddRecentBill(
    AddRecentBillEvent event,
    Emitter<DashboardState> emit,
  ) async {
    final RecentBill bill;
    if (event.bill is RecentBill) {
      bill = event.bill as RecentBill;
    } else {
      bill = RecentBill(
        id: event.bill.id as String,
        clientName: event.bill.clientName as String,
        invoiceNumber: event.bill.invoiceNumber as String,
        date: event.bill.date as DateTime,
        amount: (event.bill.amount as num).toDouble(),
        status: event.bill.status as BillPaymentStatus,
      );
    }

    getDashboardDataUseCase.repository.addRecentBill(bill);

    if (state is DashboardLoadedState) {
      final current = state as DashboardLoadedState;
      final updatedList = [
        bill,
        ...current.data.recentBills.where(
          (b) => b.id != bill.id && b.invoiceNumber != bill.invoiceNumber,
        ),
      ];
      final updatedData = DashboardData(
        salesMetrics: current.data.salesMetrics,
        syncStatus: current.data.syncStatus,
        recentBills: updatedList,
      );
      emit(DashboardLoadedState(
        data: updatedData,
        isSyncing: current.isSyncing,
      ));
    }
  }
}
