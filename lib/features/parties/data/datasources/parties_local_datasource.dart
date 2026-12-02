import 'dart:convert';
import 'package:drift/drift.dart' as drift;
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../domain/entities/party_item.dart';
import '../models/parties_summary_model.dart';
import '../models/party_item_model.dart';
import 'parties_mock_datasource.dart';

/// Drift SQLite-backed [PartiesDataSource] for durable offline client/vendor storage.
///
/// Core columns persist in Drift [Parties] table (`schemaVersion == 1`).
/// Supplemental v1 `businessName` persists in `SharedPreferences` until Phase 2.
class PartiesLocalDataSource implements PartiesDataSource {
  static const String _keyExtras = 'billx_parties_extra_v1';

  final AppDatabase database;
  final SharedPreferences? sharedPreferences;

  Map<String, String> _memoryBusinessNames = {};

  PartiesLocalDataSource({
    required this.database,
    this.sharedPreferences,
  });

  Future<SharedPreferences?> _getPrefs() async {
    if (sharedPreferences != null) return sharedPreferences;
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  Future<Map<String, String>> _loadBusinessNames() async {
    final prefs = await _getPrefs();
    if (prefs == null) return _memoryBusinessNames;
    final raw = prefs.getString(_keyExtras);
    if (raw == null || raw.isEmpty) return _memoryBusinessNames;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _memoryBusinessNames =
          decoded.map((k, v) => MapEntry(k, v.toString()));
    } catch (_) {}
    return _memoryBusinessNames;
  }

  Future<void> _saveBusinessNames(Map<String, String> names) async {
    _memoryBusinessNames = names;
    final prefs = await _getPrefs();
    await prefs?.setString(_keyExtras, jsonEncode(names));
  }

  PartyStatus _parseStatus(String raw) {
    return PartyStatus.values.firstWhere(
      (s) => s.name == raw,
      orElse: () => PartyStatus.settled,
    );
  }

  PartyItemModel _rowToModel(PartyEntry row, String? businessName) {
    return PartyItemModel(
      id: row.id,
      name: row.name,
      businessName: businessName,
      phoneNumber: row.phoneNumber,
      initials: row.initials,
      balance: row.balance,
      status: _parseStatus(row.status),
      businessAddress: row.businessAddress,
      gstin: row.gstin,
      email: row.email,
      pinCode: row.pinCode,
      paymentTerms: row.paymentTerms,
    );
  }

  @override
  Future<List<PartyItemModel>> getParties() async {
    final rows = await database.getAllParties();
    final names = await _loadBusinessNames();
    final models = rows
        .map((r) => _rowToModel(r, names[r.id]))
        .toList();
    return List.unmodifiable(models);
  }

  @override
  Future<PartiesSummaryModel> getPartiesSummary() async {
    final parties = await getParties();
    final totalOutstanding = parties.fold<double>(
      0.0,
      (sum, p) => sum + (p.balance > 0 ? p.balance : 0.0),
    );
    final unpaidInvoicesCount = parties.where((p) => p.balance > 0).length;

    return PartiesSummaryModel(
      totalOutstanding: totalOutstanding,
      unpaidInvoicesCount: unpaidInvoicesCount,
      totalPartiesCount: parties.length,
    );
  }

  @override
  Future<void> addParty(PartyItemModel party) async {
    await database.insertParty(
      PartiesCompanion(
        id: drift.Value(party.id),
        name: drift.Value(party.name),
        phoneNumber: drift.Value(party.phoneNumber),
        initials: drift.Value(party.initials),
        balance: drift.Value(party.balance),
        status: drift.Value(party.status.name),
        businessAddress: drift.Value(party.businessAddress),
        gstin: drift.Value(party.gstin),
        email: drift.Value(party.email),
        pinCode: drift.Value(party.pinCode),
        paymentTerms: drift.Value(party.paymentTerms),
      ),
    );

    final names = await _loadBusinessNames();
    if (party.businessName != null && party.businessName!.isNotEmpty) {
      names[party.id] = party.businessName!;
    } else {
      names.remove(party.id);
    }
    await _saveBusinessNames(names);
  }

  @override
  Future<void> deleteParty(String partyId) async {
    await database.deletePartyById(partyId);
    final names = await _loadBusinessNames();
    if (names.remove(partyId) != null) {
      await _saveBusinessNames(names);
    }
  }
}
