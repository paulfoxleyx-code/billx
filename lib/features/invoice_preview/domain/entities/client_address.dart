import 'package:equatable/equatable.dart';

/// Represents client / party information on the invoice.
class ClientAddress extends Equatable {
  final String clientName;
  final String? businessName;
  final String address;
  final String? phone;
  final DateTime invoiceDate;

  const ClientAddress({
    required this.clientName,
    this.businessName,
    required this.address,
    this.phone,
    required this.invoiceDate,
  });

  @override
  List<Object?> get props => [clientName, businessName, address, phone, invoiceDate];
}
