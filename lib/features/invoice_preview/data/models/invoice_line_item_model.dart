import '../../domain/entities/invoice_line_item.dart';

class InvoiceLineItemModel extends InvoiceLineItem {
  const InvoiceLineItemModel({
    required super.name,
    required super.quantity,
    required super.rate,
    required super.amount,
  });

  factory InvoiceLineItemModel.fromJson(Map<String, dynamic> json) {
    return InvoiceLineItemModel(
      name: json['name'] as String,
      quantity: json['quantity'] as int,
      rate: (json['rate'] as num).toDouble(),
      amount: (json['amount'] as num).toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'quantity': quantity,
      'rate': rate,
      'amount': amount,
    };
  }
}
