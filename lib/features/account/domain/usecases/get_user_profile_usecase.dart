import '../entities/user_profile.dart';
import '../repositories/account_repository.dart';

/// Use case to fetch the current user profile (Single Responsibility Principle).
class GetUserProfileUseCase {
  final AccountRepository repository;

  const GetUserProfileUseCase(this.repository);

  Future<UserProfile> call() async {
    return await repository.getUserProfile();
  }
}
