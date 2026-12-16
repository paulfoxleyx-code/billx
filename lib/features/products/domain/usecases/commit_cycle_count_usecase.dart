import '../../../../core/database/app_database_models.dart';
import '../repositories/products_repository.dart';

class CommitCycleCountUseCase {
  final ProductsRepository repository;

  const CommitCycleCountUseCase(this.repository);

  Future<int> call(List<CycleCountItemInput> items) {
    return repository.commitCycleCount(items);
  }
}
