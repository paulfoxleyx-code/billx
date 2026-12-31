import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/app_database.dart';
import '../../domain/entities/cosmetics_metadata.dart';

/// Persists Cosmetics-only senior-manager metadata (brand/shade/tester fields,
/// customer skin/shade profiles, Beauty Advisors, and tester issuance logs).
abstract class CosmeticsMetadataStore {
  Future<Map<String, CosmeticsProductMeta>> getAllProductMetas();
  Future<CosmeticsProductMeta?> getProductMeta(String productId);
  Future<void> saveProductMeta(CosmeticsProductMeta meta);
  Future<void> deleteProductMeta(String productId);

  Future<Map<String, CosmeticsPartyProfile>> getAllPartyProfiles();
  Future<CosmeticsPartyProfile?> getPartyProfile(String partyId);
  Future<void> savePartyProfile(CosmeticsPartyProfile profile);
  Future<void> appendPurchaseShadeRecords({
    required String partyId,
    required List<CosmeticsPurchaseShadeRecord> records,
  });

  Future<List<CosmeticsAdvisor>> getAdvisors();
  Future<void> saveAdvisor(CosmeticsAdvisor advisor);

  Future<List<CosmeticsInvoiceTag>> getInvoiceTags();
  Future<void> saveInvoiceTag(CosmeticsInvoiceTag tag);

  Future<List<CosmeticsTesterLog>> getTesterLogs();
  Future<void> addTesterLog(CosmeticsTesterLog log);

  Future<void> clearAll();
}

class InMemoryCosmeticsMetadataStore implements CosmeticsMetadataStore {
  final Map<String, CosmeticsProductMeta> _productMetas = {};
  final Map<String, CosmeticsPartyProfile> _partyProfiles = {};
  final List<CosmeticsAdvisor> _advisors = [];
  final List<CosmeticsInvoiceTag> _invoiceTags = [];
  final List<CosmeticsTesterLog> _testerLogs = [];

  @override
  Future<Map<String, CosmeticsProductMeta>> getAllProductMetas() async =>
      Map.unmodifiable(_productMetas);

  @override
  Future<CosmeticsProductMeta?> getProductMeta(String productId) async =>
      _productMetas[productId];

  @override
  Future<void> saveProductMeta(CosmeticsProductMeta meta) async {
    _productMetas[meta.productId] = meta;
  }

  @override
  Future<void> deleteProductMeta(String productId) async {
    _productMetas.remove(productId);
  }

  @override
  Future<Map<String, CosmeticsPartyProfile>> getAllPartyProfiles() async =>
      Map.unmodifiable(_partyProfiles);

  @override
  Future<CosmeticsPartyProfile?> getPartyProfile(String partyId) async =>
      _partyProfiles[partyId];

  @override
  Future<void> savePartyProfile(CosmeticsPartyProfile profile) async {
    _partyProfiles[profile.partyId] = profile;
  }

  @override
  Future<void> appendPurchaseShadeRecords({
    required String partyId,
    required List<CosmeticsPurchaseShadeRecord> records,
  }) async {
    if (partyId.trim().isEmpty || records.isEmpty) return;
    final current =
        _partyProfiles[partyId] ?? CosmeticsPartyProfile(partyId: partyId);
    final updated = [
      ...records,
      ...current.shadeHistory,
    ].take(25).toList();
    _partyProfiles[partyId] = current.copyWith(shadeHistory: updated);
  }

  @override
  Future<List<CosmeticsAdvisor>> getAdvisors() async =>
      List.unmodifiable(_advisors);

  @override
  Future<void> saveAdvisor(CosmeticsAdvisor advisor) async {
    _advisors.removeWhere((a) => a.id == advisor.id);
    _advisors.add(advisor);
  }

  @override
  Future<List<CosmeticsInvoiceTag>> getInvoiceTags() async =>
      List.unmodifiable(_invoiceTags);

  @override
  Future<void> saveInvoiceTag(CosmeticsInvoiceTag tag) async {
    _invoiceTags.removeWhere((t) => t.invoiceNumber == tag.invoiceNumber);
    _invoiceTags.insert(0, tag);
  }

  @override
  Future<List<CosmeticsTesterLog>> getTesterLogs() async =>
      List.unmodifiable(_testerLogs);

