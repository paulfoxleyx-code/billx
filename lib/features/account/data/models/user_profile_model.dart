import '../../domain/entities/user_profile.dart';

class UserProfileModel extends UserProfile {
  const UserProfileModel({
    required super.id,
    required super.name,
    required super.storeName,
    required super.initials,
    required super.phoneNumber,
    required super.email,
    required super.gstin,
    required super.address,
    required super.upiId,
    super.photoPath,
    super.domain,
    super.role,
    super.additionalPhoneNumbers,
  });

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      id: json['id'] as String,
      name: json['name'] as String,
      storeName: json['storeName'] as String,
      initials: json['initials'] as String,
      phoneNumber: json['phoneNumber'] as String,
      email: json['email'] as String,
      gstin: json['gstin'] as String,
      address: json['address'] as String,
      upiId: json['upiId'] as String,
      photoPath: json['photoPath'] as String?,
      domain: (json['domain'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'Business Owner',
      additionalPhoneNumbers: (json['additionalPhoneNumbers'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'storeName': storeName,
      'initials': initials,
      'phoneNumber': phoneNumber,
      'email': email,
      'gstin': gstin,
      'address': address,
      'upiId': upiId,
      'photoPath': photoPath,
      'domain': domain,
      'role': role,
      'additionalPhoneNumbers': additionalPhoneNumbers,
    };
  }

  factory UserProfileModel.fromEntity(UserProfile entity) {
    return UserProfileModel(
      id: entity.id,
      name: entity.name,
      storeName: entity.storeName,
      initials: entity.initials,
      phoneNumber: entity.phoneNumber,
      email: entity.email,
      gstin: entity.gstin,
      address: entity.address,
      upiId: entity.upiId,
      photoPath: entity.photoPath,
      domain: entity.domain,
      role: entity.role,
      additionalPhoneNumbers: entity.additionalPhoneNumbers,
    );
  }
}
