import '../../domain/entities/quick_bill_draft.dart';
import 'bill_product_item_model.dart';
import 'customer_selection_model.dart';

class QuickBillDraftModel extends QuickBillDraft {
  const QuickBillDraftModel({
    required super.invoiceNumber,
    required super.date,
    required super.customer,
    required super.products,
    required super.paymentMethod,
    super.paymentReference,
    super.paymentNotes,
    super.discount,
    super.gstPercentage,
    super.taxPricingMode,
    super.sellerState,
    super.placeOfSupply,
    super.countryCode,
    super.currency,
  });

  factory QuickBillDraftModel.fromJson(Map<String, dynamic> json) {
    return QuickBillDraftModel(
      invoiceNumber: json['invoiceNumber'] as String,
      date: DateTime.parse(json['date'] as String),
      customer: CustomerSelectionModel.fromJson(
          json['customer'] as Map<String, dynamic>),
      products: (json['products'] as List<dynamic>)
          .map((e) => BillProductItemModel.fromJson(e as Map<String, dynamic>))
          .toList(),
      paymentMethod: _parsePaymentMethod(json['paymentMethod'] as String),
      discount: (json['discount'] as num?)?.toDouble() ?? 0.0,
      paymentReference: json['paymentReference'] as String?,
      paymentNotes: json['paymentNotes'] as String?,
      gstPercentage: (json['gstPercentage'] as num?)?.toDouble() ?? 18.0,
      taxPricingMode: json['taxPricingMode'] as String? ?? 'exclusive',
      sellerState: json['sellerState'] as String?,
      placeOfSupply: json['placeOfSupply'] as String?,
      countryCode: json['countryCode'] as String? ?? 'IN',
      currency: json['currency'] as String? ?? 'INR',
    );
  }

  static PaymentMethodType _parsePaymentMethod(String method) {
    switch (method.toLowerCase()) {
      case 'upi':
        return PaymentMethodType.upi;
      case 'credit':
        return PaymentMethodType.credit;
      case 'cash':
      default:
        return PaymentMethodType.cash;
    }
  }

  Map<String, dynamic> toJson() {
    return {
      'invoiceNumber': invoiceNumber,
      'date': date.toIso8601String(),
      'customer': (customer as CustomerSelectionModel).toJson(),
      'products': products
          .map((e) => (e as BillProductItemModel).toJson())
          .toList(),
      'paymentMethod': paymentMethod.name,
      if (paymentReference != null) 'paymentReference': paymentReference,
      if (paymentNotes != null) 'paymentNotes': paymentNotes,
      'discount': discount,
      'gstPercentage': gstPercentage,
      'taxPricingMode': taxPricingMode,
      'sellerState': sellerState,
      'placeOfSupply': placeOfSupply,
      'countryCode': countryCode,
      'currency': currency,
    };
  }
}
