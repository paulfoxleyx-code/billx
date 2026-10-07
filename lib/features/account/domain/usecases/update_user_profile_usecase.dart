import '../entities/user_profile.dart';
import '../repositories/account_repository.dart';

/// Use case to update merchant user profile details (Single Responsibility Principle).
class UpdateUserProfileUseCase {
  final AccountRepository repository;

  const UpdateUserProfileUseCase(this.repository);

  Future<void> call(UserProfile profile) async {
    return await repository.updateUserProfile(profile);
  }
}
