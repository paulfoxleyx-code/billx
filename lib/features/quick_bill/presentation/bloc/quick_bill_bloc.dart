import 'dart:async';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/database/app_database_models.dart';
import '../../../../core/di/injection_container.dart';
import '../../../billing/domain/entities/payment_transaction_record.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../../domain/usecases/get_quick_bill_draft_usecase.dart';
import '../../domain/usecases/repeat_last_sale_usecase.dart';
import '../../domain/usecases/save_bill_draft_usecase.dart';
import '../../domain/usecases/update_payment_method_usecase.dart';
import '../../domain/usecases/update_product_quantity_usecase.dart';
import 'quick_bill_event.dart';
import 'quick_bill_state.dart';

EventTransformer<E> _droppable<E>() {
  return (events, mapper) {
    return events.transform(
      StreamTransformer.fromBind((stream) {
        late final StreamController<E> controller;
        var busy = false;
        StreamSubscription<E>? outerSub;
        StreamSubscription<E>? innerSub;

        controller = StreamController<E>(
          sync: true,
          onCancel: () async {
            await innerSub?.cancel();
            await outerSub?.cancel();
          },
        );

        outerSub = stream.listen(
          (event) {
            if (busy) return;
            busy = true;
            innerSub = mapper(event).listen(
              controller.add,
              onError: controller.addError,
              onDone: () {
                busy = false;
              },
            );
          },
          onError: controller.addError,
          onDone: () {
            if (!busy && !controller.isClosed) {
              controller.close();
            } else {
              // Close once active inner stream completes.
              Future<void>.microtask(() async {
                while (busy) {
                  await Future<void>.delayed(const Duration(milliseconds: 1));
                }
                if (!controller.isClosed) {
                  await controller.close();
                }
              });
            }
          },
        );

        return controller.stream;
      }),
    );
  };
}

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
    on<UpdatePaymentDetailsEvent>(_onUpdatePaymentDetails);
    on<SelectCustomerEvent>(_onSelectCustomer);
    on<UpdateBillDiscountEvent>(_onUpdateBillDiscount);
    on<ChangeProductQuantityEvent>(_onChangeProductQuantity);
    on<SaveAndShareBillEvent>(
      _onSaveAndShareBill,
      transformer: _droppable<SaveAndShareBillEvent>(),
    );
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
      emit(current.copyWith(
        draft: updatedDraft,
        isSavedSuccessfully: false,
      ));
    }
  }

  void _onUpdateBillDiscount(
    UpdateBillDiscountEvent event,
    Emitter<QuickBillState> emit,
  ) {
    if (state is QuickBillLoadedState) {
      final current = state as QuickBillLoadedState;
      emit(current.copyWith(
        draft: current.draft.copyWith(discount: event.discount),
        isSavedSuccessfully: false,
      ));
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
        emit(current.copyWith(
          draft: updated,
          isSavedSuccessfully: false,
        ));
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
          quantityMilli: event.quantityMilli,
          name: event.productName,
          unitPrice: event.unitPrice,
          isService: event.isService,
          durationMinutes: event.durationMinutes,
          unit: event.unit,
        );
        emit(current.copyWith(
          draft: updated,
          isSavedSuccessfully: false,
        ));
      } on InsufficientStockException catch (e) {
        emit(current.copyWith(
          stockErrorMessage: e.message,
          stockErrorNonce: current.stockErrorNonce + 1,
        ));
      } on ExpiredStockException catch (e) {
        emit(current.copyWith(
          stockErrorMessage: e.message,
          stockErrorNonce: current.stockErrorNonce + 1,
        ));
      } catch (e) {
        emit(QuickBillErrorState(e.toString()));
      }
    }
  }

  Future<void> _onUpdatePaymentDetails(
    UpdatePaymentDetailsEvent event,
    Emitter<QuickBillState> emit,
  ) async {
    if (state is! QuickBillLoadedState) return;
    final current = state as QuickBillLoadedState;
    final cleanRef = event.paymentReference?.trim();
    final cleanNotes = event.paymentNotes?.trim();
    final updated = current.draft.copyWith(
      paymentReference:
          event.paymentReference != null && cleanRef!.isNotEmpty ? cleanRef : null,
      clearPaymentReference:
          event.paymentReference != null && cleanRef!.isEmpty,
      paymentNotes:
          event.paymentNotes != null && cleanNotes!.isNotEmpty ? cleanNotes : null,
      clearPaymentNotes: event.paymentNotes != null && cleanNotes!.isEmpty,
    );
    await saveBillDraftUseCase.repository.setDraft(updated);
    emit(current.copyWith(draft: updated, isSavedSuccessfully: false));
  }

  Future<void> _onSaveAndShareBill(
    SaveAndShareBillEvent event,
    Emitter<QuickBillState> emit,
  ) async {
    if (state is! QuickBillLoadedState) return;
    final current = state as QuickBillLoadedState;
    if (current.isSaving || current.isSavedSuccessfully) return;

    emit(current.copyWith(isSaving: true));
    try {
      var draftToSave = current.draft;
      if (event.paymentReference != null) {
        final clean = event.paymentReference!.trim();
        draftToSave = draftToSave.copyWith(
          paymentReference: clean.isEmpty ? null : clean,
          clearPaymentReference: clean.isEmpty,
        );
      }
      if (event.paymentNotes != null) {
        final clean = event.paymentNotes!.trim();
        draftToSave = draftToSave.copyWith(
          paymentNotes: clean.isEmpty ? null : clean,
          clearPaymentNotes: clean.isEmpty,
        );
      }
      if (draftToSave.paymentMethod != PaymentMethodType.credit) {
        final resolvedRef = PaymentReferenceGenerator.resolveOrGenerate(
          explicitReference: draftToSave.paymentReference,
          method: draftToSave.paymentMethod.name,
          paidAt: draftToSave.date,
        );
        draftToSave = draftToSave.copyWith(paymentReference: resolvedRef);
      } else {
        draftToSave = draftToSave.copyWith(clearPaymentReference: true);
      }

      await saveBillDraftUseCase(draftToSave);
      await InjectionContainer.paymentHistoryRepository.recordQuickBillPayment(
        draftToSave,
        resolvedReference: draftToSave.paymentReference,
      );
      final emptyDraft = await getQuickBillDraftUseCase();
      emit(current.copyWith(
        draft: emptyDraft,
        isSaving: false,
        isSavedSuccessfully: true,
      ));
    } on InsufficientStockException catch (e) {
      emit(current.copyWith(
        isSaving: false,
        isSavedSuccessfully: false,
        stockErrorMessage: e.message,
        stockErrorNonce: current.stockErrorNonce + 1,
      ));
    } on ExpiredStockException catch (e) {
      emit(current.copyWith(
        isSaving: false,
        isSavedSuccessfully: false,
        stockErrorMessage: e.message,
        stockErrorNonce: current.stockErrorNonce + 1,
      ));
    } catch (e) {
      emit(current.copyWith(
        isSaving: false,
        isSavedSuccessfully: false,
        stockErrorMessage: e.toString(),
        stockErrorNonce: current.stockErrorNonce + 1,
      ));
    }
  }

  Future<void> _onResetQuickBill(
    ResetQuickBillEvent event,
    Emitter<QuickBillState> emit,
  ) async {
    try {
      await saveBillDraftUseCase.repository
          .resetDraft(invoiceNumber: event.invoiceNumber);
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
