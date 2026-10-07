import 'package:equatable/equatable.dart';
import 'bill_product_item.dart';
import 'customer_selection.dart';

enum PaymentMethodType {
  cash,
  upi,
  credit,
}

/// Aggregate entity for the quick counter bill draft.
class QuickBillDraft extends Equatable {
  final String invoiceNumber;
  final DateTime date;
  final CustomerSelection customer;
  final List<BillProductItem> products;
  final PaymentMethodType paymentMethod;
  final double discount;
  final double gstPercentage;

  const QuickBillDraft({
    required this.invoiceNumber,
    required this.date,
    required this.customer,
    required this.products,
    required this.paymentMethod,
    this.discount = 0.0,
    this.gstPercentage = 18.0,
  });

  double get subtotal =>
      products.fold(0.0, (sum, item) => sum + item.lineTotal);

  double get gstAmount => (subtotal - discount) * (gstPercentage / 100);

  double get grandTotal => (subtotal - discount) + gstAmount;

  QuickBillDraft copyWith({
    String? invoiceNumber,
    DateTime? date,
    CustomerSelection? customer,
    List<BillProductItem>? products,
    PaymentMethodType? paymentMethod,
    double? discount,
    double? gstPercentage,
  }) {
    return QuickBillDraft(
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      date: date ?? this.date,
      customer: customer ?? this.customer,
      products: products ?? this.products,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      discount: discount ?? this.discount,
      gstPercentage: gstPercentage ?? this.gstPercentage,
    );
  }

  @override
  List<Object?> get props => [
        invoiceNumber,
        date,
        customer,
        products,
        paymentMethod,
        discount,
        gstPercentage,
      ];
}
