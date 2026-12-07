import 'dart:io';
import 'dart:typed_data';

import 'package:billx_storage/billx_storage.dart';
import 'package:path_provider/path_provider.dart';

/// Metadata for a single auto-saved `.xlsx` backup owned by this installation.
class StoredBackupEntry {
  final String id;
  final String name;
  final DateTime savedAt;
  final int? sizeBytes;

  const StoredBackupEntry({
    required this.id,
    required this.name,
    required this.savedAt,
    this.sizeBytes,
  });
}

/// Outcome returned by [BackupStorage.save].
class BackupSaveResult {
  final StoredBackupEntry entry;
  final String locationLabel;

  const BackupSaveResult({
    required this.entry,
    required this.locationLabel,
  });
}

/// Thrown when legacy Android (`<= 9`) external storage write permission is missing.
class BackupStoragePermissionException implements Exception {
  final String message;

  const BackupStoragePermissionException(this.message);

  @override
  String toString() => message;
}

/// Storage backend abstraction for auto-saved `.xlsx` snapshots.
///
/// Only files owned/created by this app installation should be visible in
/// [listOwned] and removable via [deleteOwned]. Manual `"Save to..."` exports
/// do NOT use [BackupStorage] and are never pruned by retention.
abstract class BackupStorage {
  /// Human-readable display label (for example `"Documents/BillX"`).
  String get locationLabel;

  /// Saves [bytes] under [name] inside this app's auto-backup location.
  Future<BackupSaveResult> save(String name, Uint8List bytes);

  /// Lists owned auto-saved `.xlsx` files sorted newest-first.
  Future<List<StoredBackupEntry>> listOwned();

  /// Deletes an owned auto-saved `.xlsx` file by its backend [id].
  Future<void> deleteOwned(String id);
}

/// In-memory deterministic [BackupStorage] fake for unit and widget tests.
class FakeBackupStorage implements BackupStorage {
  @override
  final String locationLabel;

  final DateTime Function() clock;
  final List<StoredBackupEntry> _entries = [];
  final Map<String, Uint8List> _contents = {};
  final List<String> deletedIds = [];

  Object? failSaveWith;
  Object? failListWith;
  Object? failDeleteWith;

  int _seq = 0;

  FakeBackupStorage({
    this.locationLabel = 'Documents/BillX',
    DateTime Function()? clock,
    List<StoredBackupEntry>? initialEntries,
  }) : clock = clock ?? DateTime.now {
    if (initialEntries != null) {
      for (final e in initialEntries) {
        _entries.add(e);
        _contents[e.id] = Uint8List(0);
      }
    }
  }

  Uint8List? bytesForId(String id) => _contents[id];

  @override
  Future<BackupSaveResult> save(String name, Uint8List bytes) async {
    if (failSaveWith != null) {
      throw failSaveWith!;
    }
    _seq += 1;
    // Simulate MediaStore / POSIX replacing exact matching filename when present
    final existingIdx = _entries.indexWhere((e) => e.name == name);
    final id = existingIdx >= 0
        ? _entries[existingIdx].id
        : 'fake://$locationLabel/$name#$_seq';
    final entry = StoredBackupEntry(
      id: id,
      name: name,
      savedAt: clock().toUtc(),
      sizeBytes: bytes.length,
    );
    if (existingIdx >= 0) {
      _entries[existingIdx] = entry;
    } else {
      _entries.add(entry);
    }
    _contents[id] = Uint8List.fromList(bytes);
    return BackupSaveResult(entry: entry, locationLabel: locationLabel);
  }

  @override
  Future<List<StoredBackupEntry>> listOwned() async {
    if (failListWith != null) {
      throw failListWith!;
    }
    final sorted = List<StoredBackupEntry>.from(_entries)
      ..sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return List<StoredBackupEntry>.unmodifiable(sorted);
  }

  @override
  Future<void> deleteOwned(String id) async {
    if (failDeleteWith != null) {
      throw failDeleteWith!;
    }
    _entries.removeWhere((e) => e.id == id);
    _contents.remove(id);
    deletedIds.add(id);
  }
}

