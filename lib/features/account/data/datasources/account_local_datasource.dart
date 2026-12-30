import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/config/auth_config.dart';
import '../models/user_profile_model.dart';
import 'account_mock_datasource.dart';
import 'preferences_local_datasource.dart';

/// SharedPreferences-backed [AccountDataSource] ensuring user profile and
/// authentication state persist across app restarts.
class AccountLocalDataSource implements AccountDataSource {
  static const String _keyUserProfile = 'billx_account_user_profile_v1';

  final SharedPreferences? sharedPreferences;
  final PreferencesLocalDataSource preferencesDataSource;

  UserProfileModel _memoryProfile = const UserProfileModel(
    id: 'usr_local_1',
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

  AccountLocalDataSource({
    this.sharedPreferences,
    required this.preferencesDataSource,
  });

  Future<SharedPreferences?> _getPrefs() async {
    if (sharedPreferences != null) return sharedPreferences;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<UserProfileModel> getUserProfile() async {
    final prefs = await _getPrefs();
    if (prefs == null) return _memoryProfile;

    final raw = prefs.getString(_keyUserProfile);
    if (raw == null || raw.isEmpty) return _memoryProfile;

    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      _memoryProfile = UserProfileModel.fromJson(map);
      return _memoryProfile;
    } catch (_) {
      return _memoryProfile;
    }
  }

  @override
  Future<void> updateUserProfile(UserProfileModel profile) async {
    _memoryProfile = profile;
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await prefs.setString(_keyUserProfile, jsonEncode(profile.toJson()));
  }

  @override
  Future<void> logout() async {
    await preferencesDataSource.setHasSeenWelcome(true);
    await preferencesDataSource.setAuthenticated(false);
  }

  @override
  Future<bool> isAuthenticated() async {
    return await preferencesDataSource.isAuthenticated();
  }

  @override
  Future<void> setAuthenticated(bool value) async {
    await preferencesDataSource.setAuthenticated(value);
  }

  @override
  Future<void> sendOtp(String phoneNumber) async {
    if (!AuthConfig.isDemoAuthEnabled && !AuthConfig.hasBackendAuth) {
      debugPrint('OTP dispatch unavailable in offline mode for $phoneNumber');
      return;
    }
    debugPrint('Local OTP dispatch requested for $phoneNumber');
  }

  @override
  Future<bool> verifyOtp({
    required String phoneNumber,
    required String otp,
  }) async {
    // Refuse verification when neither a real backend nor dummy OTP is enabled.
    if (AuthConfig.shouldDisableOtpVerification) {
      return false;
    }
    // Without a backend, allow the dummy OTP when DEMO_AUTH is enabled.
    if (!AuthConfig.hasBackendAuth) {
      return AuthConfig.isDemoAuthEnabled && otp.trim() == '123456';
    }
    return false;
  }
}
