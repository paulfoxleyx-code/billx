import '../repositories/account_repository.dart';

/// Use case to set the user's authentication / onboarding completed status.
class SetAuthStatusUseCase {
  final AccountRepository repository;

  const SetAuthStatusUseCase(this.repository);

  Future<void> call(bool isAuthenticated) async {
    await repository.setAuthenticated(isAuthenticated);
  }
}
