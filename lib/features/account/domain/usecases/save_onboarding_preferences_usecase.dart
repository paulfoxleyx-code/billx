import '../entities/onboarding_preferences.dart';
import '../repositories/account_repository.dart';

/// Use case to persist the merchant's onboarding and billing preferences.
class SaveOnboardingPreferencesUseCase {
  final AccountRepository repository;

  const SaveOnboardingPreferencesUseCase(this.repository);

  Future<void> call(OnboardingPreferences preferences) {
    return repository.savePreferences(preferences);
  }
}
