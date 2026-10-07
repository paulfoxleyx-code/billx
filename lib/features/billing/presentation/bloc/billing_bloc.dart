import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/invoice_item.dart';
import '../../domain/usecases/get_billing_summary_usecase.dart';
import '../../domain/usecases/get_invoices_usecase.dart';
import 'billing_event.dart';
import 'billing_state.dart';

class BillingBloc extends Bloc<BillingEvent, BillingState> {
  final GetBillingSummaryUseCase getBillingSummaryUseCase;
  final GetInvoicesUseCase getInvoicesUseCase;

  BillingBloc({
    required this.getBillingSummaryUseCase,
    required this.getInvoicesUseCase,
  }) : super(const BillingInitialState()) {
    on<LoadBillingDataEvent>(_onLoadBillingData);
    on<SearchInvoicesEvent>(_onSearchInvoices);
    on<FilterByStatusEvent>(_onFilterByStatus);
    on<ChangeSortOptionEvent>(_onChangeSortOption);
  }

  Future<void> _onLoadBillingData(
    LoadBillingDataEvent event,
    Emitter<BillingState> emit,
  ) async {
    emit(const BillingLoadingState());
    try {
      final summary = await getBillingSummaryUseCase();
      final invoices = await getInvoicesUseCase(
        sortOption: InvoiceSortOption.newest,
      );
      emit(BillingLoadedState(
        summary: summary,
        invoices: invoices,
      ));
    } catch (e) {
      emit(BillingErrorState('Failed to load billing data: ${e.toString()}'));
    }
  }

  Future<void> _onSearchInvoices(
    SearchInvoicesEvent event,
    Emitter<BillingState> emit,
  ) async {
    if (state is BillingLoadedState) {
      final current = state as BillingLoadedState;
      try {
        final invoices = await getInvoicesUseCase(
          searchQuery: event.query,
          statusFilter: current.activeStatusFilter,
          sortOption: current.activeSortOption,
        );
        emit(current.copyWith(
          invoices: invoices,
          searchQuery: event.query,
        ));
      } catch (e) {
        emit(BillingErrorState(e.toString()));
      }
    }
  }

  Future<void> _onFilterByStatus(
    FilterByStatusEvent event,
    Emitter<BillingState> emit,
  ) async {
    if (state is BillingLoadedState) {
      final current = state as BillingLoadedState;
      try {
        final invoices = await getInvoicesUseCase(
          searchQuery: current.searchQuery,
          statusFilter: event.status,
          sortOption: current.activeSortOption,
        );
        emit(current.copyWith(
          invoices: invoices,
          activeStatusFilter: event.status,
          clearStatusFilter: event.status == null,
        ));
      } catch (e) {
        emit(BillingErrorState(e.toString()));
      }
    }
  }

  Future<void> _onChangeSortOption(
    ChangeSortOptionEvent event,
    Emitter<BillingState> emit,
  ) async {
    if (state is BillingLoadedState) {
      final current = state as BillingLoadedState;
      try {
        final invoices = await getInvoicesUseCase(
          searchQuery: current.searchQuery,
          statusFilter: current.activeStatusFilter,
          sortOption: event.sortOption,
        );
        emit(current.copyWith(
          invoices: invoices,
          activeSortOption: event.sortOption,
        ));
      } catch (e) {
        emit(BillingErrorState(e.toString()));
      }
    }
  }
}
