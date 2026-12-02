import 'package:drift/drift.dart' as drift;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/utils/money.dart';
import '../../../account/domain/entities/user_profile.dart';
import '../../domain/entities/party_item.dart';
import '../models/parties_summary_model.dart';
import '../models/party_item_model.dart';
import 'parties_mock_datasource.dart';

/// Drift SQLite v2-backed [PartiesDataSource].
///
/// Stores `taxId`, `taxIdType`, `countryCode`, `stateCode`, `businessName`,
/// and transactionally maintained `balanceMinor` natively in SQLite.
/// Derived fields (`initials`, `status`) are computed at query time.
class PartiesLocalDataSource implements PartiesDataSource {
  final AppDatabase database;
  final SharedPreferences? sharedPreferences;

  const PartiesLocalDataSource({
    required this.database,
    this.sharedPreferences,
  });

  PartyStatus _deriveStatus(PartyEntry row, Set<String> overduePartyIds) {
    if (row.balanceMinor <= 0) {
      return PartyStatus.settled;
    }
    if (overduePartyIds.contains(row.id)) {
      return PartyStatus.overdue;
    }
    return PartyStatus.owesYou;
  }

  PartyItemModel _rowToModel(PartyEntry row, Set<String> overduePartyIds) {
    return PartyItemModel(
      id: row.id,
      name: row.name,
      businessName: row.businessName,
      phoneNumber: row.phoneNumber,
      initials: UserProfile.computeInitials(row.name),
      balance: Money.fromMinor(row.balanceMinor).majorUnits,
      status: _deriveStatus(row, overduePartyIds),
      businessAddress: row.businessAddress,
      taxId: row.taxId,
      taxIdType: row.taxIdType,
      countryCode: row.countryCode,
      stateCode: row.stateCode,
      email: row.email,
      pinCode: row.pinCode,
      paymentTerms: row.paymentTerms,
    );
  }

  @override
  Future<List<PartyItemModel>> getParties() async {
    final rows = await database.getAllParties();
    final overdueIds = await database.getOverduePartyIds();
    final models = rows.map((r) => _rowToModel(r, overdueIds)).toList();
    return List.unmodifiable(models);
  }

  @override
  Future<PartiesSummaryModel> getPartiesSummary() async {
    final parties = await getParties();
    int totalOutstandingMinor = 0;
    int unpaidInvoicesCount = 0;

    for (final p in parties) {
      if (p.balance > 0) {
        totalOutstandingMinor += Money.fromMajor(p.balance).minorUnits;
        unpaidInvoicesCount++;
      }
    }

    return PartiesSummaryModel(
      totalOutstanding: Money.fromMinor(totalOutstandingMinor).majorUnits,
      unpaidInvoicesCount: unpaidInvoicesCount,
      totalPartiesCount: parties.length,
    );
  }

  @override
  Future<void> addParty(PartyItemModel party) async {
    final now = DateTime.now();
    await database.insertParty(
      PartiesCompanion(
        id: drift.Value(party.id),
        name: drift.Value(party.name),
        businessName: drift.Value(party.businessName),
        phoneNumber: drift.Value(party.phoneNumber),
        balanceMinor: drift.Value(Money.fromMajor(party.balance).minorUnits),
        businessAddress: drift.Value(party.businessAddress),
        taxId: drift.Value(party.taxId),
        taxIdType: drift.Value(party.taxIdType),
        countryCode: drift.Value(party.countryCode),
        stateCode: drift.Value(party.stateCode),
        email: drift.Value(party.email),
        pinCode: drift.Value(party.pinCode),
        paymentTerms: drift.Value(party.paymentTerms),
        updatedAt: drift.Value(now),
      ),
    );
  }

  @override
  Future<void> deleteParty(String partyId) async {
    await database.deletePartyById(partyId);
  }
}