  @override
  Future<void> addTesterLog(CosmeticsTesterLog log) async {
    _testerLogs.insert(0, log);
  }

  @override
  Future<void> clearAll() async {
    _productMetas.clear();
    _partyProfiles.clear();
    _invoiceTags.clear();
    _testerLogs.clear();
    _advisors.clear();
  }
}

class SharedPrefsCosmeticsMetadataStore implements CosmeticsMetadataStore {
  static const String _keyProductMetas = 'billx_cosmetics_product_metas_v1';
  static const String _keyPartyProfiles = 'billx_cosmetics_party_profiles_v1';
  static const String _keyAdvisors = 'billx_cosmetics_advisors_v1';
  static const String _keyInvoiceTags = 'billx_cosmetics_invoice_tags_v1';
  static const String _keyTesterLogs = 'billx_cosmetics_tester_logs_v1';

  final Future<SharedPreferences?> Function() _getPrefs;
  final InMemoryCosmeticsMetadataStore _memoryFallback =
      InMemoryCosmeticsMetadataStore();

  SharedPrefsCosmeticsMetadataStore({
    Future<SharedPreferences?> Function()? getSharedPreferences,
  }) : _getPrefs = getSharedPreferences ?? _defaultGetPrefs;

  static Future<SharedPreferences?> _defaultGetPrefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  @override
  Future<Map<String, CosmeticsProductMeta>> getAllProductMetas() async {
    final prefs = await _getPrefs();
    if (prefs == null) return _memoryFallback.getAllProductMetas();
    final raw = prefs.getString(_keyProductMetas);
    if (raw == null || raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final map = <String, CosmeticsProductMeta>{};
      for (final entry in decoded.entries) {
        map[entry.key] = CosmeticsProductMeta.fromJson(
          entry.value as Map<String, dynamic>,
        );
      }
      return Map.unmodifiable(map);
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<CosmeticsProductMeta?> getProductMeta(String productId) async {
    final all = await getAllProductMetas();
    return all[productId];
  }

  @override
  Future<void> saveProductMeta(CosmeticsProductMeta meta) async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      await _memoryFallback.saveProductMeta(meta);
      return;
    }
    final next = Map<String, CosmeticsProductMeta>.from(
      await getAllProductMetas(),
    );
    next[meta.productId] = meta;
    await prefs.setString(
      _keyProductMetas,
      jsonEncode(next.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  @override
  Future<void> deleteProductMeta(String productId) async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      await _memoryFallback.deleteProductMeta(productId);
      return;
    }
    final next = Map<String, CosmeticsProductMeta>.from(
      await getAllProductMetas(),
    );
    next.remove(productId);
    await prefs.setString(
      _keyProductMetas,
      jsonEncode(next.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  @override
  Future<Map<String, CosmeticsPartyProfile>> getAllPartyProfiles() async {
    final prefs = await _getPrefs();
    if (prefs == null) return _memoryFallback.getAllPartyProfiles();
    final raw = prefs.getString(_keyPartyProfiles);
    if (raw == null || raw.trim().isEmpty) return const {};
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final map = <String, CosmeticsPartyProfile>{};
      for (final entry in decoded.entries) {
        map[entry.key] = CosmeticsPartyProfile.fromJson(
          entry.value as Map<String, dynamic>,
        );
      }
      return Map.unmodifiable(map);
    } catch (_) {
      return const {};
    }
  }

  @override
  Future<CosmeticsPartyProfile?> getPartyProfile(String partyId) async {
    final all = await getAllPartyProfiles();
    return all[partyId];
  }

  @override
  Future<void> savePartyProfile(CosmeticsPartyProfile profile) async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      await _memoryFallback.savePartyProfile(profile);
      return;
    }
    final next = Map<String, CosmeticsPartyProfile>.from(
      await getAllPartyProfiles(),
    );
    next[profile.partyId] = profile;
    await prefs.setString(
      _keyPartyProfiles,
      jsonEncode(next.map((k, v) => MapEntry(k, v.toJson()))),
    );
  }

  @override
  Future<void> appendPurchaseShadeRecords({
    required String partyId,
    required List<CosmeticsPurchaseShadeRecord> records,
  }) async {
    if (partyId.trim().isEmpty || records.isEmpty) return;
    final current =
        await getPartyProfile(partyId) ?? CosmeticsPartyProfile(partyId: partyId);
    final updated = [
      ...records,
      ...current.shadeHistory,
    ].take(25).toList();
    await savePartyProfile(current.copyWith(shadeHistory: updated));
  }

  @override
  Future<List<CosmeticsAdvisor>> getAdvisors() async {
    final prefs = await _getPrefs();
    if (prefs == null) return _memoryFallback.getAdvisors();
    final raw = prefs.getString(_keyAdvisors);
    if (raw == null || raw.trim().isEmpty) {
      return const [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list
          .map((e) => CosmeticsAdvisor.fromJson(e as Map<String, dynamic>))
          .toList();
      return List.unmodifiable(parsed);
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveAdvisor(CosmeticsAdvisor advisor) async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      await _memoryFallback.saveAdvisor(advisor);
      return;
    }
    final current = List<CosmeticsAdvisor>.from(await getAdvisors());
    current.removeWhere((a) => a.id == advisor.id);
    current.add(advisor);
    await prefs.setString(
      _keyAdvisors,
      jsonEncode(current.map((a) => a.toJson()).toList()),
    );
  }

  @override
  Future<List<CosmeticsInvoiceTag>> getInvoiceTags() async {
    final prefs = await _getPrefs();
    if (prefs == null) return _memoryFallback.getInvoiceTags();
    final raw = prefs.getString(_keyInvoiceTags);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return List.unmodifiable(
        list.map((e) => CosmeticsInvoiceTag.fromJson(e as Map<String, dynamic>)),
      );
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> saveInvoiceTag(CosmeticsInvoiceTag tag) async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      await _memoryFallback.saveInvoiceTag(tag);
      return;
    }
    final current = List<CosmeticsInvoiceTag>.from(await getInvoiceTags());
    current.removeWhere((t) => t.invoiceNumber == tag.invoiceNumber);
    current.insert(0, tag);
    await prefs.setString(
      _keyInvoiceTags,
      jsonEncode(current.map((t) => t.toJson()).toList()),
    );
  }

  @override
  Future<List<CosmeticsTesterLog>> getTesterLogs() async {
    final prefs = await _getPrefs();
    if (prefs == null) return _memoryFallback.getTesterLogs();
    final raw = prefs.getString(_keyTesterLogs);
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      return List.unmodifiable(
        list.map((e) => CosmeticsTesterLog.fromJson(e as Map<String, dynamic>)),
      );
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<void> addTesterLog(CosmeticsTesterLog log) async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      await _memoryFallback.addTesterLog(log);
      return;
    }
    final current = List<CosmeticsTesterLog>.from(await getTesterLogs());
    current.insert(0, log);
    if (current.length > 100) {
      current.removeRange(100, current.length);
    }
    await prefs.setString(
      _keyTesterLogs,
      jsonEncode(current.map((t) => t.toJson()).toList()),
    );
  }

