import 'package:equatable/equatable.dart';

import '../entities/auth_phone_number.dart';

/// Result object encapsulating validation status and user-facing error message (SRP).
class PhoneNumberValidationResult extends Equatable {
  final bool isValid;
  final String? errorMessage;

  const PhoneNumberValidationResult({
    required this.isValid,
    this.errorMessage,
  });

  const PhoneNumberValidationResult.valid()
      : isValid = true,
        errorMessage = null;

  const PhoneNumberValidationResult.invalid(String message)
      : isValid = false,
        errorMessage = message;

  @override
  List<Object?> get props => [isValid, errorMessage];
}

/// Use case that encapsulates the single responsibility of validating phone numbers (SRP).
class ValidatePhoneNumberUseCase {
  const ValidatePhoneNumberUseCase();

  PhoneNumberValidationResult call(AuthPhoneNumber phone) {
    final rawNumber = phone.number.trim();

    // 1. Check if user did not enter a phone number
    if (rawNumber.isEmpty) {
      return const PhoneNumberValidationResult.invalid(
        'Please enter a valid phone number',
      );
    }

    // 2. Extract digits only
    final digits = rawNumber.replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) {
      return const PhoneNumberValidationResult.invalid(
        'Please enter a valid phone number',
      );
    }

    // 3. Country-specific validation
    if (phone.countryISOCode.toUpperCase() == 'IN' || phone.countryCode == '+91') {
      if (digits.length != 10) {
        return const PhoneNumberValidationResult.invalid(
          'Please enter a valid phone number',
        );
      }
    } else {
      // General ITU-T E.164 standard (national numbers usually 7 to 15 digits)
      if (digits.length < 6 || digits.length > 15) {
        return const PhoneNumberValidationResult.invalid(
          'Please enter a valid phone number',
        );
      }
    }

    return const PhoneNumberValidationResult.valid();
  }
}
