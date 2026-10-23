import 'package:equatable/equatable.dart';

abstract class VerifyOtpEvent extends Equatable {
  const VerifyOtpEvent();

  @override
  List<Object?> get props => [];
}

/// Dispatched when user changes/types OTP code
class VerifyOtpCodeChanged extends VerifyOtpEvent {
  final String code;

  const VerifyOtpCodeChanged(this.code);

  @override
  List<Object?> get props => [code];
}

/// Dispatched when user clicks 'Verify & Continue' or submits
class VerifyOtpSubmitted extends VerifyOtpEvent {
  final String? codeOverride;

  const VerifyOtpSubmitted({this.codeOverride});

  @override
  List<Object?> get props => [codeOverride];
}

/// Dispatched to clear active error message
class VerifyOtpClearError extends VerifyOtpEvent {
  const VerifyOtpClearError();
}

/// Dispatched when user taps 'Resend OTP' button
class VerifyOtpResendRequested extends VerifyOtpEvent {
  const VerifyOtpResendRequested();
}
