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
      id: (json['id'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Your Store',
      storeName: (json['storeName'] as String?) ?? 'Your Store',
      initials: (json['initials'] as String?) ?? 'YS',
      phoneNumber: (json['phoneNumber'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      gstin: (json['gstin'] as String?) ?? '',
      address: (json['address'] as String?) ?? '',
      upiId: (json['upiId'] as String?) ?? '',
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

  @override
  UserProfileModel copyWith({
    String? id,
    String? name,
    String? storeName,
    String? initials,
    String? phoneNumber,
    String? email,
    String? gstin,
    String? address,
    String? upiId,
    String? photoPath,
    String? domain,
    String? role,
    List<String>? additionalPhoneNumbers,
  }) {
    return UserProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      storeName: storeName ?? this.storeName,
      initials: initials ?? this.initials,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      gstin: gstin ?? this.gstin,
      address: address ?? this.address,
      upiId: upiId ?? this.upiId,
      photoPath: photoPath ?? this.photoPath,
      domain: domain ?? this.domain,
      role: role ?? this.role,
      additionalPhoneNumbers: additionalPhoneNumbers ?? this.additionalPhoneNumbers,
    );
  }
}
