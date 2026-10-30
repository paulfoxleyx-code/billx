import '../../domain/entities/business_entity.dart';

class BusinessEntityModel extends BusinessEntity {
  const BusinessEntityModel({
    required super.name,
    required super.initials,
    required super.gstin,
    super.address = '',
  });

  factory BusinessEntityModel.fromJson(Map<String, dynamic> json) {
    return BusinessEntityModel(
      name: json['name'] as String,
      initials: json['initials'] as String,
      gstin: json['gstin'] as String,
      address: json['address'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'initials': initials,
      'gstin': gstin,
      'address': address,
    };
  }
}
