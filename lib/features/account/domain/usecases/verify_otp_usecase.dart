import '../repositories/auth_repository.dart';

/// Use case that encapsulates the single responsibility of verifying an OTP (SRP, DIP).
class VerifyOtpUseCase {
  final AuthRepository repository;

  const VerifyOtpUseCase(this.repository);

  Future<bool> call({required String phoneNumber, required String otp}) async {
    return await repository.verifyOtp(phoneNumber: phoneNumber, otp: otp);
  }
}
