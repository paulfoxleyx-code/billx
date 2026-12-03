import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../database/app_database.dart';
import '../database/database_storage_migrator.dart';
import '../security/pin_hasher.dart';
import '../services/app_info_service.dart';
import '../services/zip_archive.dart';

class BackupValidationException implements Exception {
  final String message;

  const BackupValidationException(this.message);

  @override
  String toString() => message;
}

class BackupManifest {
  static const String currentFormat = 'billx-backup-v1';

  final String format;
  final DateTime createdAt;
  final String appVersion;
  final int schemaVersion;
  final String? logoEntry;
  final Map<String, BackupEntryDigest> entries;
  final String checksum;

  const BackupManifest({
    required this.format,
    required this.createdAt,
    required this.appVersion,
    required this.schemaVersion,
    this.logoEntry,
    required this.entries,
    required this.checksum,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'format': format,
        'createdAt': createdAt.toUtc().toIso8601String(),
        'appVersion': appVersion,
        'schemaVersion': schemaVersion,
        if (logoEntry != null) 'logoEntry': logoEntry,
        'entries': entries.map((k, v) => MapEntry(k, v.toJson())),
        'checksum': checksum,
      };

  static BackupManifest fromJson(Map<String, dynamic> json) {
    final format = json['format']?.toString() ?? '';
    final rawCreatedAt = json['createdAt']?.toString() ?? '';
    final createdAt = DateTime.tryParse(rawCreatedAt)?.toUtc();
    if (createdAt == null) {
      throw const BackupValidationException(
        'Backup manifest has an invalid or missing createdAt timestamp.',
      );
    }
    final appVersion = json['appVersion']?.toString() ?? '';
    final schemaVersionRaw = json['schemaVersion'];
    final schemaVersion = schemaVersionRaw is int
        ? schemaVersionRaw
        : int.tryParse(schemaVersionRaw?.toString() ?? '');
    if (schemaVersion == null || schemaVersion < 1) {
      throw const BackupValidationException(
        'Backup manifest has an invalid schema version.',
      );
    }
    final checksum = json['checksum']?.toString() ?? '';
    final rawEntries = json['entries'];
    if (rawEntries is! Map<String, dynamic>) {
      throw const BackupValidationException(
        'Backup manifest is missing entry checksums.',
      );
    }
    final parsedEntries = <String, BackupEntryDigest>{};
    for (final entry in rawEntries.entries) {
      if (entry.value is! Map<String, dynamic>) {
        throw BackupValidationException(
          'Malformed entry checksum metadata for ${entry.key}.',
        );
      }
      parsedEntries[entry.key] = BackupEntryDigest.fromJson(
        entry.value as Map<String, dynamic>,
      );
    }

    return BackupManifest(
      format: format,
      createdAt: createdAt,
      appVersion: appVersion,
      schemaVersion: schemaVersion,
      logoEntry: json['logoEntry']?.toString(),
      entries: parsedEntries,
      checksum: checksum,
    );
  }

  /// Computes the canonical manifest checksum over sorted archived entry
  /// hashes and byte sizes.
  static String computeCanonicalChecksum(
    Map<String, BackupEntryDigest> entries,
  ) {
    final sortedKeys = entries.keys.toList()..sort();
    final canonical = StringBuffer();
    for (final key in sortedKeys) {
      final d = entries[key]!;
      canonical.write('$key:${d.size}:${d.sha256Hex}\n');
    }
    return _sha256Hex(utf8.encode(canonical.toString()));
  }

  static String _sha256Hex(List<int> bytes) {
    final digest = PinHasher.sha256(bytes);
    return digest.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
  }
}

class BackupEntryDigest {
  final String sha256Hex;
  final int size;

  const BackupEntryDigest({
    required this.sha256Hex,
    required this.size,
  });

  Map<String, dynamic> toJson() => <String, dynamic>{
        'sha256': sha256Hex,
        'size': size,
      };

  static BackupEntryDigest fromJson(Map<String, dynamic> json) {
    final sha = json['sha256']?.toString() ?? '';
    final sizeRaw = json['size'];
    final size =
        sizeRaw is int ? sizeRaw : int.tryParse(sizeRaw?.toString() ?? '');
    if (sha.isEmpty || size == null || size < 0) {
      throw const BackupValidationException('Invalid entry digest in manifest.');
    }
    return BackupEntryDigest(sha256Hex: sha, size: size);
  }
}

class BackupCreationResult {
  final File file;
  final BackupManifest manifest;
  final int sizeBytes;
  final bool includesLogo;