/// Android auto-backup storage backed by `packages/billx_storage`.
///
/// - Android 10+ (API 29+): writes through `MediaStore.Files` into
///   `Documents/BillX/` with zero runtime permission.
/// - Android 9 and lower (API 24-28): writes to legacy public `Documents/BillX/`
///   requiring `WRITE_EXTERNAL_STORAGE` (`maxSdkVersion="28"`), optionally
///   prompted when [allowInteractivePermissionPrompt] is `true`.
class AndroidAutoBackupStorage implements BackupStorage {
  static const String defaultRelativeDir = 'Documents/BillX';

  final String relativeDir;
  final bool allowInteractivePermissionPrompt;

  const AndroidAutoBackupStorage({
    this.relativeDir = defaultRelativeDir,
    this.allowInteractivePermissionPrompt = false,
  });

  @override
  String get locationLabel => defaultRelativeDir;

  Future<void> _ensureLegacyPermissionIfNeeded() async {
    final sdkInt = await BillxStoragePlatform.getAndroidSdkInt();
    if (sdkInt >= 29 || sdkInt == 0) return;

    final alreadyGranted = await BillxStoragePlatform.hasLegacyWritePermission();
    if (alreadyGranted) return;

    if (allowInteractivePermissionPrompt) {
      final granted =
          await BillxStoragePlatform.requestLegacyWritePermission();
      if (granted) return;
    }

    throw const BackupStoragePermissionException(
      'Storage permission is required on Android 9 and lower to save auto-backups to Documents/BillX.',
    );
  }

  @override
  Future<BackupSaveResult> save(String name, Uint8List bytes) async {
    await _ensureLegacyPermissionIfNeeded();
    final safeName = _sanitizeFileName(name);
    final saved = await BillxStoragePlatform.saveAutoBackup(
      fileName: safeName,
      bytes: bytes,
      relativeDir: relativeDir,
    );
    return BackupSaveResult(
      entry: StoredBackupEntry(
        id: saved.id,
        name: saved.name,
        savedAt: saved.modifiedAt,
        sizeBytes: saved.sizeBytes,
      ),
      locationLabel: saved.locationLabel,
    );
  }

  @override
  Future<List<StoredBackupEntry>> listOwned() async {
    final items = await BillxStoragePlatform.listOwnedBackups(
      relativeDir: relativeDir,
    );
    final entries = items
        .map(
          (item) => StoredBackupEntry(
            id: item.id,
            name: item.name,
            savedAt: item.modifiedAt,
            sizeBytes: item.sizeBytes,
          ),
        )
        .toList(growable: false);
    return entries;
  }

  @override
  Future<void> deleteOwned(String id) async {
    await BillxStoragePlatform.deleteOwnedBackup(id: id);
  }
}

/// Shared directory-backed [BackupStorage] helper parameterized by root
/// directory resolver, subfolder name, and display label.
abstract class _SubfolderDirectoryBackupStorage implements BackupStorage {
  final Future<Directory> Function() getRootDirectory;
  final String directorySubfolder;
  final DateTime Function() _clock;

