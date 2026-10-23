import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/entities/auth_phone_number.dart';
import '../../../domain/usecases/send_otp_usecase.dart';
import '../../../domain/usecases/validate_phone_number_usecase.dart';
import 'sign_in_event.dart';
import 'sign_in_state.dart';

/// BLoC managing the presentation state for the Sign In flow (Screen 18).
/// Adheres to Single Responsibility Principle (SRP) and Dependency Inversion Principle (DIP).
class SignInBloc extends Bloc<SignInEvent, SignInState> {
  final ValidatePhoneNumberUseCase validatePhoneNumberUseCase;
  final SendOtpUseCase sendOtpUseCase;

  SignInBloc({
    required this.validatePhoneNumberUseCase,
    required this.sendOtpUseCase,
    AuthPhoneNumber? initialPhone,
  }) : super(
          SignInState(
            phone: initialPhone ??
                const AuthPhoneNumber(
                  countryCode: '+91',
                  countryISOCode: 'IN',
                  number: '',
                ),
          ),
        ) {
    on<SignInPhoneNumberChanged>(_onPhoneNumberChanged);
    on<SignInCountryChanged>(_onCountryChanged);
    on<SignInSubmitted>(_onSubmitted);
    on<SignInClearError>(_onClearError);
  }

  void _onPhoneNumberChanged(
    SignInPhoneNumberChanged event,
    Emitter<SignInState> emit,
  ) {
    final updatedPhone = state.phone.copyWith(
      number: event.phoneNumber,
      countryCode: event.countryCode,
      countryISOCode: event.countryISOCode,
    );

    emit(
      state.copyWith(
        status: SignInStatus.initial,
        phone: updatedPhone,
        clearError: true,
      ),
    );
  }

  void _onCountryChanged(
    SignInCountryChanged event,
    Emitter<SignInState> emit,
  ) {
    final updatedPhone = state.phone.copyWith(
      countryCode: event.countryCode,
      countryISOCode: event.countryISOCode,
    );

    emit(
      state.copyWith(
        status: SignInStatus.initial,
        phone: updatedPhone,
        clearError: true,
      ),
    );
  }

  void _onClearError(
    SignInClearError event,
    Emitter<SignInState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }

  Future<void> _onSubmitted(
    SignInSubmitted event,
    Emitter<SignInState> emit,
  ) async {
    // 1. Resolve phone to validate
    AuthPhoneNumber phoneToValidate = state.phone;
    if (event.phoneNumberOverride != null) {
      phoneToValidate = AuthPhoneNumber.parse(
        event.phoneNumberOverride!,
        defaultCountryCode: state.countryCode,
        defaultISOCode: state.countryISOCode,
      );
    }

    // 2. Validate using pure domain use case (SRP)
    final validation = validatePhoneNumberUseCase(phoneToValidate);

    if (!validation.isValid) {
      // If user did not enter a valid phone number, do not proceed and show error message
      emit(
        state.copyWith(
          status: SignInStatus.failure,
          phone: phoneToValidate,
          errorMessage: validation.errorMessage ?? 'Please enter a valid phone number',
        ),
      );
      return;
    }

    // 3. Number is valid, initiate OTP request
    emit(
      state.copyWith(
        status: SignInStatus.loading,
        phone: phoneToValidate,
        clearError: true,
      ),
    );

    try {
      final formattedNumber = phoneToValidate.completeNumber;
      await sendOtpUseCase(formattedNumber);
      emit(state.copyWith(status: SignInStatus.success));
    } catch (e) {
      emit(
        state.copyWith(
          status: SignInStatus.failure,
          errorMessage: 'Failed to send OTP: ${e.toString()}',
        ),
      );
    }
  }
}
