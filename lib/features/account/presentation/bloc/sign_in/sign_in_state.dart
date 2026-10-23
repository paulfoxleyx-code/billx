import 'package:equatable/equatable.dart';

import '../../../domain/entities/auth_phone_number.dart';

enum SignInStatus { initial, loading, success, failure }

class SignInState extends Equatable {
  final SignInStatus status;
  final AuthPhoneNumber phone;
  final String? errorMessage;

  const SignInState({
    this.status = SignInStatus.initial,
    this.phone = const AuthPhoneNumber(
      countryCode: '+91',
      countryISOCode: 'IN',
      number: '',
    ),
    this.errorMessage,
  });

  String get countryCode => phone.countryCode;
  String get countryISOCode => phone.countryISOCode;
  String get phoneNumber => phone.number;
  String get completePhoneNumber => phone.completeNumber;

  bool get isLoading => status == SignInStatus.loading;
  bool get isSuccess => status == SignInStatus.success;
  bool get isFailure => status == SignInStatus.failure;

  SignInState copyWith({
    SignInStatus? status,
    AuthPhoneNumber? phone,
    String? errorMessage,
    bool clearError = false,
  }) {
    return SignInState(
      status: status ?? this.status,
      phone: phone ?? this.phone,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }

  @override
  List<Object?> get props => [status, phone, errorMessage];
}
