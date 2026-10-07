import '../entities/party_item.dart';
import '../repositories/parties_repository.dart';

/// Use case to add a new party (Single Responsibility Principle).
class AddPartyUseCase {
  final PartiesRepository repository;

  const AddPartyUseCase(this.repository);

  Future<void> call(PartyItem party) async {
    return await repository.addParty(party);
  }
}
