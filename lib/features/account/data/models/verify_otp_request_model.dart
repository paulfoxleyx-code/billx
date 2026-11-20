import 'package:equatable/equatable.dart';

/// Request model for verifying OTP / phone number login.
/// Sent to: POST /api/v1/auth/verify-otp
class VerifyOtpRequestModel extends Equatable {
  final String phoneNumber;
  final String otp;

  const VerifyOtpRequestModel({
    required this.phoneNumber,
    required this.otp,
  });

  Map<String, dynamic> toJson() {
    return {
      'phoneNumber': phoneNumber.trim(),
      'otp': otp.trim(),
    };
  }

  factory VerifyOtpRequestModel.fromJson(Map<String, dynamic> json) {
    return VerifyOtpRequestModel(
      phoneNumber: (json['phoneNumber'] as String?) ?? '',
      otp: (json['otp'] as String?) ?? '',
    );
  }

  @override
  List<Object?> get props => [phoneNumber, otp];
}
