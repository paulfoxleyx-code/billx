import '../../../../core/config/feature_flags.dart';

import '../models/parties_summary_model.dart';
import '../models/party_item_model.dart';
import '../../domain/entities/party_item.dart';

abstract class PartiesDataSource {
  Future<List<PartyItemModel>> getParties();
  Future<PartiesSummaryModel> getPartiesSummary();
  Future<void> addParty(PartyItemModel party);
  Future<void> deleteParty(String partyId);
}

class PartiesMockDataSource implements PartiesDataSource {
  static bool _enableDemoParties = false;

  /// Controls whether hardcoded demo parties are returned.
  /// Only active in debug/test builds; always false in release builds.
  static bool get enableDemoParties =>
      !FeatureFlags.isReleaseBuild &&
      (_enableDemoParties || FeatureFlags.enableDemoData);
  static set enableDemoParties(bool value) {
    if (FeatureFlags.isReleaseBuild) return;
    _enableDemoParties = value;
  }

  static const List<PartyItemModel> _demoParties = [
    PartyItemModel(
      id: 'party_1',
      name: 'Kavya Traders',
      phoneNumber: '+91 98765 43210',
      initials: 'KT',
      balance: 0.0,
      status: PartyStatus.settled,
    ),
    PartyItemModel(
      id: 'party_2',
      name: 'Rahul Menon',
      phoneNumber: '+91 98470 12345',
      initials: 'RM',
      balance: 2150.0,
      status: PartyStatus.owesYou,
      email: 'rahul@example.com',
      businessAddress: 'Irinjalakuda, Kerala',
      pinCode: '680121',
      gstin: 'Not registered',
      paymentTerms: '7 days',
    ),
    PartyItemModel(
      id: 'party_3',
      name: 'City Mart',
      phoneNumber: '+91 98950 67890',
      initials: 'CM',
      balance: 8400.0,
      status: PartyStatus.overdue,
    ),
    PartyItemModel(
      id: 'party_4',
      name: 'Meera Stores',
      phoneNumber: '+91 94470 45678',
      initials: 'MS',
      balance: 0.0,
      status: PartyStatus.settled,
    ),
    PartyItemModel(
      id: 'party_5',
      name: 'Arun Kumar',
      phoneNumber: '+91 95670 12345',
      initials: 'AK',
      balance: 6900.0,
      status: PartyStatus.owesYou,
    ),
    PartyItemModel(
      id: 'party_6',
      name: 'Apex Logistics',
      phoneNumber: '+91 98460 55443',
      initials: 'AL',
      balance: 12500.0,
      status: PartyStatus.overdue,
    ),
    PartyItemModel(
      id: 'party_7',
      name: 'Greenline Traders',
      phoneNumber: '+91 97450 11223',
      initials: 'GT',
      balance: 5500.0,
      status: PartyStatus.owesYou,
    ),
    PartyItemModel(
      id: 'party_8',
      name: 'Sunrise Bakers',
      phoneNumber: '+91 96560 33445',
      initials: 'SB',
      balance: 2800.0,
      status: PartyStatus.owesYou,
    ),
    PartyItemModel(
      id: 'party_9',
      name: 'National Stationery',
      phoneNumber: '+91 98450 77889',
      initials: 'NS',
      balance: 1800.0,
      status: PartyStatus.overdue,
    ),
    PartyItemModel(
      id: 'party_10',
      name: 'Metro General Store',
      phoneNumber: '+91 99460 99887',
      initials: 'MG',
      balance: 1400.0,
      status: PartyStatus.owesYou,
    ),
    PartyItemModel(
      id: 'party_11',
      name: 'Universal Books',
      phoneNumber: '+91 98470 22334',
      initials: 'UB',
      balance: 0.0,
      status: PartyStatus.settled,
    ),
  ];

  late final List<PartyItemModel> _parties;

  PartiesMockDataSource() {
    _parties = enableDemoParties
        ? List<PartyItemModel>.from(_demoParties)
        : <PartyItemModel>[];
  }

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
