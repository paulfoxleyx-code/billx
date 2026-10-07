import '../repositories/dashboard_repository.dart';

/// Use case to trigger offline sales synchronization.
/// Follows Single Responsibility Principle (SRP).
class TriggerSyncUseCase {
  final DashboardRepository repository;

  const TriggerSyncUseCase(this.repository);

  Future<void> call() async {
    return repository.triggerSync();
  }
}
