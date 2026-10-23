/// Segregated interface dedicated to Authentication operations (ISP).
abstract class AuthRepository {
  /// Sends an OTP to the given [phoneNumber].
  Future<void> sendOtp(String phoneNumber);

  /// Verifies an OTP code for the given [phoneNumber].
  Future<bool> verifyOtp({required String phoneNumber, required String otp});
}
