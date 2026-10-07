import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/usecases/get_quick_bill_draft_usecase.dart';
import '../../domain/usecases/repeat_last_sale_usecase.dart';
import '../../domain/usecases/save_bill_draft_usecase.dart';
import '../../domain/usecases/update_payment_method_usecase.dart';
import '../../domain/usecases/update_product_quantity_usecase.dart';
import 'quick_bill_event.dart';
import 'quick_bill_state.dart';

class QuickBillBloc extends Bloc<QuickBillEvent, QuickBillState> {
  final GetQuickBillDraftUseCase getQuickBillDraftUseCase;
  final UpdatePaymentMethodUseCase updatePaymentMethodUseCase;
  final UpdateProductQuantityUseCase updateProductQuantityUseCase;
  final SaveBillDraftUseCase saveBillDraftUseCase;
  final RepeatLastSaleUseCase? repeatLastSaleUseCase;

  QuickBillBloc({
    required this.getQuickBillDraftUseCase,
    required this.updatePaymentMethodUseCase,
    required this.updateProductQuantityUseCase,
    required this.saveBillDraftUseCase,
    this.repeatLastSaleUseCase,
  }) : super(const QuickBillInitialState()) {
    on<LoadQuickBillEvent>(_onLoadQuickBill);
    on<SelectPaymentMethodEvent>(_onSelectPaymentMethod);
    on<SelectCustomerEvent>(_onSelectCustomer);
    on<UpdateBillDiscountEvent>(_onUpdateBillDiscount);
    on<ChangeProductQuantityEvent>(_onChangeProductQuantity);
    on<SaveAndShareBillEvent>(_onSaveAndShareBill);
    on<RepeatLastSaleEvent>(_onRepeatLastSale);
    on<SetBillDraftEvent>(_onSetBillDraft);
    on<ResetQuickBillEvent>(_onResetQuickBill);
  }

  void _onSelectCustomer(
    SelectCustomerEvent event,
    Emitter<QuickBillState> emit,
  ) {
    if (state is QuickBillLoadedState) {
      final current = state as QuickBillLoadedState;
      final updatedDraft = current.draft.copyWith(customer: event.customer);
      emit(current.copyWith(draft: updatedDraft));
    }
  }

  void _onUpdateBillDiscount(
    UpdateBillDiscountEvent event,
    Emitter<QuickBillState> emit,
  ) {
    if (state is QuickBillLoadedState) {
      final current = state as QuickBillLoadedState;
      emit(current.copyWith(draft: current.draft.copyWith(discount: event.discount)));
    }
  }

  Future<void> _onLoadQuickBill(
    LoadQuickBillEvent event,
    Emitter<QuickBillState> emit,
  ) async {
    emit(const QuickBillLoadingState());
    try {
      final draft = await getQuickBillDraftUseCase();
      emit(QuickBillLoadedState(draft: draft));
    } catch (e) {
      emit(QuickBillErrorState(e.toString()));
    }
  }

  Future<void> _onSelectPaymentMethod(
    SelectPaymentMethodEvent event,
    Emitter<QuickBillState> emit,
  ) async {
    if (state is QuickBillLoadedState) {
      final current = state as QuickBillLoadedState;
      try {
        final updated = await updatePaymentMethodUseCase(event.method);
        emit(current.copyWith(draft: updated));
      } catch (e) {
        emit(QuickBillErrorState(e.toString()));
      }
    }
  }

  Future<void> _onChangeProductQuantity(
    ChangeProductQuantityEvent event,
    Emitter<QuickBillState> emit,
  ) async {
    if (state is QuickBillLoadedState) {
      final current = state as QuickBillLoadedState;
      try {
        final updated = await updateProductQuantityUseCase(
          productId: event.productId,
          quantity: event.quantity,
          name: event.productName,
          unitPrice: event.unitPrice,
          isService: event.isService,
          durationMinutes: event.durationMinutes,
          unit: event.unit,
        );
        emit(current.copyWith(draft: updated));
      } catch (e) {
        emit(QuickBillErrorState(e.toString()));
      }
    }
  }

  Future<void> _onSaveAndShareBill(
    SaveAndShareBillEvent event,
    Emitter<QuickBillState> emit,
  ) async {
    if (state is QuickBillLoadedState) {
      final current = state as QuickBillLoadedState;
      emit(current.copyWith(isSaving: true));
      try {
        await saveBillDraftUseCase(current.draft);
        final emptyDraft = await getQuickBillDraftUseCase();
        emit(current.copyWith(
          draft: emptyDraft,
          isSaving: false,
          isSavedSuccessfully: true,
        ));
      } catch (e) {
        emit(current.copyWith(isSaving: false));
      }
    }
  }

  Future<void> _onResetQuickBill(
    ResetQuickBillEvent event,
    Emitter<QuickBillState> emit,
  ) async {
    try {
      await saveBillDraftUseCase.repository.resetDraft(invoiceNumber: event.invoiceNumber);
      final draft = await getQuickBillDraftUseCase();
      emit(QuickBillLoadedState(draft: draft));
    } catch (e) {
      emit(QuickBillErrorState(e.toString()));
    }
  }

  Future<void> _onRepeatLastSale(
    RepeatLastSaleEvent event,
    Emitter<QuickBillState> emit,
  ) async {
    emit(const QuickBillLoadingState());
    try {
      final useCase = repeatLastSaleUseCase ??
          RepeatLastSaleUseCase(saveBillDraftUseCase.repository);
      final draft = await useCase(event.sale);
      emit(QuickBillLoadedState(draft: draft));
    } catch (e) {
      emit(QuickBillErrorState(e.toString()));
    }
  }

  void _onSetBillDraft(
    SetBillDraftEvent event,
    Emitter<QuickBillState> emit,
  ) {
    emit(QuickBillLoadedState(draft: event.draft));
  }
}
