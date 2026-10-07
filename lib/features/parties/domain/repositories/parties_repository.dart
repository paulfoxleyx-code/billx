import '../entities/parties_summary.dart';
import '../entities/party_item.dart';

/// Abstract repository interface adhering to Dependency Inversion Principle (DIP).
abstract class PartiesRepository {
  Future<List<PartyItem>> getParties();
  Future<PartiesSummary> getPartiesSummary();
  Future<void> addParty(PartyItem party);
  Future<void> deleteParty(String partyId);
}
