import 'package:equatable/equatable.dart';

abstract class SignInEvent extends Equatable {
  const SignInEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched when the user edits the phone number text or changes country
class SignInPhoneNumberChanged extends SignInEvent {
  final String phoneNumber;
  final String? countryCode;
  final String? countryISOCode;

  const SignInPhoneNumberChanged({
    required this.phoneNumber,
    this.countryCode,
    this.countryISOCode,
  });

  @override
  List<Object?> get props => [phoneNumber, countryCode, countryISOCode];
}

/// Dispatched when the user selects a country from the country code picker
class SignInCountryChanged extends SignInEvent {
  final String countryCode;
  final String countryISOCode;

  const SignInCountryChanged({
    required this.countryCode,
    required this.countryISOCode,
  });

  @override
  List<Object?> get props => [countryCode, countryISOCode];
}

/// Dispatched when the user clicks 'Send OTP' or submits the form
class SignInSubmitted extends SignInEvent {
  final String? phoneNumberOverride;

  const SignInSubmitted({this.phoneNumberOverride});

  @override
  List<Object?> get props => [phoneNumberOverride];
}

/// Dispatched to dismiss any active error message
class SignInClearError extends SignInEvent {
  const SignInClearError();
}
