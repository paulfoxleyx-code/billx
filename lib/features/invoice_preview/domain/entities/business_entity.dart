import 'package:equatable/equatable.dart';

/// Represents the billing business/issuer (e.g., Ananya Stores).
class BusinessEntity extends Equatable {
  final String name;
  final String initials;
  final String gstin;

  const BusinessEntity({
    required this.name,
    required this.initials,
    required this.gstin,
  });

  @override
  List<Object?> get props => [name, initials, gstin];
}
