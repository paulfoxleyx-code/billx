import '../entities/onboarding_preferences.dart';
import '../repositories/account_repository.dart';

/// Use case to retrieve the merchant's onboarding and billing preferences.
class GetOnboardingPreferencesUseCase {
  final AccountRepository repository;

  const GetOnboardingPreferencesUseCase(this.repository);

  Future<OnboardingPreferences> call() {
    return repository.getPreferences();
  }
}