  const BackupCreationResult({
    required this.file,
    required this.manifest,
    required this.sizeBytes,
    required this.includesLogo,
  });
}

class BackupRestoreResult {
  final BackupManifest manifest;
  final File preRestoreSnapshotFile;
  final int migratedFromSchemaVersion;
  final int currentSchemaVersion;
  final bool restoredLogo;
  final DateTime restoredAt;

  const BackupRestoreResult({
    required this.manifest,
    required this.preRestoreSnapshotFile,
    required this.migratedFromSchemaVersion,
    required this.currentSchemaVersion,
    required this.restoredLogo,
    required this.restoredAt,
  });
}

class _ValidatedBackupPayload {
  final BackupManifest manifest;
  final Uint8List databaseBytes;
  final Map<String, dynamic> settingsJson;
  final Uint8List? logoBytes;
  final String? logoEntryName;

  const _ValidatedBackupPayload({
    required this.manifest,
    required this.databaseBytes,
    required this.settingsJson,
    this.logoBytes,
    this.logoEntryName,
  });
}

/// Creates verified `.zip` backups containing a consistent SQLite snapshot
/// (`VACUUM INTO`), store logo, typed `SharedPreferences` JSON, and a
/// checksummed `manifest.json`; restores with pre-restore snapshot, full
/// validation, and automatic schema migration for older backups.
class BackupService {
  static const String manifestPath = 'manifest.json';
  static const String databaseEntryPath = 'database/billx_database.sqlite';
  static const String settingsEntryPath = 'settings/settings.json';
  static const String keyLogoPath = 'billx_pref_logo_path';

  final Future<AppDatabase> Function() getDatabase;
  final Future<void> Function() closeDatabase;
  final Future<void> Function()? rewireAfterRestore;
  final Future<SharedPreferences> Function() getSharedPreferences;
  final Future<Directory> Function() getBackupsDirectory;
  final Future<File> Function() resolveLiveDatabaseFile;
  final Future<Directory> Function() getLogosDirectory;
  final String Function() getAppVersion;
  final DateTime Function() clock;

  BackupService({
    required this.getDatabase,
    required this.closeDatabase,
    this.rewireAfterRestore,
    Future<SharedPreferences> Function()? getSharedPreferences,
    Future<Directory> Function()? getBackupsDirectory,
    Future<File> Function()? resolveLiveDatabaseFile,
    Future<Directory> Function()? getLogosDirectory,
    String Function()? getAppVersion,
    DateTime Function()? clock,
  })  : getSharedPreferences =
            getSharedPreferences ?? SharedPreferences.getInstance,
        getBackupsDirectory =
            getBackupsDirectory ?? _defaultBackupsDirectory,
        resolveLiveDatabaseFile =
            resolveLiveDatabaseFile ?? DatabaseStorageMigrator.resolveDatabaseFile,
        getLogosDirectory = getLogosDirectory ?? _defaultLogosDirectory,
        getAppVersion = getAppVersion ?? _defaultAppVersion,
        clock = clock ?? (() => DateTime.now().toUtc());

