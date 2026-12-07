import 'dart:typed_data';

import 'backup_storage.dart';

/// Summary returned after saving an auto-backup and enforcing retention.
class BackupRetentionResult {
  final BackupSaveResult saved;
  final List<String> deletedIds;
  final int retainedCount;

  const BackupRetentionResult({
    required this.saved,
    required this.deletedIds,
    required this.retainedCount,
  });
}

/// Saves auto-backups into [BackupStorage], replaces any earlier same-day file
/// owned by this app, and prunes owned auto-saved files beyond [maxRetained].
class BackupRetentionManager {
  static const int maxRetained = 14;
  static final RegExp _dateSuffixRegex = RegExp(r'_(\d{4}-\d{2}-\d{2})\.xlsx$');

  const BackupRetentionManager();

  /// Saves [bytes] as [fileName] into [storage], removes older same-day files
  /// owned by this app, and deletes older owned backups beyond 14 files.
  ///
  /// Never deletes before [storage.save] succeeds so a failed save cannot
  /// destroy existing backups.
  Future<BackupRetentionResult> saveAutoBackupWithRetention({
    required BackupStorage storage,
    required String fileName,
    required Uint8List bytes,
    required DateTime localDate,
    int keepNewest = maxRetained,
  }) async {
    final savedResult = await storage.save(fileName, bytes);
    final savedId = savedResult.entry.id;
    final targetDayTag = _formatYmd(localDate);

    final owned = await storage.listOwned();
    final deletedIds = <String>[];

    // 1. Replace any earlier auto-saved file from the exact same local day.
    final sameDayOthers = owned.where((entry) {
      if (entry.id == savedId) return false;
      final entryDayTag = extractDateTag(entry);
      return entryDayTag == targetDayTag || entry.name == fileName;
    }).toList(growable: false);

    for (final dup in sameDayOthers) {
      await storage.deleteOwned(dup.id);
      deletedIds.add(dup.id);
    }

    // 2. Retain at most `keepNewest` (default 14) newest owned auto-saves.
    final deletedSet = deletedIds.toSet();
    final remaining = owned
        .where((e) => !deletedSet.contains(e.id))
        .toList();

    if (!remaining.any((e) => e.id == savedId)) {
      remaining.insert(0, savedResult.entry);
    }

    remaining.sort((a, b) {
      if (a.id == savedId && b.id != savedId) return -1;
      if (b.id == savedId && a.id != savedId) return 1;
      final dateCmp = extractDateTag(b).compareTo(extractDateTag(a));
      if (dateCmp != 0) return dateCmp;
      return b.savedAt.compareTo(a.savedAt);
    });

    if (remaining.length > keepNewest) {
      for (final stale in remaining.sublist(keepNewest)) {
        await storage.deleteOwned(stale.id);
        deletedIds.add(stale.id);
      }
    }

    final keptCount =
        remaining.length > keepNewest ? keepNewest : remaining.length;

    return BackupRetentionResult(
      saved: savedResult,
      deletedIds: List<String>.unmodifiable(deletedIds),
      retainedCount: keptCount,
    );
  }

  /// Extracts `yyyy-MM-dd` from `BillX_Backup_<slug>_<yyyy-MM-dd>.xlsx` when
  /// available, falling back to the entry's local modification date.
  static String extractDateTag(StoredBackupEntry entry) {
    final match = _dateSuffixRegex.firstMatch(entry.name);
    if (match != null) {
      return match.group(1)!;
    }
    return _formatYmd(entry.savedAt.toLocal());
  }

  static String _formatYmd(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
