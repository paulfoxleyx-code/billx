import '../entities/parties_summary.dart';
import '../repositories/parties_repository.dart';

/// Use case to fetch parties summary metrics (Single Responsibility Principle).
class GetPartiesSummaryUseCase {
  final PartiesRepository repository;

  const GetPartiesSummaryUseCase(this.repository);

  Future<PartiesSummary> call() async {
    return await repository.getPartiesSummary();
  }
}
