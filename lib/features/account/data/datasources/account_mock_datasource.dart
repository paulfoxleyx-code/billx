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

  AccountMockDataSource({bool isAuthenticated = true})
      // ignore: prefer_initializing_formals
      : _isAuthenticated = isAuthenticated;

  UserProfileModel _profile = const UserProfileModel(
    id: 'user_ananya_01',
    name: 'Ananya Varghese',
    storeName: 'Ananya Stores',
    initials: 'AV',
    phoneNumber: '+91 98765 43210',
    email: 'ananya@ananyastores.in',
    gstin: '32ABCDE1234F1Z5',
    address: 'Market Road, Irinjalakuda, Kerala 680121',
    upiId: 'ananya@oksbi',
    domain: 'www.ananyastores.in',
  );

  @override
  Future<UserProfileModel> getUserProfile() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return _profile;
  }

  @override
  Future<void> updateUserProfile(UserProfileModel profile) async {
    await Future.delayed(const Duration(milliseconds: 100));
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
  Future<bool> verifyOtp({required String phoneNumber, required String otp}) async {
    await Future.delayed(const Duration(milliseconds: 100));
    return otp.length == 6;
  }
}