  @override
  Future<void> clearAll() async {
    await _memoryFallback.clearAll();
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await prefs.remove(_keyProductMetas);
    await prefs.remove(_keyPartyProfiles);
    await prefs.remove(_keyAdvisors);
    await prefs.remove(_keyInvoiceTags);
    await prefs.remove(_keyTesterLogs);
  }
}

/// SQLite-backed [CosmeticsMetadataStore] persisted in [AppDatabase.businessDomainRecords]
/// with one-time lazy migration from legacy [SharedPrefsCosmeticsMetadataStore].
class DriftCosmeticsMetadataStore implements CosmeticsMetadataStore {
  static const String _verticalKey = 'cosmetics';
  static const String _typeProductMeta = 'product_meta';
  static const String _typePartyProfile = 'party_profile';
  static const String _typeAdvisor = 'advisor';
  static const String _typeInvoiceTag = 'invoice_tag';
  static const String _typeTesterLog = 'tester_log';
  static const String _migratedKey = 'cosmetics_migrated_v1';

  final AppDatabase database;
  final SharedPrefsCosmeticsMetadataStore? legacyPrefsStore;
  bool _migrationAttempted = false;

  DriftCosmeticsMetadataStore({
    required this.database,
    this.legacyPrefsStore,
  });

  Future<void> _ensureMigrated() async {
    if (_migrationAttempted) return;
    _migrationAttempted = true;
    final legacy = legacyPrefsStore;
    if (legacy == null) return;
    try {
      final done = await database.getBusinessSettingJson(_migratedKey);
      if (done == 'true') return;
      final existing = await database.getDomainRecords(verticalKey: _verticalKey);
      if (existing.isEmpty) {
        final metas = await legacy.getAllProductMetas();
        for (final m in metas.values) {
          await _upsertProductMeta(m);
        }
        final profiles = await legacy.getAllPartyProfiles();
        for (final p in profiles.values) {
          await _upsertPartyProfile(p);
        }
        final advisors = await legacy.getAdvisors();
        for (final a in advisors) {
          await _upsertAdvisor(a);
        }
        final tags = await legacy.getInvoiceTags();
        for (final t in tags) {
          await _upsertInvoiceTag(t);
        }
        final logs = await legacy.getTesterLogs();
        for (final l in logs) {
          await _upsertTesterLog(l);
        }
      }
      await database.upsertBusinessSetting(_migratedKey, 'true');
    } catch (_) {}
  }

