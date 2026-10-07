import 'package:equatable/equatable.dart';

/// Customer entity for the bill.
class CustomerSelection extends Equatable {
  final String id;
  final String name;
  final String description;
  final bool isWalkIn;

  const CustomerSelection({
    required this.id,
    required this.name,
    required this.description,
    this.isWalkIn = true,
  });

  @override
  List<Object?> get props => [id, name, description, isWalkIn];
}
