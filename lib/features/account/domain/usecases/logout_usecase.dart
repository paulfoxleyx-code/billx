import '../repositories/account_repository.dart';

/// Use case to handle user sign out (Single Responsibility Principle).
class LogoutUseCase {
  final AccountRepository repository;

  const LogoutUseCase(this.repository);

  Future<void> call() async {
    return await repository.logout();
  }
}
