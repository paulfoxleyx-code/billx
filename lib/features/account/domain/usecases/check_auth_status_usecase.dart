import '../repositories/account_repository.dart';

/// Use case to check if the user is authenticated / has completed onboarding.
class CheckAuthStatusUseCase {
  final AccountRepository repository;

  const CheckAuthStatusUseCase(this.repository);

  Future<bool> call() async {
    return await repository.isAuthenticated();
  }
}
