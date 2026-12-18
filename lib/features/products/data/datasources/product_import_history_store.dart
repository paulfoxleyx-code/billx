import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../domain/entities/product_excel_import.dart';

/// Persists recorded product Excel upload batches so users can review or undo
/// a mistaken spreadsheet upload cleanly.
abstract class ProductImportHistoryStore {
  Future<List<ProductImportBatch>> getBatches();
  Future<void> addBatch(ProductImportBatch batch);
  Future<void> removeBatch(String batchId);
  Future<void> clearAll();
}

class InMemoryProductImportHistoryStore implements ProductImportHistoryStore {
  final List<ProductImportBatch> _batches = [];

  @override
  Future<List<ProductImportBatch>> getBatches() async =>
      List.unmodifiable(_batches);

  @override
  Future<void> addBatch(ProductImportBatch batch) async {
    _batches.removeWhere((b) => b.batchId == batch.batchId);
    _batches.insert(0, batch);
  }

  @override
  Future<void> removeBatch(String batchId) async {
    _batches.removeWhere((b) => b.batchId == batchId);
  }

  @override
  Future<void> clearAll() async {
    _batches.clear();
  }
}

class SharedPrefsProductImportHistoryStore
    implements ProductImportHistoryStore {
  static const String _storageKey = 'billx_product_excel_import_batches_v1';
  static const int _maxStoredBatches = 25;

  final Future<SharedPreferences?> Function() _getPrefs;
  final List<ProductImportBatch> _memoryFallback = [];

  SharedPrefsProductImportHistoryStore({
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
  Future<List<ProductImportBatch>> getBatches() async {
    final prefs = await _getPrefs();
    if (prefs == null) {
      return List.unmodifiable(_memoryFallback);
    }
    final raw = prefs.getString(_storageKey);
    if (raw == null || raw.trim().isEmpty) {
      return const [];
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      final parsed = list
          .map((e) => ProductImportBatch.fromJson(e as Map<String, dynamic>))
          .toList();
      _memoryFallback
        ..clear()
        ..addAll(parsed);
      return List.unmodifiable(parsed);
    } catch (_) {
      return List.unmodifiable(_memoryFallback);
    }
  }

  @override
  Future<void> addBatch(ProductImportBatch batch) async {
    final current = List<ProductImportBatch>.from(await getBatches());
    current.removeWhere((b) => b.batchId == batch.batchId);
    current.insert(0, batch);
    if (current.length > _maxStoredBatches) {
      current.removeRange(_maxStoredBatches, current.length);
    }
    await _saveAll(current);
  }

  @override
  Future<void> removeBatch(String batchId) async {
    final current = List<ProductImportBatch>.from(await getBatches());
    current.removeWhere((b) => b.batchId == batchId);
    await _saveAll(current);
  }

  @override
  Future<void> clearAll() async {
    _memoryFallback.clear();
    final prefs = await _getPrefs();
    await prefs?.remove(_storageKey);
  }

  Future<void> _saveAll(List<ProductImportBatch> batches) async {
    _memoryFallback
      ..clear()
      ..addAll(batches);
    final prefs = await _getPrefs();
    if (prefs == null) return;
    await prefs.setString(
      _storageKey,
      jsonEncode(batches.map((b) => b.toJson()).toList()),
    );
  }
}
