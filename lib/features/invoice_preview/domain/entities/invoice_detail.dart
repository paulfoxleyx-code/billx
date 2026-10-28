import 'package:equatable/equatable.dart';
import 'business_entity.dart';
import 'client_address.dart';
import 'invoice_line_item.dart';

/// Complete aggregate domain entity for an invoice in preview mode.
class InvoiceDetail extends Equatable {
  final String invoiceNumber;
  final String? orderNumber;
  final BusinessEntity issuer;
  final ClientAddress client;
  final List<InvoiceLineItem> items;
  final double subtotal;
  final double discount;
  final double gstPercentage;
  final double gstAmount;
  final double total;
  final bool isPaid;
  final String paymentMethod;
  final DateTime paymentDate;
  final String note;

  const InvoiceDetail({
    required this.invoiceNumber,
    this.orderNumber,
    required this.issuer,
    required this.client,
    required this.items,
    required this.subtotal,
    required this.discount,
    required this.gstPercentage,
    required this.gstAmount,
    required this.total,
    required this.isPaid,
    required this.paymentMethod,
    required this.paymentDate,
    required this.note,
  });

  InvoiceDetail copyWith({
    String? invoiceNumber,
    String? orderNumber,
    BusinessEntity? issuer,
    ClientAddress? client,
    List<InvoiceLineItem>? items,
    double? subtotal,
    double? discount,
    double? gstPercentage,
    double? gstAmount,
    double? total,
    bool? isPaid,
    String? paymentMethod,
    DateTime? paymentDate,
    String? note,
  }) {
    return InvoiceDetail(
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      orderNumber: orderNumber ?? this.orderNumber,
      issuer: issuer ?? this.issuer,
      client: client ?? this.client,
      items: items ?? this.items,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      gstPercentage: gstPercentage ?? this.gstPercentage,
      gstAmount: gstAmount ?? this.gstAmount,
      total: total ?? this.total,
      isPaid: isPaid ?? this.isPaid,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      paymentDate: paymentDate ?? this.paymentDate,
      note: note ?? this.note,
    );
  }

  @override
  List<Object?> get props => [
        invoiceNumber,
        orderNumber,
        issuer,
        client,
        items,
        subtotal,
        discount,
        gstPercentage,
        gstAmount,
        total,
        isPaid,
        paymentMethod,
        paymentDate,
        note,
      ];
}
