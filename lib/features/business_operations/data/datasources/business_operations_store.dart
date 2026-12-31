import 'dart:convert';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/business_domain_models.dart';
import '../../domain/entities/business_vertical_spec.dart';

/// Persists vertical-specific senior-manager configuration, item attributes,
/// bill context / job cards / IMEIs / tokens, team rosters, and party profiles.
abstract class BusinessOperationsStore {
  Future<BusinessOperationsSettings> getSettings(BusinessVerticalSpec spec);
  Future<void> saveSettings(
    String verticalKey,
    BusinessOperationsSettings settings,
  );

  /// Atomically returns the current sequential token / KOT / Job-Card number
  /// for [spec] and advances the stored counter by 1.
  Future<int> allocateNextToken(BusinessVerticalSpec spec);

  Future<Map<String, VerticalProductSpecs>> getAllProductSpecs({
    String? verticalKey,
  });
  Future<VerticalProductSpecs?> getProductSpecs(String productId);
  Future<void> saveProductSpecs(VerticalProductSpecs specs);
  Future<void> deleteProductSpecs(String productId);

  Future<List<VerticalTeamMember>> getTeamMembers({String? verticalKey});
  Future<void> saveTeamMember(VerticalTeamMember member);
  Future<void> deleteTeamMember(String memberId);

  Future<List<VerticalBillTag>> getBillTags({String? verticalKey});
  Future<void> saveBillTag(VerticalBillTag tag);

  Future<VerticalPartyProfile?> getPartyProfile({
    required String partyId,
    required String verticalKey,
  });
  Future<void> savePartyProfile(VerticalPartyProfile profile);

  Future<void> clearAll();
}

/// Pure in-memory implementation used when running isolated widget/unit tests.
class InMemoryBusinessOperationsStore implements BusinessOperationsStore {
  final Map<String, BusinessOperationsSettings> _settings = {};
  final Map<String, VerticalProductSpecs> _productSpecs = {};
  final Map<String, VerticalTeamMember> _teamMembers = {};
  final List<VerticalBillTag> _billTags = [];
  final Map<String, VerticalPartyProfile> _partyProfiles = {};

  @override
  Future<BusinessOperationsSettings> getSettings(
    BusinessVerticalSpec spec,
  ) async {
    return _settings[spec.key] ??
        BusinessOperationsSettings.defaultsForSpec(spec);
  }

  @override
  Future<void> saveSettings(
    String verticalKey,
    BusinessOperationsSettings settings,
  ) async {
    _settings[verticalKey] = settings;
  }

  @override
  Future<int> allocateNextToken(BusinessVerticalSpec spec) async {
    final current = await getSettings(spec);
    final issued = current.nextTokenNumber < 1 ? 1 : current.nextTokenNumber;
    _settings[spec.key] = current.copyWith(nextTokenNumber: issued + 1);
    return issued;
  }

  @override
  Future<Map<String, VerticalProductSpecs>> getAllProductSpecs({
    String? verticalKey,
  }) async {
    if (verticalKey == null || verticalKey.isEmpty) {
      return Map.unmodifiable(_productSpecs);
    }
    final filtered = <String, VerticalProductSpecs>{};
    for (final entry in _productSpecs.entries) {
      if (entry.value.verticalKey == verticalKey) {
        filtered[entry.key] = entry.value;
      }
    }
    return Map.unmodifiable(filtered);
  }

  @override
  Future<VerticalProductSpecs?> getProductSpecs(String productId) async =>
      _productSpecs[productId];

  @override
  Future<void> saveProductSpecs(VerticalProductSpecs specs) async {
    if (!specs.hasAnyAttribute) {
      _productSpecs.remove(specs.productId);
      return;
    }
    _productSpecs[specs.productId] = specs;
  }

  @override
  Future<void> deleteProductSpecs(String productId) async {
    _productSpecs.remove(productId);
  }

  @override
  Future<List<VerticalTeamMember>> getTeamMembers({String? verticalKey}) async {
    final list = _teamMembers.values
        .where((m) => verticalKey == null || m.verticalKey == verticalKey)
        .toList();
    return List.unmodifiable(list);
  }

  @override
  Future<void> saveTeamMember(VerticalTeamMember member) async {
    _teamMembers[member.id] = member;
  }

  @override
  Future<void> deleteTeamMember(String memberId) async {
    _teamMembers.remove(memberId);
  }

  @override
  Future<List<VerticalBillTag>> getBillTags({String? verticalKey}) async {
    final list = _billTags
        .where((t) => verticalKey == null || t.verticalKey == verticalKey)
        .toList();
    return List.unmodifiable(list);
  }

  @override
  Future<void> saveBillTag(VerticalBillTag tag) async {
    _billTags.removeWhere((t) => t.id == tag.id);
    _billTags.insert(0, tag);
  }

  @override
  Future<VerticalPartyProfile?> getPartyProfile({
    required String partyId,
    required String verticalKey,
  }) async {
    return _partyProfiles['${verticalKey}_$partyId'];
  }

  @override
  Future<void> savePartyProfile(VerticalPartyProfile profile) async {
    _partyProfiles['${profile.verticalKey}_${profile.partyId}'] = profile;
  }

  @override
  Future<void> clearAll() async {
    _settings.clear();
    _productSpecs.clear();
    _teamMembers.clear();
    _billTags.clear();
    _partyProfiles.clear();
  }
}

/// SQLite-backed [BusinessOperationsStore] persisted in [AppDatabase] v5
/// (`BusinessSettingsRecords` & `BusinessDomainRecords`).
class DriftBusinessOperationsStore implements BusinessOperationsStore {
  static const String _recordProductSpecs = 'product_specs';
  static const String _recordTeamMember = 'team_member';
  static const String _recordBillTag = 'bill_tag';
  static const String _recordPartyProfile = 'party_profile';