  Future<void> _upsertProductMeta(CosmeticsProductMeta meta) {
    return database.upsertDomainRecord(
      id: 'cmeta_${meta.productId}',
      verticalKey: _verticalKey,
      recordType: _typeProductMeta,
      referenceId: meta.productId,
      payloadJson: jsonEncode(meta.toJson()),
    );
  }

  Future<void> _upsertPartyProfile(CosmeticsPartyProfile profile) {
    return database.upsertDomainRecord(
      id: 'cprof_${profile.partyId}',
      verticalKey: _verticalKey,
      recordType: _typePartyProfile,
      referenceId: profile.partyId,
      payloadJson: jsonEncode(profile.toJson()),
    );
  }

  Future<void> _upsertAdvisor(CosmeticsAdvisor advisor) {
    return database.upsertDomainRecord(
      id: 'cadv_${advisor.id}',
      verticalKey: _verticalKey,
      recordType: _typeAdvisor,
      referenceId: advisor.id,
      payloadJson: jsonEncode(advisor.toJson()),
    );
  }

  Future<void> _upsertInvoiceTag(CosmeticsInvoiceTag tag) {
    return database.upsertDomainRecord(
      id: 'ctag_${tag.invoiceNumber}',
      verticalKey: _verticalKey,
      recordType: _typeInvoiceTag,
      referenceId: tag.invoiceNumber,
      payloadJson: jsonEncode(tag.toJson()),
    );
  }

  Future<void> _upsertTesterLog(CosmeticsTesterLog log) {
    return database.upsertDomainRecord(
      id: 'ctlog_${log.id}',
      verticalKey: _verticalKey,
      recordType: _typeTesterLog,
      referenceId: log.productId,
      payloadJson: jsonEncode(log.toJson()),
    );
  }

  @override
  Future<Map<String, CosmeticsProductMeta>> getAllProductMetas() async {
    await _ensureMigrated();
    final rows = await database.getDomainRecords(
      verticalKey: _verticalKey,
      recordType: _typeProductMeta,
    );
    final map = <String, CosmeticsProductMeta>{};
    for (final row in rows) {
      try {
        final decoded = jsonDecode(row.payloadJson) as Map<String, dynamic>;
        final m = CosmeticsProductMeta.fromJson(decoded);
        map[m.productId] = m;
      } catch (_) {}
    }
    return Map.unmodifiable(map);
  }

