import 'dart:convert';
import 'dart:typed_data';

import 'package:drift/drift.dart' as drift;
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/database/app_database.dart';
import '../../../../core/utils/uuid_generator.dart';
import '../../domain/entities/product_excel_import.dart';

/// Persists recorded product Excel upload batches and original spreadsheet file
/// bytes so uploads survive restarts, can be exported again, or removed cleanly.
abstract class ProductImportHistoryStore {
  Future<List<ProductImportBatch>> getBatches();
  Future<void> addBatch(ProductImportBatch batch, {Uint8List? fileBytes});
  Future<Uint8List?> getBatchFileBytes(String batchId);
  Future<void> removeBatch(String batchId);
  Future<void> clearAll();
}

class InMemoryProductImportHistoryStore implements ProductImportHistoryStore {
  final List<ProductImportBatch> _batches = [];
  final Map<String, Uint8List> _fileBytesByBatch = {};

  @override
  Future<List<ProductImportBatch>> getBatches() async =>
      List.unmodifiable(_batches);

  @override
  Future<void> addBatch(
    ProductImportBatch batch, {
    Uint8List? fileBytes,
  }) async {
    final storedBytes = fileBytes != null && fileBytes.isNotEmpty
        ? Uint8List.fromList(fileBytes)
        : null;
    if (storedBytes != null) {
      _fileBytesByBatch[batch.batchId] = storedBytes;
    }
    final normalized = ProductImportBatch(
      batchId: batch.batchId,
      fileName: batch.fileName,
      sheetName: batch.sheetName,
      importedAtUtc: batch.importedAtUtc,
      createdProductIds: batch.createdProductIds,
      updatedSnapshots: batch.updatedSnapshots,
      skippedCount: batch.skippedCount,
      categories: batch.categories,
      fileSizeBytes: storedBytes?.length ?? batch.fileSizeBytes,
      hasStoredFile: storedBytes != null || batch.hasStoredFile,
      isService: batch.isService,
    );
    _batches.removeWhere((b) => b.batchId == batch.batchId);
    _batches.insert(0, normalized);
  }

  @override
  Future<Uint8List?> getBatchFileBytes(String batchId) async {
    return _fileBytesByBatch[batchId];
  }

  @override
  Future<void> removeBatch(String batchId) async {
    _batches.removeWhere((b) => b.batchId == batchId);
    _fileBytesByBatch.remove(batchId);
  }

  @override
  Future<void> clearAll() async {
    _batches.clear();
    _fileBytesByBatch.clear();
  }
}

