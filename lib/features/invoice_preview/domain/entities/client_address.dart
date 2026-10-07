import 'package:equatable/equatable.dart';

/// Represents client / party information on the invoice.
class ClientAddress extends Equatable {
  final String clientName;
  final String address;
  final DateTime invoiceDate;

  const ClientAddress({
    required this.clientName,
    required this.address,
    required this.invoiceDate,
  });

  @override
  List<Object?> get props => [clientName, address, invoiceDate];
}
