import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Ensures BillX's SQLite database resides inside Application Support rather than
/// Documents (drift_flutter's legacy default), performing an idempotent one-time
/// move of an existing database and WAL/SHM sidecar files if found.
class DatabaseStorageMigrator {
  const DatabaseStorageMigrator._();

  static const String defaultDatabaseName = 'billx_database';

  static String databaseFileName([String dbName = defaultDatabaseName]) =>
      '$dbName.sqlite';

  /// Default zero-argument callback for `DriftNativeOptions.databaseDirectory`.
  static Future<Directory> prepareDefaultDirectory() =>
      prepareDatabaseDirectory();

  /// Resolves the live database [File] inside Application Support (creating
  /// the directory and migrating any legacy Documents DB if needed).
  static Future<File> resolveDatabaseFile({
    String dbName = defaultDatabaseName,
    Future<Directory> Function()? supportDirProvider,
    Future<Directory> Function()? documentsDirProvider,
  }) async {
    final supportDir = await prepareDatabaseDirectory(
      dbName: dbName,
      supportDirProvider: supportDirProvider,
      documentsDirProvider: documentsDirProvider,
    );
    return _childFile(supportDir, databaseFileName(dbName));
  }

  /// Prepares the Application Support directory and executes a one-time move
  /// of `<documents>/<dbName>.sqlite` (plus `-wal` and `-shm`) if the target
  /// database does not yet exist.
  static Future<Directory> prepareDatabaseDirectory({
    String dbName = defaultDatabaseName,
    Future<Directory> Function()? supportDirProvider,
    Future<Directory> Function()? documentsDirProvider,
  }) async {
    final supportDir = await (supportDirProvider ?? getApplicationSupportDirectory)();
    if (!await supportDir.exists()) {
      await supportDir.create(recursive: true);
    }

    Directory? docsDir;
    try {
      docsDir = await (documentsDirProvider ?? getApplicationDocumentsDirectory)();
    } catch (_) {
      docsDir = null;
    }

    if (docsDir != null && docsDir.path != supportDir.path) {
      await migrateDatabaseFilesIfNeeded(
        fromDir: docsDir,
        toDir: supportDir,
        dbName: dbName,
      );
    }

    return supportDir;
  }

  /// Moves [dbName].sqlite and any `-wal`/`-shm` sidecars from [fromDir] to
  /// [toDir] only when [toDir] does not already contain the database file.
  ///
  /// Returns `true` if a migration move was performed.
  static Future<bool> migrateDatabaseFilesIfNeeded({
    required Directory fromDir,
    required Directory toDir,
    String dbName = defaultDatabaseName,
  }) async {
    if (fromDir.path == toDir.path) return false;
    final mainName = databaseFileName(dbName);
    final legacyMain = _childFile(fromDir, mainName);
    if (!await legacyMain.exists()) return false;

    final targetMain = _childFile(toDir, mainName);
    if (await targetMain.exists()) {
      return false;
    }

    if (!await toDir.exists()) {
      await toDir.create(recursive: true);
    }

    // Copy to a staging filename first and rename into place so a mid-move
    // interruption never leaves a partial file masquerading as the live DB.
    final stagingMain = _childFile(toDir, '$mainName.migrating');
    if (await stagingMain.exists()) {
      await stagingMain.delete();
    }
    await legacyMain.copy(stagingMain.path);
    await stagingMain.rename(targetMain.path);

    for (final suffix in const ['-wal', '-shm']) {
      final sidecarName = '$mainName$suffix';
      final legacySidecar = _childFile(fromDir, sidecarName);
      if (await legacySidecar.exists()) {
        final targetSidecar = _childFile(toDir, sidecarName);
        if (!await targetSidecar.exists()) {
          await legacySidecar.copy(targetSidecar.path);
        }
        try {
          await legacySidecar.delete();
        } catch (_) {}
      }
    }

    try {
      await legacyMain.delete();
    } catch (_) {}

    return true;
  }

  static File _childFile(Directory dir, String name) {
    final sep = Platform.pathSeparator;
    final cleanBase = dir.path.endsWith(sep)
        ? dir.path.substring(0, dir.path.length - 1)
        : dir.path;
    return File('$cleanBase$sep$name');
  }
}