class SharedPrefsProductImportHistoryStore
    implements ProductImportHistoryStore {
  static const String _storageKey = 'billx_product_excel_import_batches_v1';
  static const int _maxStoredBatches = 25;

  final Future<SharedPreferences?> Function() _getPrefs;
  final List<ProductImportBatch> _memoryFallback = [];
  final Map<String, Uint8List> _fileBytesFallback = {};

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
  Future<void> addBatch(
    ProductImportBatch batch, {
    Uint8List? fileBytes,
  }) async {
    if (fileBytes != null && fileBytes.isNotEmpty) {
      _fileBytesFallback[batch.batchId] = Uint8List.fromList(fileBytes);
    }
    final current = List<ProductImportBatch>.from(await getBatches());
    current.removeWhere((b) => b.batchId == batch.batchId);
    current.insert(0, batch);
    if (current.length > _maxStoredBatches) {
      current.removeRange(_maxStoredBatches, current.length);
    }
    await _saveAll(current);
  }

  @override
  Future<Uint8List?> getBatchFileBytes(String batchId) async {
    return _fileBytesFallback[batchId];
  }

  @override
  Future<void> removeBatch(String batchId) async {
    _fileBytesFallback.remove(batchId);
    final current = List<ProductImportBatch>.from(await getBatches());
    current.removeWhere((b) => b.batchId == batchId);
    await _saveAll(current);
  }

  @override
  Future<void> clearAll() async {
    _memoryFallback.clear();
    _fileBytesFallback.clear();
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

/// Drift SQLite v4-backed [ProductImportHistoryStore] storing both the original
/// uploaded Excel/CSV bytes (`UploadedExcelFiles.fileBytes`) and categorized
/// rollback/import metadata inside [AppDatabase].
class DriftProductImportHistoryStore implements ProductImportHistoryStore {
  final AppDatabase database;
  final SharedPrefsProductImportHistoryStore? legacyPrefsStore;

  const DriftProductImportHistoryStore({
    required this.database,
    this.legacyPrefsStore,
  });

  static String _computeFnv1a64Hex(Uint8List bytes) {
    if (bytes.isEmpty) return '';
    var hash = 0xcbf29ce484222325;
    const prime = 0x100000001b3;
    for (final byte in bytes) {
      hash ^= byte;
      hash = (hash * prime) & 0xFFFFFFFFFFFFFFFF;
    }
    return hash.toRadixString(16).padLeft(16, '0');
  }

  static String _detectExtension(String fileName) {
    final lower = fileName.trim().toLowerCase();
    if (lower.endsWith('.csv')) return 'csv';
    return 'xlsx';
  }

  static ProductImportBatch _entryToBatch(UploadedExcelFileEntry row) {
    final createdIds = _decodeStringList(row.createdProductIdsJson);
    final categories = _decodeStringList(row.categoriesJson);
    final snapshots = _decodeSnapshots(row.updatedSnapshotsJson);
    final hasFile = row.fileBytes.isNotEmpty;
    return ProductImportBatch(
      batchId: row.id,
      fileName: row.fileName,
      sheetName: row.sheetName,
      importedAtUtc: row.importedAtUtc.toUtc(),
      createdProductIds: createdIds,
      updatedSnapshots: snapshots,
      skippedCount: row.skippedCount,
      categories: categories,
      fileSizeBytes: row.fileSizeBytes > 0 ? row.fileSizeBytes : row.fileBytes.length,
      hasStoredFile: hasFile,
      isService: row.isService,
    );
  }

  static List<String> _decodeStringList(String raw) {
    if (raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded.map((e) => e.toString()).toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  static List<ProductImportRollbackSnapshot> _decodeSnapshots(String raw) {
    if (raw.trim().isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      return decoded
          .map(
            (e) => ProductImportRollbackSnapshot.fromJson(
              e as Map<String, dynamic>,
            ),
          )
          .toList(growable: false);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _migrateLegacyBatchesIfNeeded() async {
    final legacy = legacyPrefsStore;
    if (legacy == null) return;
    final legacyBatches = await legacy.getBatches();
    if (legacyBatches.isEmpty) return;

    for (final batch in legacyBatches) {
      final existing = await database.getUploadedExcelFileById(batch.batchId);
      if (existing != null) continue;
      await addBatch(batch);
    }
    await legacy.clearAll();
  }

  @override
  Future<List<ProductImportBatch>> getBatches() async {
    await _migrateLegacyBatchesIfNeeded();
    final rows = await database.getAllUploadedExcelFiles();
    return List.unmodifiable(rows.map(_entryToBatch));
  }

  @override
  Future<void> addBatch(
    ProductImportBatch batch, {
    Uint8List? fileBytes,
  }) async {
    final bytes = fileBytes ?? Uint8List(0);
    final now = DateTime.now();
    await database.upsertUploadedExcelFile(
      UploadedExcelFilesCompanion(
        id: drift.Value(batch.batchId),
        fileName: drift.Value(batch.fileName),
        sheetName: drift.Value(batch.sheetName),
        fileExtension: drift.Value(_detectExtension(batch.fileName)),
        fileBytes: drift.Value(bytes),
        fileSizeBytes: drift.Value(
          bytes.isNotEmpty ? bytes.length : batch.fileSizeBytes,
        ),
        contentHash: drift.Value(_computeFnv1a64Hex(bytes)),
        addedCount: drift.Value(batch.addedCount),
        updatedCount: drift.Value(batch.updatedCount),
        skippedCount: drift.Value(batch.skippedCount),
        createdProductIdsJson: drift.Value(jsonEncode(batch.createdProductIds)),
        updatedSnapshotsJson: drift.Value(
          jsonEncode(batch.updatedSnapshots.map((s) => s.toJson()).toList()),
        ),
        categoriesJson: drift.Value(jsonEncode(batch.categories)),
        isService: drift.Value(batch.isService),
        importedAtUtc: drift.Value(batch.importedAtUtc.toUtc()),
        uuid: drift.Value(UuidGenerator.newUuidV4()),
        updatedAt: drift.Value(now),
        deletedAt: const drift.Value(null),
      ),
    );
  }

  @override
  Future<Uint8List?> getBatchFileBytes(String batchId) async {
    final row = await database.getUploadedExcelFileById(batchId);
    if (row == null || row.fileBytes.isEmpty) return null;
    return row.fileBytes;
  }

  @override
  Future<void> removeBatch(String batchId) async {
    await database.softDeleteUploadedExcelFile(batchId);
    await legacyPrefsStore?.removeBatch(batchId);
  }

  @override
  Future<void> clearAll() async {
    await database.clearUploadedExcelFiles();
    await legacyPrefsStore?.clearAll();
  }
}