  @override
  Future<CosmeticsProductMeta?> getProductMeta(String productId) async {
    await _ensureMigrated();
    final row = await database.getDomainRecordById('cmeta_$productId');
    if (row == null) return null;
    try {
      return CosmeticsProductMeta.fromJson(
        jsonDecode(row.payloadJson) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveProductMeta(CosmeticsProductMeta meta) async {
    await _ensureMigrated();
    await _upsertProductMeta(meta);
  }

  @override
  Future<void> deleteProductMeta(String productId) async {
    await _ensureMigrated();
    await database.softDeleteDomainRecord('cmeta_$productId');
  }

  @override
  Future<Map<String, CosmeticsPartyProfile>> getAllPartyProfiles() async {
    await _ensureMigrated();
    final rows = await database.getDomainRecords(
      verticalKey: _verticalKey,
      recordType: _typePartyProfile,
    );
    final map = <String, CosmeticsPartyProfile>{};
    for (final row in rows) {
      try {
        final p = CosmeticsPartyProfile.fromJson(
          jsonDecode(row.payloadJson) as Map<String, dynamic>,
        );
        map[p.partyId] = p;
      } catch (_) {}
    }
    return Map.unmodifiable(map);
  }

  @override
  Future<CosmeticsPartyProfile?> getPartyProfile(String partyId) async {
    await _ensureMigrated();
    final row = await database.getDomainRecordById('cprof_$partyId');
    if (row == null) return null;
    try {
      return CosmeticsPartyProfile.fromJson(
        jsonDecode(row.payloadJson) as Map<String, dynamic>,
      );
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> savePartyProfile(CosmeticsPartyProfile profile) async {
    await _ensureMigrated();
    await _upsertPartyProfile(profile);
  }

  @override
  Future<void> appendPurchaseShadeRecords({
    required String partyId,
    required List<CosmeticsPurchaseShadeRecord> records,
  }) async {
    if (partyId.trim().isEmpty || records.isEmpty) return;
    final current =
        await getPartyProfile(partyId) ?? CosmeticsPartyProfile(partyId: partyId);
    final updated = [
      ...records,
      ...current.shadeHistory,
    ].take(25).toList();
    await savePartyProfile(current.copyWith(shadeHistory: updated));
  }

  @override
  Future<List<CosmeticsAdvisor>> getAdvisors() async {
    await _ensureMigrated();
    final rows = await database.getDomainRecords(
      verticalKey: _verticalKey,
      recordType: _typeAdvisor,
    );
    final list = <CosmeticsAdvisor>[];
    for (final row in rows) {
      try {
        list.add(
          CosmeticsAdvisor.fromJson(
            jsonDecode(row.payloadJson) as Map<String, dynamic>,
          ),
        );
      } catch (_) {}
    }
    return List.unmodifiable(list);
  }

  @override
  Future<void> saveAdvisor(CosmeticsAdvisor advisor) async {
    await _ensureMigrated();
    await _upsertAdvisor(advisor);
  }

  @override
  Future<List<CosmeticsInvoiceTag>> getInvoiceTags() async {
    await _ensureMigrated();
    final rows = await database.getDomainRecords(
      verticalKey: _verticalKey,
      recordType: _typeInvoiceTag,
    );
    final list = <CosmeticsInvoiceTag>[];
    for (final row in rows) {
      try {
        list.add(
          CosmeticsInvoiceTag.fromJson(
            jsonDecode(row.payloadJson) as Map<String, dynamic>,
          ),
        );
      } catch (_) {}
    }
    list.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return List.unmodifiable(list);
  }

  @override
  Future<void> saveInvoiceTag(CosmeticsInvoiceTag tag) async {
    await _ensureMigrated();
    await _upsertInvoiceTag(tag);
  }

  @override
  Future<List<CosmeticsTesterLog>> getTesterLogs() async {
    await _ensureMigrated();
    final rows = await database.getDomainRecords(
      verticalKey: _verticalKey,
      recordType: _typeTesterLog,
    );
    final list = <CosmeticsTesterLog>[];
    for (final row in rows) {
      try {
        list.add(
          CosmeticsTesterLog.fromJson(
            jsonDecode(row.payloadJson) as Map<String, dynamic>,
          ),
        );
      } catch (_) {}
    }
    list.sort((a, b) => b.issuedAt.compareTo(a.issuedAt));
    return List.unmodifiable(list);
  }

  @override
  Future<void> addTesterLog(CosmeticsTesterLog log) async {
    await _ensureMigrated();
    await _upsertTesterLog(log);
  }

  @override
  Future<void> clearAll() async {
    await database.clearDomainRecords(verticalKey: _verticalKey);
    await database.deleteBusinessSetting(_migratedKey);
    await legacyPrefsStore?.clearAll();
  }
}
