import 'dart:io';

import 'package:billx/core/backup/backup_service.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/pages/backup_and_export_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubBackupService extends BackupService {
  final List<File> localBackups;
  final BackupManifest Function(File file)? onValidate;
  final Directory backupsDir;

  int createCalls = 0;
  int restoreCalls = 0;

  _StubBackupService({
    required this.backupsDir,
    required this.localBackups,
    this.onValidate,
  }) : super(
          getDatabase: () async => AppDatabase(NativeDatabase.memory()),
          closeDatabase: () async {},
          getSharedPreferences: SharedPreferences.getInstance,
          getBackupsDirectory: () async => backupsDir,
        );

  @override
  Future<List<File>> listLocalBackups() async => List<File>.from(localBackups);

  @override
  Future<BackupCreationResult> createBackup({
    File? outputFile,
    bool isPreRestoreSnapshot = false,
  }) async {
    createCalls++;
    final file = outputFile ??
        File('${backupsDir.path}${Platform.pathSeparator}billx_backup_ui.zip');
    file.writeAsBytesSync(const [80, 75, 5, 6, 0, 0, 0, 0]);
    if (!localBackups.any((f) => f.path == file.path)) {
      localBackups.insert(0, file);
    }
    return BackupCreationResult(
      file: file,
      sizeBytes: 4096,
      includesLogo: true,
      manifest: BackupManifest(
        format: BackupManifest.currentFormat,
        createdAt: DateTime.utc(2026, 12, 3, 10, 0),
        appVersion: '1.0.0+4',
        schemaVersion: AppDatabase.currentSchemaVersion,
        entries: const {
          BackupService.databaseEntryPath: BackupEntryDigest(
            sha256Hex: '0123456789abcdef',
            size: 1024,
          ),
        },
        checksum: 'abcdef0123456789abcdef0123456789',
      ),
    );
  }

  @override
  Future<BackupManifest> validateBackupFile(File zipFile) async {
    if (onValidate != null) return onValidate!(zipFile);
    return BackupManifest(
      format: BackupManifest.currentFormat,
      createdAt: DateTime.utc(2026, 12, 3, 9, 0),
      appVersion: '0.9.5+2',
      schemaVersion: 1,
      entries: const {},
      checksum: 'fedcba9876543210',
    );
  }

  @override
  Future<BackupRestoreResult> restoreBackup(File zipFile) async {
    restoreCalls++;
    return BackupRestoreResult(
      manifest: await validateBackupFile(zipFile),
      preRestoreSnapshotFile: File(
        '${backupsDir.path}${Platform.pathSeparator}pre_restore.zip',
      ),
      migratedFromSchemaVersion: 1,
      currentSchemaVersion: AppDatabase.currentSchemaVersion,
      restoredLogo: true,
      restoredAt: DateTime.utc(2026, 12, 3, 10, 5),
    );
  }
}

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  group('BackupAndExportPage UI Backup & Restore', () {
    late Directory tempRoot;

    setUp(() async {
      tempRoot = Directory.systemTemp.createTempSync('billx_bkp_ui_test_');
      SharedPreferences.setMockInitialValues(<String, Object>{});
      InjectionContainer.init();
    });

    tearDown(() async {
      if (tempRoot.existsSync()) {
        tempRoot.deleteSync(recursive: true);
      }
    });

    testWidgets('creates zip backup, shares it, and confirms v1->v2 restore cleanly', (tester) async {
      final stub = _StubBackupService(
        backupsDir: tempRoot,
        localBackups: <File>[],
      );
      File? sharedFile;

      await tester.pumpWidget(
        MaterialApp(
          home: BackupAndExportPage(
            backupService: stub,
            shareBackupOverride: (file) async => sharedFile = file,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('create_backup_zip_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('create_backup_zip_button')));
      await tester.pumpAndSettle();

      expect(stub.createCalls, 1);
      expect(find.byKey(const ValueKey('backup_status_notice')), findsOneWidget);
      expect(
        find.textContaining('Schema v${AppDatabase.currentSchemaVersion}'),
        findsWidgets,
      );

      await tester.ensureVisible(
        find.byKey(const ValueKey('share_backup_zip_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('share_backup_zip_button')));
      await tester.pumpAndSettle();
      expect(sharedFile?.path, endsWith('billx_backup_ui.zip'));

      await tester.ensureVisible(
        find.byKey(const ValueKey('restore_backup_zip_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('restore_backup_zip_button')));
      await tester.pumpAndSettle();

      await tester.tap(find.byIcon(Icons.archive_outlined).first);
      await tester.pumpAndSettle();

      expect(find.text('Confirm restore'), findsOneWidget);
      expect(
        find.textContaining(
          'automatically upgraded to v${AppDatabase.currentSchemaVersion}',
        ),
        findsOneWidget,
      );
      expect(
        find.textContaining('safety snapshot of your current data'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('confirm_restore_button')));
      await tester.pumpAndSettle();

      expect(stub.restoreCalls, 1);
      expect(find.textContaining('Restored cleanly'), findsOneWidget);
      expect(
        find.textContaining(
          'migrated from v1 to v${AppDatabase.currentSchemaVersion}',
        ),
        findsOneWidget,
      );
    });

    testWidgets('shows validation error dialog when importing invalid zip path', (tester) async {
      final invalidZip =
          File('${tempRoot.path}${Platform.pathSeparator}not_a_zip.zip');
      invalidZip.writeAsStringSync('corrupt bytes');

      final stub = _StubBackupService(
        backupsDir: tempRoot,
        localBackups: <File>[],
        onValidate: (_) => throw const BackupValidationException(
          'Missing ZIP End of Central Directory record.',
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: BackupAndExportPage(backupService: stub),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const ValueKey('restore_backup_zip_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('restore_backup_zip_button')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('restore_custom_path_field')),
        invalidZip.path,
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('restore_use_custom_path_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Invalid backup file'), findsOneWidget);
      expect(
        find.text('Missing ZIP End of Central Directory record.'),
        findsOneWidget,
      );
      expect(stub.restoreCalls, 0);

      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
    });
  });
}
