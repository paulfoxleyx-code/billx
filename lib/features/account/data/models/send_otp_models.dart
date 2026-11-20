import 'package:equatable/equatable.dart';

/// Request model for sending OTP.
/// Sent to: POST /api/v1/auth/send-otp
class SendOtpRequestModel extends Equatable {
  final String phoneNumber;

  const SendOtpRequestModel({required this.phoneNumber});

  Map<String, dynamic> toJson() => {'phoneNumber': phoneNumber.trim()};

  factory SendOtpRequestModel.fromJson(Map<String, dynamic> json) {
    return SendOtpRequestModel(
      phoneNumber: (json['phoneNumber'] as String?) ?? '',
    );
  }

  @override
  List<Object?> get props => [phoneNumber];
}

/// Response model returned after requesting OTP.
class SendOtpResponseModel extends Equatable {
  final bool success;
  final String message;
  final String? otp;
  final int expiresInSeconds;
  final String? error;

  const SendOtpResponseModel({
    required this.success,
    required this.message,
    this.otp,
    this.expiresInSeconds = 300,
    this.error,
  });

  factory SendOtpResponseModel.fromJson(Map<String, dynamic> json) {
    return SendOtpResponseModel(
      success: (json['success'] as bool?) ?? false,
      message: (json['message'] as String?) ?? (json['error'] as String?) ?? 'OTP processed',
      otp: json['otp'] as String?,
      expiresInSeconds: (json['expiresInSeconds'] as int?) ?? 300,
      error: json['error'] as String?,
    );
  }

  @override
  List<Object?> get props => [success, message, otp, expiresInSeconds, error];
}
