import '../../domain/entities/recent_bill.dart';

class RecentBillModel extends RecentBill {
  const RecentBillModel({
    required super.id,
    required super.clientName,
    required super.invoiceNumber,
    required super.date,
    required super.amount,
    required super.status,
  });

  factory RecentBillModel.fromJson(Map<String, dynamic> json) {
    return RecentBillModel(
      id: json['id'] as String,
      clientName: json['clientName'] as String,
      invoiceNumber: json['invoiceNumber'] as String,
      date: DateTime.parse(json['date'] as String),
      amount: (json['amount'] as num).toDouble(),
      status: (json['status'] == 'paid')
          ? BillPaymentStatus.paid
          : BillPaymentStatus.pending,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'clientName': clientName,
      'invoiceNumber': invoiceNumber,
      'date': date.toIso8601String(),
      'amount': amount,
      'status': status == BillPaymentStatus.paid ? 'paid' : 'pending',
    };
  }
}
