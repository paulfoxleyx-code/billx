import '../models/user_profile_model.dart';

abstract class AccountDataSource {
  Future<UserProfileModel> getUserProfile();
  Future<void> updateUserProfile(UserProfileModel profile);
  Future<void> logout();
  Future<bool> isAuthenticated();
  Future<void> setAuthenticated(bool value);
  Future<void> sendOtp(String phoneNumber);
  Future<bool> verifyOtp({required String phoneNumber, required String otp});
}

class AccountMockDataSource implements AccountDataSource {
  bool _isAuthenticated;
  String? _lastSentOtpPhoneNumber;

  String? get lastSentOtpPhoneNumber => _lastSentOtpPhoneNumber;

  AccountMockDataSource({
    this._isAuthenticated = true,
    UserProfileModel? initialProfile,
  })  : _profile = initialProfile ??
            const UserProfileModel(
              id: '',
              name: '',
              storeName: '',
              initials: '',
              phoneNumber: '',
              email: '',
              gstin: '',
              address: '',
              upiId: '',
              domain: '',
            );

  UserProfileModel _profile;

  @override
  Future<UserProfileModel> getUserProfile() async {
    return _profile;
  }

  @override
  Future<void> updateUserProfile(UserProfileModel profile) async {
    _profile = profile;
  }

  @override
  Future<void> logout() async {
    await Future.delayed(const Duration(milliseconds: 100));
    _isAuthenticated = false;
  }

  @override
  Future<bool> isAuthenticated() async {
    await Future.delayed(const Duration(milliseconds: 50));
    return _isAuthenticated;
  }

  @override
  Future<void> setAuthenticated(bool value) async {
    await Future.delayed(const Duration(milliseconds: 50));
    _isAuthenticated = value;
  }

  @override
  Future<void> sendOtp(String phoneNumber) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _lastSentOtpPhoneNumber = phoneNumber;
  }

  @override
  Future<bool> verifyOtp({
    required String phoneNumber,
    required String otp,
  }) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return otp.length == 6;
  }
}