  _SubfolderDirectoryBackupStorage({
    required this.getRootDirectory,
    required this.directorySubfolder,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  Future<Directory> _resolveFolder() async {
    final root = await getRootDirectory();
    final folder =
        Directory('${root.path}${Platform.pathSeparator}$directorySubfolder');
    if (!await folder.exists()) {
      await folder.create(recursive: true);
    }
    return folder;
  }

  @override
  Future<BackupSaveResult> save(String name, Uint8List bytes) async {
    final folder = await _resolveFolder();
    final safeName = _sanitizeFileName(name);
    final destFile = File('${folder.path}${Platform.pathSeparator}$safeName');
    final tempFile = File(
      '${folder.path}${Platform.pathSeparator}.tmp_${_clock().microsecondsSinceEpoch}_$safeName',
    );
    await tempFile.writeAsBytes(bytes, flush: true);
    if (await destFile.exists()) {
      await destFile.delete();
    }
    await tempFile.rename(destFile.path);
    final stat = await destFile.stat();

    return BackupSaveResult(
      entry: StoredBackupEntry(
        id: destFile.path,
        name: safeName,
        savedAt: stat.modified.toUtc(),
        sizeBytes: bytes.length,
      ),
      locationLabel: locationLabel,
    );
  }

  @override
  Future<List<StoredBackupEntry>> listOwned() async {
    final folder = await _resolveFolder();
    if (!await folder.exists()) return const [];
    final entries = <StoredBackupEntry>[];
    await for (final entity in folder.list()) {
      if (entity is! File) continue;
      final base = entity.path.split(Platform.pathSeparator).last;
      if (!base.startsWith('BillX_Backup_') || !base.endsWith('.xlsx')) {
        continue;
      }
      final stat = await entity.stat();
      entries.add(
        StoredBackupEntry(
          id: entity.path,
          name: base,
          savedAt: stat.modified.toUtc(),
          sizeBytes: stat.size,
        ),
      );
    }
    entries.sort((a, b) => b.savedAt.compareTo(a.savedAt));
    return List<StoredBackupEntry>.unmodifiable(entries);
  }

  @override
  Future<void> deleteOwned(String id) async {
    final folder = await _resolveFolder();
    final folderCanonical = await folder.resolveSymbolicLinks();
    final target = File(id);
    if (!await target.exists()) return;
    final parentCanonical = await target.parent.resolveSymbolicLinks();
    if (parentCanonical != folderCanonical) {
      return;
    }
    await target.delete();
  }
}

/// iOS auto-backup storage inside `<AppDocuments>/BillX Backups`.
///
/// `UIFileSharingEnabled` and `LSSupportsOpeningDocumentsInPlace` expose only
/// the app Documents folder (kept strictly for `BillX Backups`, while Drift
/// databases and private files remain in Application Support). Note: iOS deletes
/// the app's Documents container when the user deletes the app.
class IosDocumentsBackupStorage extends _SubfolderDirectoryBackupStorage {
  static const String subfolderName = 'BillX Backups';

  IosDocumentsBackupStorage({
    Future<Directory> Function()? getDocumentsDirectory,
    super.clock,
  }) : super(
          getRootDirectory:
              getDocumentsDirectory ?? getApplicationDocumentsDirectory,
          directorySubfolder: subfolderName,
        );

  @override
  String get locationLabel => 'Files app · On My iPhone · Billx · BillX Backups';
}

/// Application-support subfolder fallback for desktop/non-mobile runs & tests.
class FallbackDirectoryBackupStorage extends _SubfolderDirectoryBackupStorage {
  static const String subfolderName = 'excel_auto_backups';

  FallbackDirectoryBackupStorage({
    Future<Directory> Function()? getSupportDirectory,
    super.clock,
  }) : super(
          getRootDirectory:
              getSupportDirectory ?? getApplicationSupportDirectory,
          directorySubfolder: subfolderName,
        );

  @override
  String get locationLabel => 'App Support / Backups';
}

/// Resolves the platform-appropriate auto-backup [BackupStorage] backend.
class PlatformAutoBackupStorage {
  const PlatformAutoBackupStorage._();

  static BackupStorage resolve({
    bool allowInteractivePermissionPrompt = false,
  }) {
    if (Platform.isAndroid) {
      return AndroidAutoBackupStorage(
        allowInteractivePermissionPrompt: allowInteractivePermissionPrompt,
      );
    }
    if (Platform.isIOS) {
      return IosDocumentsBackupStorage();
    }
    return FallbackDirectoryBackupStorage();
  }
}

String _sanitizeFileName(String raw) {
  final stripped = raw.split(RegExp(r'[/\\]')).last.trim();
  if (stripped.isEmpty) return 'BillX_Backup.xlsx';
  final safe = stripped.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
  return safe.toLowerCase().endsWith('.xlsx') ? safe : '$safe.xlsx';
}
