import '../entities/party_item.dart';
import '../repositories/parties_repository.dart';

/// Use case to fetch parties list (Single Responsibility Principle).
class GetPartiesUseCase {
  final PartiesRepository repository;

  const GetPartiesUseCase(this.repository);

  Future<List<PartyItem>> call() async {
    return await repository.getParties();
  }
}
