import '../../domain/entities/parties_summary.dart';
import '../../domain/entities/party_item.dart';
import '../../domain/repositories/parties_repository.dart';
import '../datasources/parties_mock_datasource.dart';
import '../models/party_item_model.dart';

class PartiesRepositoryImpl implements PartiesRepository {
  final PartiesDataSource dataSource;

  const PartiesRepositoryImpl({required this.dataSource});

  @override
  Future<List<PartyItem>> getParties() async {
    return await dataSource.getParties();
  }

  @override
  Future<PartiesSummary> getPartiesSummary() async {
    return await dataSource.getPartiesSummary();
  }

  @override
  Future<void> addParty(PartyItem party) async {
    final model = PartyItemModel.fromEntity(party);
    await dataSource.addParty(model);
  }

  @override
  Future<void> deleteParty(String partyId) async {
    await dataSource.deleteParty(partyId);
  }
}
