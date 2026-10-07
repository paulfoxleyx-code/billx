import '../../domain/entities/customer_selection.dart';

class CustomerSelectionModel extends CustomerSelection {
  const CustomerSelectionModel({
    required super.id,
    required super.name,
    required super.description,
    super.isWalkIn,
  });

  factory CustomerSelectionModel.fromJson(Map<String, dynamic> json) {
    return CustomerSelectionModel(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      isWalkIn: json['isWalkIn'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'isWalkIn': isWalkIn,
    };
  }
}
