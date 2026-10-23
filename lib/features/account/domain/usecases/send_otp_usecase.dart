import '../repositories/auth_repository.dart';

/// Use case that encapsulates the single responsibility of requesting an OTP (SRP, DIP).
class SendOtpUseCase {
  final AuthRepository repository;

  const SendOtpUseCase(this.repository);

  Future<void> call(String phoneNumber) async {
    return await repository.sendOtp(phoneNumber);
  }
}
