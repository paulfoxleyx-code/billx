import '../repositories/parties_repository.dart';

/// Use case to delete a party (Single Responsibility Principle).
class DeletePartyUseCase {
  final PartiesRepository repository;

  const DeletePartyUseCase(this.repository);

  Future<void> call(String partyId) async {
    return await repository.deleteParty(partyId);
  }
}
