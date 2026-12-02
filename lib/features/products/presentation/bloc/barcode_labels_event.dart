import 'package:equatable/equatable.dart';

abstract class BarcodeLabelsEvent extends Equatable {
  const BarcodeLabelsEvent();

  @override
  List<Object?> get props => [];
}

class LoadBarcodeLabelsEvent extends BarcodeLabelsEvent {
  final String? preselectedProductId;

  const LoadBarcodeLabelsEvent({this.preselectedProductId});

  @override
  List<Object?> get props => [preselectedProductId];
}

class SearchBarcodeLabelsEvent extends BarcodeLabelsEvent {
  final String query;

  const SearchBarcodeLabelsEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class FilterBarcodeLabelsCategoryEvent extends BarcodeLabelsEvent {
  final String category;

  const FilterBarcodeLabelsCategoryEvent(this.category);

  @override
  List<Object?> get props => [category];
}

class ToggleBarcodeLabelSelectionEvent extends BarcodeLabelsEvent {
  final String productId;

  const ToggleBarcodeLabelSelectionEvent(this.productId);

  @override
  List<Object?> get props => [productId];
}

class SelectAllBarcodeLabelsEvent extends BarcodeLabelsEvent {
  final bool? selectAll;

  const SelectAllBarcodeLabelsEvent({this.selectAll});

  @override
  List<Object?> get props => [selectAll];
}

class UpdateBarcodeLabelCopiesEvent extends BarcodeLabelsEvent {
  final String productId;
  final int copies;

  const UpdateBarcodeLabelCopiesEvent({
    required this.productId,
    required this.copies,
  });

  @override
  List<Object?> get props => [productId, copies];
}

class GenerateMissingBarcodesEvent extends BarcodeLabelsEvent {
  const GenerateMissingBarcodesEvent();
}

class PrintBarcodeLabelsEvent extends BarcodeLabelsEvent {
  const PrintBarcodeLabelsEvent();
}

class ShareBarcodeLabelsPdfEvent extends BarcodeLabelsEvent {
  const ShareBarcodeLabelsPdfEvent();
}