  final AppDatabase database;

  DriftBusinessOperationsStore({required this.database});

  static String _settingsKey(String verticalKey) =>
      'vertical_settings_$verticalKey';

  @override
  Future<BusinessOperationsSettings> getSettings(
    BusinessVerticalSpec spec,
  ) async {
    final raw = await database.getBusinessSettingJson(_settingsKey(spec.key));
    final defaults = BusinessOperationsSettings.defaultsForSpec(spec);
    if (raw == null || raw.trim().isEmpty) {
      return defaults;
    }
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return BusinessOperationsSettings.fromJson(decoded, fallback: defaults);
    } catch (_) {
      return defaults;
    }
  }

  @override
  Future<void> saveSettings(
    String verticalKey,
    BusinessOperationsSettings settings,
  ) async {
    await database.upsertBusinessSetting(
      _settingsKey(verticalKey),
      jsonEncode(settings.toJson()),
    );
  }

  @override
  Future<int> allocateNextToken(BusinessVerticalSpec spec) async {
    return database.transaction(() async {
      final current = await getSettings(spec);
      final issued = current.nextTokenNumber < 1 ? 1 : current.nextTokenNumber;
      await saveSettings(
        spec.key,
        current.copyWith(nextTokenNumber: issued + 1),
      );
      return issued;
    });
  }

  @override
  Future<Map<String, VerticalProductSpecs>> getAllProductSpecs({
    String? verticalKey,
  }) async {
    final rows = await database.getDomainRecords(
      verticalKey: verticalKey,
      recordType: _recordProductSpecs,
    );
    final result = <String, VerticalProductSpecs>{};
    for (final row in rows) {
      try {
        final decoded = jsonDecode(row.payloadJson) as Map<String, dynamic>;
        final spec = VerticalProductSpecs.fromJson(decoded);
        result[spec.productId] = spec;
      } catch (_) {}
    }
    return Map.unmodifiable(result);
  }

  @override
  Future<VerticalProductSpecs?> getProductSpecs(String productId) async {
    final rows = await database.getDomainRecords(
      recordType: _recordProductSpecs,
      referenceId: productId,
    );
    if (rows.isEmpty) return null;
    try {
      final decoded =
          jsonDecode(rows.first.payloadJson) as Map<String, dynamic>;
      return VerticalProductSpecs.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveProductSpecs(VerticalProductSpecs specs) async {
    if (!specs.hasAnyAttribute) {
      await deleteProductSpecs(specs.productId);
      return;
    }
    await database.upsertDomainRecord(
      id: 'pspec_${specs.productId}',
      verticalKey: specs.verticalKey,
      recordType: _recordProductSpecs,
      referenceId: specs.productId,
      payloadJson: jsonEncode(specs.toJson()),
    );
  }

  @override
  Future<void> deleteProductSpecs(String productId) async {
    await database.softDeleteDomainRecords(
      recordType: _recordProductSpecs,
      referenceId: productId,
    );
  }

  @override
  Future<List<VerticalTeamMember>> getTeamMembers({String? verticalKey}) async {
    final rows = await database.getDomainRecords(
      verticalKey: verticalKey,
      recordType: _recordTeamMember,
    );
    final list = <VerticalTeamMember>[];
    for (final row in rows) {
      try {
        final decoded = jsonDecode(row.payloadJson) as Map<String, dynamic>;
        list.add(VerticalTeamMember.fromJson(decoded));
      } catch (_) {}
    }
    return List.unmodifiable(list);
  }

  @override
  Future<void> saveTeamMember(VerticalTeamMember member) async {
    await database.upsertDomainRecord(
      id: member.id,
      verticalKey: member.verticalKey,
      recordType: _recordTeamMember,
      referenceId: member.id,
      payloadJson: jsonEncode(member.toJson()),
    );
  }

  @override
  Future<void> deleteTeamMember(String memberId) async {
    await database.softDeleteDomainRecord(memberId);
  }

  @override
  Future<List<VerticalBillTag>> getBillTags({String? verticalKey}) async {
    final rows = await database.getDomainRecords(
      verticalKey: verticalKey,
      recordType: _recordBillTag,
    );
    final list = <VerticalBillTag>[];
    for (final row in rows) {
      try {
        final decoded = jsonDecode(row.payloadJson) as Map<String, dynamic>;
        list.add(VerticalBillTag.fromJson(decoded));
      } catch (_) {}
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(list);
  }

  @override
  Future<void> saveBillTag(VerticalBillTag tag) async {
    await database.upsertDomainRecord(
      id: tag.id,
      verticalKey: tag.verticalKey,
      recordType: _recordBillTag,
      referenceId: tag.invoiceNumber,
      payloadJson: jsonEncode(tag.toJson()),
    );
  }

  @override
  Future<VerticalPartyProfile?> getPartyProfile({
    required String partyId,
    required String verticalKey,
  }) async {
    final id = 'pprof_${verticalKey}_$partyId';
    final row = await database.getDomainRecordById(id);
    if (row == null) return null;
    try {
      final decoded = jsonDecode(row.payloadJson) as Map<String, dynamic>;
      return VerticalPartyProfile.fromJson(decoded);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> savePartyProfile(VerticalPartyProfile profile) async {
    final id = 'pprof_${profile.verticalKey}_${profile.partyId}';
    await database.upsertDomainRecord(
      id: id,
      verticalKey: profile.verticalKey,
      recordType: _recordPartyProfile,
      referenceId: profile.partyId,
      payloadJson: jsonEncode(profile.toJson()),
    );
  }

  @override
  Future<void> clearAll() => database.clearDomainRecords();
}
