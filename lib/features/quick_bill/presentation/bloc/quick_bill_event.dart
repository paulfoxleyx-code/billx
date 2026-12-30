import 'package:equatable/equatable.dart';
import '../../domain/entities/customer_selection.dart';
import '../../domain/entities/quick_bill_draft.dart';

abstract class QuickBillEvent extends Equatable {
  const QuickBillEvent();

  @override
  List<Object?> get props => [];
}

class LoadQuickBillEvent extends QuickBillEvent {
  const LoadQuickBillEvent();
}

class SelectPaymentMethodEvent extends QuickBillEvent {
  final PaymentMethodType method;

  const SelectPaymentMethodEvent(this.method);

  @override
  List<Object?> get props => [method];
}

class SelectCustomerEvent extends QuickBillEvent {
  final CustomerSelection customer;

  const SelectCustomerEvent(this.customer);

  @override
  List<Object?> get props => [customer];
}

class UpdateBillDiscountEvent extends QuickBillEvent {
  final double discount;

  const UpdateBillDiscountEvent(this.discount);

  @override
  List<Object?> get props => [discount];
}

class ChangeProductQuantityEvent extends QuickBillEvent {
  final String productId;
  final int quantity;
  final int? quantityMilli;
  final String? productName;
  final double? unitPrice;
  final bool? isService;
  final int? durationMinutes;
  final String? unit;

  const ChangeProductQuantityEvent({
    required this.productId,
    required this.quantity,
    this.quantityMilli,
    this.productName,
    this.unitPrice,
    this.isService,
    this.durationMinutes,
    this.unit,
  });

  @override
  List<Object?> get props => [
        productId,
        quantity,
        quantityMilli,
        productName,
        unitPrice,
        isService,
        durationMinutes,
        unit,
      ];
}

class UpdatePaymentDetailsEvent extends QuickBillEvent {
  final String? paymentReference;
  final String? paymentNotes;

  const UpdatePaymentDetailsEvent({
    this.paymentReference,
    this.paymentNotes,
  });

  @override
  List<Object?> get props => [paymentReference, paymentNotes];
}

class SaveAndShareBillEvent extends QuickBillEvent {
  final String? paymentReference;
  final String? paymentNotes;

  const SaveAndShareBillEvent({
    this.paymentReference,
    this.paymentNotes,
  });

  @override
  List<Object?> get props => [paymentReference, paymentNotes];
}

/// Triggered when user taps "Repeat last sale" to populate with previous sale's items & customer.
class RepeatLastSaleEvent extends QuickBillEvent {
  final QuickBillDraft? sale;

  const RepeatLastSaleEvent({this.sale});

  @override
  List<Object?> get props => [sale];
}

class SetBillDraftEvent extends QuickBillEvent {
  final QuickBillDraft draft;

  const SetBillDraftEvent(this.draft);

  @override
  List<Object?> get props => [draft];
}

class ResetQuickBillEvent extends QuickBillEvent {
  final String? invoiceNumber;

  const ResetQuickBillEvent({this.invoiceNumber});

  @override
  List<Object?> get props => [invoiceNumber];
}

