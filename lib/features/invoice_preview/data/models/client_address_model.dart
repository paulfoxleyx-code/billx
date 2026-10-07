import '../../domain/entities/client_address.dart';

class ClientAddressModel extends ClientAddress {
  const ClientAddressModel({
    required super.clientName,
    required super.address,
    required super.invoiceDate,
  });

  factory ClientAddressModel.fromJson(Map<String, dynamic> json) {
    return ClientAddressModel(
      clientName: json['clientName'] as String,
      address: json['address'] as String,
      invoiceDate: DateTime.parse(json['invoiceDate'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'clientName': clientName,
      'address': address,
      'invoiceDate': invoiceDate.toIso8601String(),
    };
  }
}
