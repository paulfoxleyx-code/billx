import '../../domain/entities/invoice_item.dart';

class InvoiceItemModel extends InvoiceItem {
  const InvoiceItemModel({
    required super.id,
    required super.clientName,
    required super.invoiceNumber,
    required super.dateTime,
    required super.amount,
    required super.status,
    super.dueDate,
    super.amountPaid,
  });

  factory InvoiceItemModel.fromJson(Map<String, dynamic> json) {
    return InvoiceItemModel(
      id: json['id'] as String,
      clientName: json['clientName'] as String,
      invoiceNumber: json['invoiceNumber'] as String,
      dateTime: DateTime.parse(json['dateTime'] as String),
      amount: (json['amount'] as num).toDouble(),
      status: _parseStatus(json['status'] as String),
      dueDate: json['dueDate'] != null
          ? DateTime.tryParse(json['dueDate'] as String)
          : null,
      amountPaid: (json['amountPaid'] as num?)?.toDouble(),
    );
  }

  static InvoiceStatus _parseStatus(String status) {
    switch (status.toLowerCase().trim()) {
      case 'paid':
        return InvoiceStatus.paid;
      case 'pending':
        return InvoiceStatus.pending;
      case 'partially_paid':
      case 'partiallypaid':
        return InvoiceStatus.partiallyPaid;
      case 'overdue':
        return InvoiceStatus.overdue;
      default:
        return InvoiceStatus.paid;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'clientName': clientName,
      'invoiceNumber': invoiceNumber,
      'dateTime': dateTime.toIso8601String(),
      'amount': amount,
      'status': status.name,
      if (dueDate != null) 'dueDate': dueDate!.toIso8601String(),
      if (amountPaid != null) 'amountPaid': amountPaid,
    };
  }
}
