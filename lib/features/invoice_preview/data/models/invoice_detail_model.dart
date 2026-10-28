import '../../domain/entities/invoice_detail.dart';
import 'business_entity_model.dart';
import 'client_address_model.dart';
import 'invoice_line_item_model.dart';

class InvoiceDetailModel extends InvoiceDetail {
  const InvoiceDetailModel({
    required super.invoiceNumber,
    super.orderNumber,
    required super.issuer,
    required super.client,
    required super.items,
    required super.subtotal,
    required super.discount,
    required super.gstPercentage,
    required super.gstAmount,
    required super.total,
    required super.isPaid,
    required super.paymentMethod,
    required super.paymentDate,
    required super.note,
  });

  factory InvoiceDetailModel.fromJson(Map<String, dynamic> json) {
    return InvoiceDetailModel(
      invoiceNumber: json['invoiceNumber'] as String,
      orderNumber: json['orderNumber'] as String?,
      issuer: BusinessEntityModel.fromJson(json['issuer'] as Map<String, dynamic>),
      client: ClientAddressModel.fromJson(json['client'] as Map<String, dynamic>),
      items: (json['items'] as List<dynamic>)
          .map((i) => InvoiceLineItemModel.fromJson(i as Map<String, dynamic>))
          .toList(),
      subtotal: (json['subtotal'] as num).toDouble(),
      discount: (json['discount'] as num).toDouble(),
      gstPercentage: (json['gstPercentage'] as num).toDouble(),
      gstAmount: (json['gstAmount'] as num).toDouble(),
      total: (json['total'] as num).toDouble(),
      isPaid: json['isPaid'] as bool,
      paymentMethod: json['paymentMethod'] as String,
      paymentDate: DateTime.parse(json['paymentDate'] as String),
      note: json['note'] as String,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'invoiceNumber': invoiceNumber,
      'orderNumber': orderNumber,
      'issuer': (issuer as BusinessEntityModel).toJson(),
      'client': (client as ClientAddressModel).toJson(),
      'items': items.map((i) => (i as InvoiceLineItemModel).toJson()).toList(),
      'subtotal': subtotal,
      'discount': discount,
      'gstPercentage': gstPercentage,
      'gstAmount': gstAmount,
      'total': total,
      'isPaid': isPaid,
      'paymentMethod': paymentMethod,
      'paymentDate': paymentDate.toIso8601String(),
      'note': note,
    };
  }
}
