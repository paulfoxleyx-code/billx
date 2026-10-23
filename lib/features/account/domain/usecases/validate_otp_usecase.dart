import 'package:equatable/equatable.dart';

/// Result object encapsulating OTP validation status and user-facing error message (SRP).
class OtpValidationResult extends Equatable {
  final bool isValid;
  final String? errorMessage;

  const OtpValidationResult({
    required this.isValid,
    this.errorMessage,
  });

  const OtpValidationResult.valid()
      : isValid = true,
        errorMessage = null;

  const OtpValidationResult.invalid(String message)
      : isValid = false,
        errorMessage = message;

  @override
  List<Object?> get props => [isValid, errorMessage];
}

/// Use case that encapsulates the single responsibility of validating OTP codes (SRP).
class ValidateOtpUseCase {
  const ValidateOtpUseCase();

  OtpValidationResult call(String? otp) {
    if (otp == null) {
      return const OtpValidationResult.invalid('Enter valid OTP');
    }

    final trimmed = otp.trim();
    if (trimmed.isEmpty) {
      return const OtpValidationResult.invalid('Enter valid OTP');
    }

    // Must be numeric
    final digitsOnly = trimmed.replaceAll(RegExp(r'\D'), '');
    if (digitsOnly.isEmpty || digitsOnly.length < 6) {
      return const OtpValidationResult.invalid('Enter valid OTP');
    }

    return const OtpValidationResult.valid();
  }
}
