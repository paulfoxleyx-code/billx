import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/billing/data/datasources/billing_mock_datasource.dart';
import 'package:billx/features/billing/domain/entities/invoice_item.dart';
import 'package:billx/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:billx/features/billing/presentation/bloc/billing_event.dart';
import 'package:billx/features/billing/presentation/bloc/billing_state.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      billingDataSourceParam: BillingMockDataSource(
        initialInvoices: testBillingInvoices,
        summaryOverride: testBillingSummary,
      ),
    );
  });

  tearDown(() {});

  group('BillingBloc Tests', () {
    test('initial state is BillingInitialState', () {
      final bloc = InjectionContainer.createBillingBloc();
      expect(bloc.state, isA<BillingInitialState>());
      bloc.close();
    });

    test('LoadBillingDataEvent emits Loading and Loaded with 42 total and correct invoices', () async {
      final bloc = BillingBloc(
        getBillingSummaryUseCase: InjectionContainer.getBillingSummaryUseCase,
        getInvoicesUseCase: InjectionContainer.getInvoicesUseCase,
      );

      bloc.add(const LoadBillingDataEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<BillingLoadingState>(),
          predicate<BillingLoadedState>((state) {
            return state.summary.totalAmount == 184250.0 &&
                state.summary.totalInvoices == 42 &&
                state.summary.paidCount == 34 &&
                state.summary.pendingCount == 6 &&
                state.summary.overdueCount == 2 &&
                state.invoices.isNotEmpty;
          }),
        ]),
      );

      bloc.close();
    });

    test('FilterByStatusEvent filters invoices by status correctly', () async {
      final bloc = BillingBloc(
        getBillingSummaryUseCase: InjectionContainer.getBillingSummaryUseCase,
        getInvoicesUseCase: InjectionContainer.getInvoicesUseCase,
      );

      bloc.add(const LoadBillingDataEvent());
      await bloc.stream.firstWhere((s) => s is BillingLoadedState);

      bloc.add(const FilterByStatusEvent(InvoiceStatus.overdue));

      await expectLater(
        bloc.stream,
        emits(predicate<BillingLoadedState>((state) {
          return state.activeStatusFilter == InvoiceStatus.overdue &&
              state.invoices.every((inv) => inv.status == InvoiceStatus.overdue);
        })),
      );

      bloc.close();
    });

    test('SearchInvoicesEvent filters invoices by client name', () async {
      final bloc = BillingBloc(
        getBillingSummaryUseCase: InjectionContainer.getBillingSummaryUseCase,
        getInvoicesUseCase: InjectionContainer.getInvoicesUseCase,
      );

      bloc.add(const LoadBillingDataEvent());
      await bloc.stream.firstWhere((s) => s is BillingLoadedState);

      bloc.add(const SearchInvoicesEvent('Kavya'));

      await expectLater(
        bloc.stream,
        emits(predicate<BillingLoadedState>((state) {
          return state.invoices.length == 1 &&
              state.invoices.first.clientName == 'Kavya Traders';
        })),
      );

      bloc.close();
    });
  });
}
