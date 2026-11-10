import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';
import '../../domain/repositories/account_repository.dart';
import '../datasources/account_mock_datasource.dart';
import '../datasources/preferences_local_datasource.dart';
import '../models/user_profile_model.dart';

class AccountRepositoryImpl implements AccountRepository {
  final AccountDataSource dataSource;
  final PreferencesLocalDataSource preferencesDataSource;

  AccountRepositoryImpl({
    required this.dataSource,
    PreferencesLocalDataSource? preferencesDataSource,
  }) : preferencesDataSource = preferencesDataSource ?? PreferencesLocalDataSourceImpl();

  @override
  Future<UserProfile> getUserProfile() async {
    return await dataSource.getUserProfile();
  }

  @override
  Future<void> updateUserProfile(UserProfile profile) async {
    final model = UserProfileModel.fromEntity(profile);
    await dataSource.updateUserProfile(model);
  }

  @override
  Future<void> logout() async {
    await preferencesDataSource.setAuthenticated(false);
    await dataSource.logout();
  }

  @override
  Future<bool> isAuthenticated() async {
    final prefAuth = await preferencesDataSource.isAuthenticated();
    if (prefAuth) return true;
    return await dataSource.isAuthenticated();
  }

  @override
  Future<void> setAuthenticated(bool value) async {
    await preferencesDataSource.setAuthenticated(value);
    await dataSource.setAuthenticated(value);
  }

  @override
  Future<OnboardingPreferences> getPreferences() async {
    return await preferencesDataSource.getPreferences();
  }

  @override
  Future<void> savePreferences(OnboardingPreferences preferences) async {
    await preferencesDataSource.savePreferences(preferences);
  }

  @override
  Future<void> sendOtp(String phoneNumber) async {
    await dataSource.sendOtp(phoneNumber);
  }

  @override
  Future<bool> verifyOtp({required String phoneNumber, required String otp}) async {
    return await dataSource.verifyOtp(phoneNumber: phoneNumber, otp: otp);
  }
}
