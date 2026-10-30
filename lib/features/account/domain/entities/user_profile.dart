import 'package:equatable/equatable.dart';

/// Domain entity representing the merchant user's profile and business account.
class UserProfile extends Equatable {
  final String id;
  final String name;
  final String storeName;
  final String initials;
  final String phoneNumber;
  final String email;
  final String gstin;
  final String address;
  final String upiId;
  final String? photoPath;
  final String domain;
  final String role;
  final List<String> additionalPhoneNumbers;

  const UserProfile({
    required this.id,
    required this.name,
    required this.storeName,
    required this.initials,
    required this.phoneNumber,
    required this.email,
    required this.gstin,
    required this.address,
    required this.upiId,
    this.photoPath,
    this.domain = '',
    this.role = 'Business Owner',
    this.additionalPhoneNumbers = const [],
  });

  /// Computes a 1- or 2-letter uppercase initials string from a person/owner name.
  /// E.g. "Rahul Sharma" -> "RS", "Ananya" -> "AN", "" -> "U"
  static String computeInitials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return 'U';
    if (parts.length == 1) {
      return parts[0].length >= 2
          ? parts[0].substring(0, 2).toUpperCase()
          : parts[0].toUpperCase();
    }
    return '${parts.first[0]}${parts.last[0]}'.toUpperCase();
  }

  UserProfile copyWith({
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
    return UserProfile(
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

  @override
  List<Object?> get props => [
        id,
        name,
        storeName,
        initials,
        phoneNumber,
        email,
        gstin,
        address,
        upiId,
        photoPath,
        domain,
        role,
        additionalPhoneNumbers,
      ];
}
