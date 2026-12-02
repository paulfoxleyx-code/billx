import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../domain/usecases/send_otp_usecase.dart';
import '../../../domain/usecases/validate_otp_usecase.dart';
import '../../../domain/usecases/verify_otp_usecase.dart';
import 'verify_otp_event.dart';
import 'verify_otp_state.dart';

/// BLoC managing the state for the OTP verification flow (Screen 19).
/// Adheres to Single Responsibility Principle (SRP) and Dependency Inversion Principle (DIP).
class VerifyOtpBloc extends Bloc<VerifyOtpEvent, VerifyOtpState> {
  final ValidateOtpUseCase validateOtpUseCase;
  final VerifyOtpUseCase verifyOtpUseCase;
  final SendOtpUseCase? sendOtpUseCase;

  VerifyOtpBloc({
    required this.validateOtpUseCase,
    required this.verifyOtpUseCase,
    this.sendOtpUseCase,
    String phoneNumber = '',
    String initialCode = '',
  }) : super(
          VerifyOtpState(
            phoneNumber: phoneNumber,
            otpCode: initialCode,
          ),
        ) {
    on<VerifyOtpCodeChanged>(_onCodeChanged);
    on<VerifyOtpClearError>(_onClearError);
    on<VerifyOtpSubmitted>(_onSubmitted);
    on<VerifyOtpResendRequested>(_onResendRequested);
  }

  void _onCodeChanged(
    VerifyOtpCodeChanged event,
    Emitter<VerifyOtpState> emit,
  ) {
    emit(
      state.copyWith(
        status: VerifyOtpStatus.initial,
        otpCode: event.code,
        clearError: true,
      ),
    );
  }

  void _onClearError(
    VerifyOtpClearError event,
    Emitter<VerifyOtpState> emit,
  ) {
    emit(state.copyWith(clearError: true));
  }

  Future<void> _onSubmitted(
    VerifyOtpSubmitted event,
    Emitter<VerifyOtpState> emit,
  ) async {
    final codeToValidate = event.codeOverride ?? state.otpCode;

    // 1. Validate OTP using pure domain use case (SRP)
    final validation = validateOtpUseCase(codeToValidate);

    if (!validation.isValid) {
      // If OTP is not entered / invalid, do not navigate and show message
      emit(
        state.copyWith(
          status: VerifyOtpStatus.failure,
          otpCode: codeToValidate,
          errorMessage: validation.errorMessage ?? 'Enter valid OTP',
        ),
      );
      return;
    }

    // 2. OTP format is valid, proceed with verification
    emit(
      state.copyWith(
        status: VerifyOtpStatus.loading,
        otpCode: codeToValidate,
        clearError: true,
      ),
    );

    try {
      final isValid = await verifyOtpUseCase(
        phoneNumber: state.phoneNumber,
        otp: codeToValidate.trim(),
      );

      if (isValid) {
        emit(
          state.copyWith(
            status: VerifyOtpStatus.success,
            successMessage: 'Login successful',
          ),
        );
      } else {
        emit(
          state.copyWith(
            status: VerifyOtpStatus.failure,
            errorMessage: 'Enter valid OTP',
          ),
        );
      }
    } catch (e) {
      emit(
        state.copyWith(
          status: VerifyOtpStatus.failure,
          errorMessage: 'Failed to verify OTP: ${e.toString()}',
        ),
      );
    }
  }

  Future<void> _onResendRequested(
    VerifyOtpResendRequested event,
    Emitter<VerifyOtpState> emit,
  ) async {
    emit(state.copyWith(clearError: true));
    try {
      if (state.phoneNumber.isNotEmpty) {
        await sendOtpUseCase?.call(state.phoneNumber);
      }
    } catch (_) {
      // Non-blocking for UI countdown
    }
  }
}
