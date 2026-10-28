import '../../domain/entities/client_address.dart';

class ClientAddressModel extends ClientAddress {
  const ClientAddressModel({
    required super.clientName,
    super.businessName,
    required super.address,
    super.phone,
    required super.invoiceDate,
  });

  factory ClientAddressModel.fromJson(Map<String, dynamic> json) {
    return ClientAddressModel(
      clientName: json['clientName'] as String,
      businessName: json['businessName'] as String?,
      address: json['address'] as String,
      phone: json['phone'] as String? ?? json['mobileNumber'] as String?,
      invoiceDate: DateTime.parse(json['invoiceDate'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'clientName': clientName,
      'businessName': businessName,
      'address': address,
      'phone': phone,
      'invoiceDate': invoiceDate.toIso8601String(),
    };
  }
}
