import 'package:equatable/equatable.dart';
import '../../domain/entities/billing_summary.dart';
import '../../domain/entities/invoice_item.dart';

abstract class BillingState extends Equatable {
  const BillingState();

  @override
  List<Object?> get props => [];
}

class BillingInitialState extends BillingState {
  const BillingInitialState();
}

class BillingLoadingState extends BillingState {
  const BillingLoadingState();
}

class BillingLoadedState extends BillingState {
  final BillingSummary summary;
  final List<InvoiceItem> invoices;
  final String searchQuery;
  final InvoiceStatus? activeStatusFilter;
  final InvoiceSortOption activeSortOption;

  const BillingLoadedState({
    required this.summary,
    required this.invoices,
    this.searchQuery = '',
    this.activeStatusFilter,
    this.activeSortOption = InvoiceSortOption.newest,
  });

  BillingLoadedState copyWith({
    BillingSummary? summary,
    List<InvoiceItem>? invoices,
    String? searchQuery,
    InvoiceStatus? activeStatusFilter,
    bool clearStatusFilter = false,
    InvoiceSortOption? activeSortOption,
  }) {
    return BillingLoadedState(
      summary: summary ?? this.summary,
      invoices: invoices ?? this.invoices,
      searchQuery: searchQuery ?? this.searchQuery,
      activeStatusFilter: clearStatusFilter
          ? null
          : (activeStatusFilter ?? this.activeStatusFilter),
      activeSortOption: activeSortOption ?? this.activeSortOption,
    );
  }

  @override
  List<Object?> get props => [
        summary,
        invoices,
        searchQuery,
        activeStatusFilter,
        activeSortOption,
      ];
}

class BillingErrorState extends BillingState {
  final String message;

  const BillingErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
