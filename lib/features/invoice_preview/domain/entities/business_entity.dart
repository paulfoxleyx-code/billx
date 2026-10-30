import 'package:equatable/equatable.dart';

/// Represents the billing business/issuer.
class BusinessEntity extends Equatable {
  final String name;
  final String initials;
  final String gstin;
  final String address;

  const BusinessEntity({
    required this.name,
    required this.initials,
    required this.gstin,
    this.address = '',
  });

  @override
  List<Object?> get props => [name, initials, gstin, address];
}
