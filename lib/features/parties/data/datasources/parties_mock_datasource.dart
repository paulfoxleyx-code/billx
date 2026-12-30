import '../models/parties_summary_model.dart';
import '../models/party_item_model.dart';

abstract class PartiesDataSource {
  Future<List<PartyItemModel>> getParties();
  Future<PartiesSummaryModel> getPartiesSummary();
  Future<void> addParty(PartyItemModel party);
  Future<void> deleteParty(String partyId);
}

/// Pure in-memory [PartiesDataSource] starting empty unless initialized by tests.
class PartiesMockDataSource implements PartiesDataSource {
  final List<PartyItemModel> _parties;

  PartiesMockDataSource({List<PartyItemModel>? initialParties})
      : _parties = List<PartyItemModel>.from(initialParties ?? const []);

  @override
  Future<List<PartyItemModel>> getParties() async {
    await Future.delayed(const Duration(milliseconds: 100));
    return List.unmodifiable(_parties);
  }

  @override
  Future<PartiesSummaryModel> getPartiesSummary() async {
    await Future.delayed(const Duration(milliseconds: 100));
    final totalOutstanding = _parties.fold<double>(
      0.0,
      (sum, p) => sum + (p.balance > 0 ? p.balance : 0.0),
    );
    final unpaidInvoicesCount = _parties.where((p) => p.balance > 0).length;

    return PartiesSummaryModel(
      totalOutstanding: totalOutstanding,
      unpaidInvoicesCount: unpaidInvoicesCount,
      totalPartiesCount: _parties.length,
    );
  }

  @override
  Future<void> addParty(PartyItemModel party) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _parties.insert(0, party);
  }

  @override
  Future<void> deleteParty(String partyId) async {
    await Future.delayed(const Duration(milliseconds: 100));
    _parties.removeWhere((p) => p.id == partyId);
  }
}
