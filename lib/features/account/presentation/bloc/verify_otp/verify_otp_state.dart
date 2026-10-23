import 'package:equatable/equatable.dart';

enum VerifyOtpStatus { initial, loading, success, failure }

class VerifyOtpState extends Equatable {
  final VerifyOtpStatus status;
  final String phoneNumber;
  final String otpCode;
  final String? errorMessage;

  const VerifyOtpState({
    this.status = VerifyOtpStatus.initial,
    this.phoneNumber = '',
    this.otpCode = '',
    this.errorMessage,
  });

  bool get isLoading => status == VerifyOtpStatus.loading;
  bool get isSuccess => status == VerifyOtpStatus.success;
  bool get isFailure => status == VerifyOtpStatus.failure;

  VerifyOtpState copyWith({
    VerifyOtpStatus? status,
    String? phoneNumber,
    String? otpCode,
    String? errorMessage,
    bool clearError = false,
  }) {
    return VerifyOtpState(
      status: status ?? this.status,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      otpCode: otpCode ?? this.otpCode,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, phoneNumber, otpCode, errorMessage];
}
