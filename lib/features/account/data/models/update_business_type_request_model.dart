import 'package:equatable/equatable.dart';

/// Request model representing payload for updating business type and category:
/// PUT /api/v1/account/business-type
class UpdateBusinessTypeRequestModel extends Equatable {
  final String businessType; // "vendor" | "services" | "both"
  final String businessCategory;
  final bool isCustomCategory;

  const UpdateBusinessTypeRequestModel({
    required this.businessType,
    required this.businessCategory,
    this.isCustomCategory = false,
  });

  Map<String, dynamic> toJson() => {
        'businessType': businessType,
        'businessCategory': businessCategory.trim(),
        'isCustomCategory': isCustomCategory,
      };

  factory UpdateBusinessTypeRequestModel.fromJson(Map<String, dynamic> json) {
    return UpdateBusinessTypeRequestModel(
      businessType: json['businessType'] as String? ?? 'services',
      businessCategory: json['businessCategory'] as String? ?? '',
      isCustomCategory: json['isCustomCategory'] as bool? ?? false,
    );
  }

  @override
  List<Object?> get props => [businessType, businessCategory, isCustomCategory];
}
