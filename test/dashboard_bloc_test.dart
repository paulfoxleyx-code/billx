import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/dashboard/data/datasources/dashboard_mock_datasource.dart';
import 'package:billx/features/dashboard/domain/entities/recent_bill.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_event.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_state.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      dashboardDataSourceParam: DashboardMockDataSource(
        initialRecentBills: testRecentBills,
        initialMonthlyMetrics: testMonthlyMetrics,
        initialOfflineQueuedCount: 12,
        initialIsPending: true,
      ),
    );
  });

  tearDown(() {});

  group('DashboardBloc Tests', () {
    test('initial state is DashboardInitialState', () {
      final bloc = DashboardBloc(
        getDashboardDataUseCase: InjectionContainer.getDashboardDataUseCase,
        triggerSyncUseCase: InjectionContainer.triggerSyncUseCase,
      );
      expect(bloc.state, isA<DashboardInitialState>());
      bloc.close();
    });

    test('LoadDashboardDataEvent emits Loading and then Loaded with correct figures', () async {
      final bloc = DashboardBloc(
        getDashboardDataUseCase: InjectionContainer.getDashboardDataUseCase,
        triggerSyncUseCase: InjectionContainer.triggerSyncUseCase,
      );

      bloc.add(const LoadDashboardDataEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<DashboardLoadingState>(),
          predicate<DashboardLoadedState>((state) {
            return state.data.salesMetrics.currentMonthTotal == 184250 &&
                state.data.syncStatus.offlineQueuedSalesCount == 12 &&
                state.data.recentBills.length >= 2;
          }),
        ]),
      );

      bloc.close();
    });

    test('AddRecentBillEvent adds new transaction to the front of recentBills', () async {
      final bloc = DashboardBloc(
        getDashboardDataUseCase: InjectionContainer.getDashboardDataUseCase,
        triggerSyncUseCase: InjectionContainer.triggerSyncUseCase,
      );

      bloc.add(const LoadDashboardDataEvent());
      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<DashboardLoadingState>(),
          isA<DashboardLoadedState>(),
        ]),
      );

      final newBill = RecentBill(
        id: 'new_bill_099',
        clientName: 'Test Client',
        invoiceNumber: '#099',
        date: DateTime.now(),
        amount: 4500.0,
        status: BillPaymentStatus.paid,
      );

      bloc.add(AddRecentBillEvent(newBill));

      await expectLater(
        bloc.stream,
        emits(
          predicate<DashboardLoadedState>((state) {
            return state.data.recentBills.first.id == 'new_bill_099' &&
                state.data.recentBills.first.clientName == 'Test Client';
          }),
        ),
      );

      bloc.close();
    });

    test('ChangeMonthFilterEvent updates salesMetrics to selected month', () async {
      final bloc = DashboardBloc(
        getDashboardDataUseCase: InjectionContainer.getDashboardDataUseCase,
        triggerSyncUseCase: InjectionContainer.triggerSyncUseCase,
      );

      bloc.add(const LoadDashboardDataEvent());
      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<DashboardLoadingState>(),
          isA<DashboardLoadedState>(),
        ]),
      );

      bloc.add(const ChangeMonthFilterEvent('Aug'));
      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<DashboardLoadedState>((state) => state.isSyncing == true),
          predicate<DashboardLoadedState>((state) {
            return state.data.salesMetrics.selectedMonth == 'Aug' &&
                state.data.salesMetrics.currentMonthTotal == 163340 &&
                state.data.salesMetrics.previousMonth == 'Jul';
          }),
        ]),
      );

      bloc.close();
    });
  });
}
