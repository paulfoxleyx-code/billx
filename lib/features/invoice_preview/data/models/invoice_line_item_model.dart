import '../../domain/entities/invoice_line_item.dart';

class InvoiceLineItemModel extends InvoiceLineItem {
  const InvoiceLineItemModel({
    required super.name,
    required super.quantity,
    super.quantityMilli,
    super.unit,
    required super.rate,
    required super.amount,
    super.hsnSac,
    super.gstRate,
    super.taxAmount,
  });

  factory InvoiceLineItemModel.fromJson(Map<String, dynamic> json) {
    return InvoiceLineItemModel(
      name: json['name'] as String,
      quantity: json['quantity'] as int,
      quantityMilli: (json['quantityMilli'] as num?)?.toInt(),
      unit: json['unit'] as String?,
      rate: (json['rate'] as num).toDouble(),
      amount: (json['amount'] as num).toDouble(),
      hsnSac: json['hsnSac'] as String?,
      gstRate: (json['gstRate'] as num?)?.toDouble(),
      taxAmount: (json['taxAmount'] as num?)?.toDouble(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'quantity': quantity,
      'quantityMilli': quantityMilli,
      'unit': unit,
      'rate': rate,
      'amount': amount,
      'hsnSac': hsnSac,
      'gstRate': gstRate,
      'taxAmount': taxAmount,
    };
  }
}
