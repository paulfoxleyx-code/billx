import 'package:equatable/equatable.dart';
import '../../domain/entities/quick_bill_draft.dart';

abstract class QuickBillState extends Equatable {
  const QuickBillState();

  @override
  List<Object?> get props => [];
}

class QuickBillInitialState extends QuickBillState {
  const QuickBillInitialState();
}

class QuickBillLoadingState extends QuickBillState {
  const QuickBillLoadingState();
}

class QuickBillLoadedState extends QuickBillState {
  final QuickBillDraft draft;
  final bool isSaving;
  final bool isSavedSuccessfully;
  final String? stockErrorMessage;
  final int stockErrorNonce;

  const QuickBillLoadedState({
    required this.draft,
    this.isSaving = false,
    this.isSavedSuccessfully = false,
    this.stockErrorMessage,
    this.stockErrorNonce = 0,
  });

  QuickBillLoadedState copyWith({
    QuickBillDraft? draft,
    bool? isSaving,
    bool? isSavedSuccessfully,
    String? stockErrorMessage,
    int? stockErrorNonce,
  }) {
    return QuickBillLoadedState(
      draft: draft ?? this.draft,
      isSaving: isSaving ?? this.isSaving,
      isSavedSuccessfully: isSavedSuccessfully ?? this.isSavedSuccessfully,
      stockErrorMessage: stockErrorMessage,
      stockErrorNonce: stockErrorNonce ?? this.stockErrorNonce,
    );
  }

  @override
  List<Object?> get props => [
        draft,
        isSaving,
        isSavedSuccessfully,
        stockErrorMessage,
        stockErrorNonce,
      ];
}

class QuickBillErrorState extends QuickBillState {
  final String message;

  const QuickBillErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
