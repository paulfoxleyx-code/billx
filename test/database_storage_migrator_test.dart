import 'dart:io';

import 'package:billx/core/database/database_storage_migrator.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DatabaseStorageMigrator', () {
    late Directory tempRoot;
    late Directory docsDir;
    late Directory supportDir;

    setUp(() async {
      tempRoot = await Directory.systemTemp.createTemp('billx_db_loc_test_');
      docsDir = Directory('${tempRoot.path}${Platform.pathSeparator}documents');
      supportDir =
          Directory('${tempRoot.path}${Platform.pathSeparator}support');
      await docsDir.create(recursive: true);
    });

    tearDown(() async {
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    test('fresh install creates support directory and returns resolved DB file', () async {
      final resolvedDir = await DatabaseStorageMigrator.prepareDatabaseDirectory(
        supportDirProvider: () async => supportDir,
        documentsDirProvider: () async => docsDir,
      );

      expect(resolvedDir.path, supportDir.path);
      expect(await supportDir.exists(), isTrue);

      final dbFile = await DatabaseStorageMigrator.resolveDatabaseFile(
        supportDirProvider: () async => supportDir,
        documentsDirProvider: () async => docsDir,
      );
      expect(
        dbFile.path,
        '${supportDir.path}${Platform.pathSeparator}billx_database.sqlite',
      );
    });

    test('performs one-time move of legacy DB and WAL/SHM sidecars from Documents to Application Support', () async {
      final legacyMain = File(
        '${docsDir.path}${Platform.pathSeparator}billx_database.sqlite',
      );
      final legacyWal = File(
        '${docsDir.path}${Platform.pathSeparator}billx_database.sqlite-wal',
      );
      final legacyShm = File(
        '${docsDir.path}${Platform.pathSeparator}billx_database.sqlite-shm',
      );

      await legacyMain.writeAsBytes(const [1, 2, 3, 4, 5]);
      await legacyWal.writeAsBytes(const [9, 8]);
      await legacyShm.writeAsBytes(const [7]);

      await DatabaseStorageMigrator.prepareDatabaseDirectory(
        supportDirProvider: () async => supportDir,
        documentsDirProvider: () async => docsDir,
      );

      final movedMain = File(
        '${supportDir.path}${Platform.pathSeparator}billx_database.sqlite',
      );
      final movedWal = File(
        '${supportDir.path}${Platform.pathSeparator}billx_database.sqlite-wal',
      );
      final movedShm = File(
        '${supportDir.path}${Platform.pathSeparator}billx_database.sqlite-shm',
      );

      expect(await movedMain.exists(), isTrue);
      expect(await movedMain.readAsBytes(), const [1, 2, 3, 4, 5]);
      expect(await movedWal.exists(), isTrue);
      expect(await movedWal.readAsBytes(), const [9, 8]);
      expect(await movedShm.exists(), isTrue);
      expect(await movedShm.readAsBytes(), const [7]);

      // Legacy copies removed cleanly after move
      expect(await legacyMain.exists(), isFalse);
      expect(await legacyWal.exists(), isFalse);
      expect(await legacyShm.exists(), isFalse);
    });

    test('does not overwrite an existing DB in Application Support', () async {
      await supportDir.create(recursive: true);
      final supportMain = File(
        '${supportDir.path}${Platform.pathSeparator}billx_database.sqlite',
      );
      final docsMain = File(
        '${docsDir.path}${Platform.pathSeparator}billx_database.sqlite',
      );
      await supportMain.writeAsBytes(const [10, 20, 30]);
      await docsMain.writeAsBytes(const [99, 98, 97]);

      final moved = await DatabaseStorageMigrator.migrateDatabaseFilesIfNeeded(
        fromDir: docsDir,
        toDir: supportDir,
      );

      expect(moved, isFalse);
      expect(await supportMain.readAsBytes(), const [10, 20, 30]);
      expect(await docsMain.readAsBytes(), const [99, 98, 97]);
    });
  });
}
