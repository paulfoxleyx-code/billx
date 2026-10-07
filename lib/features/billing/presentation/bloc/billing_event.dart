import 'package:equatable/equatable.dart';
import '../../domain/entities/invoice_item.dart';

abstract class BillingEvent extends Equatable {
  const BillingEvent();

  @override
  List<Object?> get props => [];
}

class LoadBillingDataEvent extends BillingEvent {
  const LoadBillingDataEvent();
}

class SearchInvoicesEvent extends BillingEvent {
  final String query;

  const SearchInvoicesEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class FilterByStatusEvent extends BillingEvent {
  final InvoiceStatus? status; // null means 'All'

  const FilterByStatusEvent(this.status);

  @override
  List<Object?> get props => [status];
}

class ChangeSortOptionEvent extends BillingEvent {
  final InvoiceSortOption sortOption;

  const ChangeSortOptionEvent(this.sortOption);

  @override
  List<Object?> get props => [sortOption];
}
