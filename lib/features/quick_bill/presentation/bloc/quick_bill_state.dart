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

  const QuickBillLoadedState({
    required this.draft,
    this.isSaving = false,
    this.isSavedSuccessfully = false,
  });

  QuickBillLoadedState copyWith({
    QuickBillDraft? draft,
    bool? isSaving,
    bool? isSavedSuccessfully,
  }) {
    return QuickBillLoadedState(
      draft: draft ?? this.draft,
      isSaving: isSaving ?? this.isSaving,
      isSavedSuccessfully: isSavedSuccessfully ?? this.isSavedSuccessfully,
    );
  }

  @override
  List<Object?> get props => [draft, isSaving, isSavedSuccessfully];
}

class QuickBillErrorState extends QuickBillState {
  final String message;

  const QuickBillErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