  static Future<Directory> _defaultBackupsDirectory() async {
    final support = await DatabaseStorageMigrator.prepareDefaultDirectory();
    final dir = Directory('${support.path}${Platform.pathSeparator}backups');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<Directory> _defaultLogosDirectory() async {
    final support = await DatabaseStorageMigrator.prepareDefaultDirectory();
    final dir = Directory('${support.path}${Platform.pathSeparator}logos');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static String _defaultAppVersion() {
    final info = AppInfoService.instance;
    return '${info.version}+${info.buildNumber}';
  }

  /// Creates a consistent `.zip` backup archive containing DB snapshot,
  /// non-secret settings JSON, optional store logo file, and manifest.
  Future<BackupCreationResult> createBackup({
    File? outputFile,
    bool isPreRestoreSnapshot = false,
  }) async {
    final stageDir = await Directory.systemTemp.createTemp('billx_backup_');
    try {
      final now = clock().toUtc();
      final db = await getDatabase();
      final snapshotDbFile = File(
        '${stageDir.path}${Platform.pathSeparator}snapshot.sqlite',
      );
      await db.createVacuumSnapshot(snapshotDbFile);
      final dbBytes = await snapshotDbFile.readAsBytes();

      final prefs = await getSharedPreferences();
      final exportedSettings = _exportSharedPreferences(prefs);
      final settingsBytes = Uint8List.fromList(
        utf8.encode(jsonEncode(exportedSettings)),
      );

      final entries = <ZipArchiveEntry>[
        ZipArchiveEntry(name: databaseEntryPath, bytes: dbBytes),
        ZipArchiveEntry(name: settingsEntryPath, bytes: settingsBytes),
      ];

      String? logoEntryName;
      final rawLogoPath = prefs.getString(keyLogoPath);
      if (rawLogoPath != null && rawLogoPath.trim().isNotEmpty) {
        final logoFile = File(rawLogoPath.trim());
        if (await logoFile.exists()) {
          final logoBytes = await logoFile.readAsBytes();
          if (logoBytes.isNotEmpty) {
            final ext = _safeExtension(logoFile.path);
            logoEntryName = 'assets/logo$ext';
            entries.add(ZipArchiveEntry(name: logoEntryName, bytes: logoBytes));
          }
        }
      }

      final digestMap = <String, BackupEntryDigest>{};
      for (final item in entries) {
        digestMap[item.name] = BackupEntryDigest(
          sha256Hex: BackupManifest._sha256Hex(item.bytes),
          size: item.bytes.length,
        );
      }

      final manifest = BackupManifest(
        format: BackupManifest.currentFormat,
        createdAt: now,
        appVersion: getAppVersion(),
        schemaVersion: db.schemaVersion,
        logoEntry: logoEntryName,
        entries: digestMap,
        checksum: BackupManifest.computeCanonicalChecksum(digestMap),
      );

      final manifestBytes = Uint8List.fromList(
        utf8.encode(const JsonEncoder.withIndent('  ').convert(manifest.toJson())),
      );
      final allEntries = <ZipArchiveEntry>[
        ...entries,
        ZipArchiveEntry(name: manifestPath, bytes: manifestBytes),
      ];
      final zipBytes = ZipArchive.encode(allEntries);

      final targetFile = outputFile ??
          await _nextBackupFile(
            now: now,
            prefix: isPreRestoreSnapshot ? 'pre_restore' : 'billx_backup',
          );
      if (!await targetFile.parent.exists()) {
        await targetFile.parent.create(recursive: true);
      }

      final tempOut = File('${targetFile.path}.tmp');
      await tempOut.writeAsBytes(zipBytes, flush: true);
      if (await targetFile.exists()) {
        await targetFile.delete();
      }
      await tempOut.rename(targetFile.path);

      return BackupCreationResult(
        file: targetFile,
        manifest: manifest,
        sizeBytes: zipBytes.length,
        includesLogo: logoEntryName != null,
      );
    } finally {
      try {
        if (await stageDir.exists()) {
          await stageDir.delete(recursive: true);
        }
      } catch (_) {}
    }
  }

  /// Validates [zipFile] archive structure, manifest checksum, entry digests,
  /// schema compatibility, and SQLite header without mutating live data.
  Future<BackupManifest> validateBackupFile(File zipFile) async {
    final validated = await _readAndValidateArchive(zipFile);
    return validated.manifest;
  }

  /// Validates [zipFile], migrates older database snapshots cleanly in a
  /// temporary workspace, takes a safety snapshot of current live data first,
  /// and atomically restores database, logo, and settings.
  Future<BackupRestoreResult> restoreBackup(File zipFile) async {
    final validated = await _readAndValidateArchive(zipFile);
    final stageDir = await Directory.systemTemp.createTemp('billx_restore_');

    BackupCreationResult? preRestoreSnapshot;
    try {
      // 1. Stage the archived DB into temp storage and run SQLite check +
      // Drift migrations (e.g. schema v1 -> v2) before touching live files.
      final stagedDbFile = File(
        '${stageDir.path}${Platform.pathSeparator}staged_restore.sqlite',
      );
      await stagedDbFile.writeAsBytes(validated.databaseBytes, flush: true);

      final migratedFromVersion = validated.manifest.schemaVersion;
      final previousWarnSetting =
          driftRuntimeOptions.dontWarnAboutMultipleDatabases;
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      final stagedDb = AppDatabase(NativeDatabase(stagedDbFile));
      try {
        final integrity = await stagedDb.customSelect('PRAGMA quick_check').get();
        final status = integrity.isNotEmpty
            ? integrity.first.data.values.first?.toString().toLowerCase()
            : null;
        if (status != 'ok') {
          throw BackupValidationException(
            'Database integrity check failed (${status ?? 'unknown error'}).',
          );
        }

        // Trigger schema initialization / stepByStep migration cleanly and read
        // back user_version to confirm it matches currentSchemaVersion.
        final uvRows = await stagedDb.customSelect('PRAGMA user_version').get();
        final userVersion = uvRows.isNotEmpty
            ? int.tryParse(uvRows.first.data.values.first?.toString() ?? '') ?? 0
            : 0;
        if (userVersion != AppDatabase.currentSchemaVersion) {
          throw BackupValidationException(
            'Restored database schema v$userVersion does not match v${AppDatabase.currentSchemaVersion}.',
          );
        }

        // Snapshot clean defragmented SQLite binary after migration so WAL state
        // from staging does not stay behind.
        final cleanMigratedFile = File(
          '${stageDir.path}${Platform.pathSeparator}migrated_clean.sqlite',
        );
        await stagedDb.createVacuumSnapshot(cleanMigratedFile);
        await stagedDb.close();

        // 2. Snapshot current live data BEFORE replacing anything.
        preRestoreSnapshot = await createBackup(isPreRestoreSnapshot: true);

        // 3. Close live DB handle and swap database, logo, and settings cleanly.
        final liveDbFile = await resolveLiveDatabaseFile();
        final prefs = await getSharedPreferences();
        await closeDatabase();

        try {
          if (!await liveDbFile.parent.exists()) {
            await liveDbFile.parent.create(recursive: true);
          }

          for (final suffix in const ['-wal', '-shm']) {
            final sidecar = File('${liveDbFile.path}$suffix');
            if (await sidecar.exists()) {
              await sidecar.delete();
            }
          }

          final stagingSwap = File('${liveDbFile.path}.restoring');
          await cleanMigratedFile.copy(stagingSwap.path);
          if (await liveDbFile.exists()) {
            await liveDbFile.delete();
          }
          await stagingSwap.rename(liveDbFile.path);

          String? restoredLogoPath;
          if (validated.logoBytes != null && validated.logoBytes!.isNotEmpty) {
            final logosDir = await getLogosDirectory();
            final ext = _safeExtension(validated.logoEntryName ?? '.png');
            final restoredLogoFile = File(
              '${logosDir.path}${Platform.pathSeparator}store_logo$ext',
            );
            await restoredLogoFile.writeAsBytes(
              validated.logoBytes!,
              flush: true,
            );
            restoredLogoPath = restoredLogoFile.path;
          }

          await _applyRestoredSettings(
            prefs: prefs,
            settingsJson: validated.settingsJson,
            restoredLogoPath: restoredLogoPath,
          );

          if (rewireAfterRestore != null) {
            await rewireAfterRestore!();
          }

          return BackupRestoreResult(
            manifest: validated.manifest,
            preRestoreSnapshotFile: preRestoreSnapshot.file,
            migratedFromSchemaVersion: migratedFromVersion,
            currentSchemaVersion: AppDatabase.currentSchemaVersion,
            restoredLogo: restoredLogoPath != null,
            restoredAt: clock().toUtc(),
          );
        } catch (restoreError) {
          // Best-effort rollback from the pre-restore snapshot when swap fails.
          await _rollbackFromSnapshot(
            snapshotZip: preRestoreSnapshot.file,
            liveDbFile: liveDbFile,
            prefs: prefs,
          );
          rethrow;
        }
      } catch (e) {
        try {
          await stagedDb.close();
        } catch (_) {}
        if (e is BackupValidationException) rethrow;
        throw BackupValidationException('Invalid or corrupted database backup: $e');
      } finally {
        driftRuntimeOptions.dontWarnAboutMultipleDatabases =
            previousWarnSetting;
      }
    } finally {
      try {
        if (await stageDir.exists()) {
          await stageDir.delete(recursive: true);
        }
      } catch (_) {}
    }
  }

  /// Lists valid `.zip` backup archives available in [getBackupsDirectory],
  /// sorted newest first.
  Future<List<File>> listLocalBackups() async {
    final dir = await getBackupsDirectory();
    if (!await dir.exists()) return const [];
    final files = <File>[];
    await for (final entity in dir.list()) {
      if (entity is File && entity.path.toLowerCase().endsWith('.zip')) {
        files.add(entity);
      }
    }
    files.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    return files;
  }

  Future<_ValidatedBackupPayload> _readAndValidateArchive(File zipFile) async {
    if (!await zipFile.exists()) {
      throw const BackupValidationException('Selected backup file does not exist.');
    }
    final rawZip = await zipFile.readAsBytes();
    if (rawZip.isEmpty) {
      throw const BackupValidationException('Selected backup file is empty.');
    }

    final Map<String, Uint8List> archiveMap;
    try {
      archiveMap = ZipArchive.decode(rawZip);
    } on FormatException catch (e) {
      throw BackupValidationException('Invalid ZIP archive: ${e.message}');
    }

    final manifestBytes = archiveMap[manifestPath];
    final dbBytes = archiveMap[databaseEntryPath];
    final settingsBytes = archiveMap[settingsEntryPath];
    if (manifestBytes == null) {
      throw const BackupValidationException('Backup is missing manifest.json.');
    }
    if (dbBytes == null || dbBytes.length < 16) {
      throw const BackupValidationException(
        'Backup is missing a valid database snapshot.',
      );
    }
    if (settingsBytes == null) {
      throw const BackupValidationException('Backup is missing settings.json.');
    }

    final Map<String, dynamic> manifestMap;
    try {
      final decoded = jsonDecode(utf8.decode(manifestBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('manifest root is not an object');
      }
      manifestMap = decoded;
    } catch (_) {
      throw const BackupValidationException('Backup manifest.json is corrupted.');
    }

    final manifest = BackupManifest.fromJson(manifestMap);
    if (manifest.format != BackupManifest.currentFormat) {
      throw BackupValidationException(
        'Unsupported backup format: ${manifest.format}',
      );
    }
    if (manifest.schemaVersion > AppDatabase.currentSchemaVersion) {
      throw BackupValidationException(
        'This backup uses schema v${manifest.schemaVersion}, which requires a newer version of SM BillX.',
      );
    }

    final expectedChecksum =
        BackupManifest.computeCanonicalChecksum(manifest.entries);
    if (manifest.checksum.toLowerCase() != expectedChecksum.toLowerCase()) {
      throw const BackupValidationException(
        'Backup manifest checksum mismatch.',
      );
    }

    // Verify SHA-256 and byte length for every entry registered in manifest.
    for (final entry in manifest.entries.entries) {
      final bytes = archiveMap[entry.key];
      if (bytes == null) {
        throw BackupValidationException(
          'Missing archived file declared in manifest: ${entry.key}',
        );
      }
      if (bytes.length != entry.value.size ||
          BackupManifest._sha256Hex(bytes) !=
              entry.value.sha256Hex.toLowerCase()) {
        throw BackupValidationException(
          'Checksum verification failed for ${entry.key}.',
        );
      }
    }

    // Verify SQLite magic header ("SQLite format 3\0").
    const sqliteHeader = 'SQLite format 3\x00';
    final actualHeader = String.fromCharCodes(dbBytes.sublist(0, 16));
    if (actualHeader != sqliteHeader) {
      throw const BackupValidationException(
        'Archived database snapshot does not have a valid SQLite header.',
      );
    }

    final Map<String, dynamic> settingsJson;
    try {
      final decoded = jsonDecode(utf8.decode(settingsBytes));
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('settings root is not an object');
      }
      settingsJson = decoded;
    } catch (_) {
      throw const BackupValidationException('Backup settings.json is corrupted.');
    }

    Uint8List? logoBytes;
    if (manifest.logoEntry != null && manifest.logoEntry!.isNotEmpty) {
      logoBytes = archiveMap[manifest.logoEntry!];
    }

    return _ValidatedBackupPayload(
      manifest: manifest,
      databaseBytes: dbBytes,
      settingsJson: settingsJson,
      logoBytes: logoBytes,
      logoEntryName: manifest.logoEntry,
    );
  }

  Future<void> _rollbackFromSnapshot({
    required File snapshotZip,
    required File liveDbFile,
    required SharedPreferences prefs,
  }) async {
    try {
      final payload = await _readAndValidateArchive(snapshotZip);
      for (final suffix in const ['-wal', '-shm']) {
        final sidecar = File('${liveDbFile.path}$suffix');
        if (await sidecar.exists()) {
          await sidecar.delete();
        }
      }
      await liveDbFile.writeAsBytes(payload.databaseBytes, flush: true);
      await _applyRestoredSettings(
        prefs: prefs,
        settingsJson: payload.settingsJson,
        restoredLogoPath: null,
        keepExistingLogoIfUnchanged: true,
      );
      if (rewireAfterRestore != null) {
        await rewireAfterRestore!();
      }
    } catch (_) {}
  }

  Future<File> _nextBackupFile({
    required DateTime now,
    required String prefix,
  }) async {
    final dir = await getBackupsDirectory();
    final ts = _timestampSlug(now);
    return File('${dir.path}${Platform.pathSeparator}${prefix}_$ts.zip');
  }

  static String _timestampSlug(DateTime dt) {
    final u = dt.toUtc();
    String two(int n) => n.toString().padLeft(2, '0');
    String three(int n) => n.toString().padLeft(3, '0');
    return '${u.year}${two(u.month)}${two(u.day)}_${two(u.hour)}${two(u.minute)}${two(u.second)}_${three(u.millisecond)}';
  }

  static String _safeExtension(String path) {
    final dot = path.lastIndexOf('.');
    if (dot < 0 || dot == path.length - 1) return '.png';
    final rawExt = path.substring(dot).toLowerCase();
    return RegExp(r'^\.[a-z0-9]{1,6}$').hasMatch(rawExt) ? rawExt : '.png';
  }

  static Map<String, dynamic> _exportSharedPreferences(
    SharedPreferences prefs,
  ) {
    final keys = prefs.getKeys().where((k) => k.startsWith('billx_')).toList()
      ..sort();
    final exported = <String, dynamic>{};
    for (final key in keys) {
      final value = prefs.get(key);
      if (value is String) {
        exported[key] = <String, dynamic>{'type': 'string', 'value': value};
      } else if (value is bool) {
        exported[key] = <String, dynamic>{'type': 'bool', 'value': value};
      } else if (value is int) {
        exported[key] = <String, dynamic>{'type': 'int', 'value': value};
      } else if (value is double) {
        exported[key] = <String, dynamic>{'type': 'double', 'value': value};
      } else if (value is List<String>) {
        exported[key] = <String, dynamic>{'type': 'stringList', 'value': value};
      } else if (value is List<dynamic>) {
        exported[key] = <String, dynamic>{
          'type': 'stringList',
          'value': value.map((e) => e.toString()).toList(),
        };
      }
    }
    return <String, dynamic>{
      'schema': 1,
      'preferences': exported,
    };
  }

  static Future<void> _applyRestoredSettings({
    required SharedPreferences prefs,
    required Map<String, dynamic> settingsJson,
    required String? restoredLogoPath,
    bool keepExistingLogoIfUnchanged = false,
  }) async {
    final existingKeys =
        prefs.getKeys().where((k) => k.startsWith('billx_')).toList();
    for (final key in existingKeys) {
      await prefs.remove(key);
    }

    final rawMap = settingsJson['preferences'];
    if (rawMap is Map<String, dynamic>) {
      for (final entry in rawMap.entries) {
        if (!entry.key.startsWith('billx_') || entry.value is! Map) continue;
        final typed = entry.value as Map<dynamic, dynamic>;
        final type = typed['type']?.toString();
        final value = typed['value'];
        switch (type) {
          case 'string':
            if (value is String) await prefs.setString(entry.key, value);
            break;
          case 'bool':
            if (value is bool) await prefs.setBool(entry.key, value);
            break;
          case 'int':
            if (value is int) await prefs.setInt(entry.key, value);
            break;
          case 'double':
            if (value is num) await prefs.setDouble(entry.key, value.toDouble());
            break;
          case 'stringList':
            if (value is List) {
              await prefs.setStringList(
                entry.key,
                value.map((e) => e.toString()).toList(),
              );
            }
            break;
        }
      }
    }

    if (restoredLogoPath != null) {
      await prefs.setString(keyLogoPath, restoredLogoPath);
    } else if (!keepExistingLogoIfUnchanged) {
      await prefs.remove(keyLogoPath);
    }
  }
}
