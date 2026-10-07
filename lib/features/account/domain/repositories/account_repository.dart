import '../entities/onboarding_preferences.dart';
import '../entities/user_profile.dart';

/// Abstract repository interface adhering to Dependency Inversion Principle (DIP).
abstract class AccountRepository {
  Future<UserProfile> getUserProfile();
  Future<void> updateUserProfile(UserProfile profile);
  Future<void> logout();
  Future<bool> isAuthenticated();
  Future<void> setAuthenticated(bool value);
  Future<OnboardingPreferences> getPreferences();
  Future<void> savePreferences(OnboardingPreferences preferences);
}
