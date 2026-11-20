import 'package:equatable/equatable.dart';
import 'user_profile_model.dart';

/// Clean Architecture Data Model for Authentication & Login Responses.
/// Handles:
/// - POST /api/v1/auth/verify-otp
/// - POST /api/v1/auth/login
class AuthResponseModel extends Equatable {
  final bool success;
  final String message;
  final String? token;
  final UserProfileModel? user;
  final String? error;

  const AuthResponseModel({
    required this.success,
    required this.message,
    this.token,
    this.user,
    this.error,
  });

  factory AuthResponseModel.fromJson(Map<String, dynamic> json) {
    return AuthResponseModel(
      success: (json['success'] as bool?) ?? false,
      message: (json['message'] as String?) ?? (json['error'] as String?) ?? 'Authentication response received',
      token: json['token'] as String?,
      user: json['user'] != null
          ? UserProfileModel.fromJson(json['user'] as Map<String, dynamic>)
          : null,
      error: json['error'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'success': success,
      'message': message,
      if (token != null) 'token': token,
      if (user != null) 'user': user!.toJson(),
      if (error != null) 'error': error,
    };
  }

  @override
  List<Object?> get props => [success, message, token, user, error];
}
