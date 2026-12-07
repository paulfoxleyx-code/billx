import 'dart:async';
import 'dart:typed_data';

import 'package:billx/core/backup/excel/backup_manual_saver.dart';
import 'package:billx/core/backup/excel/backup_mutex.dart';
import 'package:billx/core/backup/excel/backup_status.dart';
import 'package:billx/core/backup/excel/backup_status_formatter.dart';
import 'package:billx/core/backup/excel/backup_storage.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/config/feature_flags.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/features/account/domain/entities/account_plan.dart';
import 'package:billx/features/account/domain/usecases/save_excel_backup_usecase.dart';
import 'package:billx/features/account/presentation/widgets/backup_actions.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubSaveAdapter implements RawSaveFileAdapter {
  Future<Uri?> Function(String fileName, Uint8List bytes) handler;

  _StubSaveAdapter(this.handler);

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required String dialogTitle,
  }) {
    return handler(fileName, bytes);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    FeatureFlags.resetTestOverrides();
    AccountPlanProvider.resetDebugOverride();
  });

  group('BackupActions widget', () {
    testWidgets(
        'renders red Not saved yet initially and updates to Last saved Today 5:00 PM',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final now = DateTime(2026, 12, 7, 17, 30);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BackupActions(
              layout: BackupActionsLayout.compact,
              initialStatus: BackupStatus.empty,
              clock: () => now,
            ),
          ),
        ),
      );

      final missingText = tester.widget<Text>(
        find.byKey(const ValueKey('backup_actions_last_saved_text')),
      );
      expect(missingText.data, 'Not saved yet');
      expect(missingText.style?.color, const Color(0xFFDC2626));
      expect(find.byTooltip('Save to...'), findsOneWidget);
      // Hidden by default when enableCloudUpload is false / Free plan
      expect(find.byTooltip('Upload to cloud'), findsNothing);

      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableCloudUpload: true,
      );
      AccountPlanProvider.setDebugOverride(AccountPlan.pro);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BackupActions(
              layout: BackupActionsLayout.compact,
              initialStatus: BackupStatus(
                lastSuccessAt: DateTime(2026, 12, 7, 17, 0).toUtc(),
                lastAttemptAt: DateTime(2026, 12, 7, 17, 0).toUtc(),
                lastTrigger: BackupTrigger.daily,
              ),
              clock: () => now,
            ),
          ),
        ),
      );

      expect(find.text('Last saved: Today 5:00 PM'), findsOneWidget);
      expect(find.byTooltip('Upload to cloud'), findsOneWidget);
      expect(find.bySemanticsLabel('Upload to cloud'), findsOneWidget);
    });

    testWidgets(
        'disables buttons & shows spinner while exporting, shows one-time first-save notice and snackbars',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableCloudUpload: true,
      );
      AccountPlanProvider.setDebugOverride(AccountPlan.pro);
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final now = DateTime(2026, 12, 7, 17, 0);
      final statusStore = BackupStatusStore(clock: () => now);
      final noticeStore = FirstManualSaveNoticeStore();
      Completer<void>? exportGate;

      final saveAdapter = _StubSaveAdapter(
        (fileName, bytes) async =>
            Uri.parse('file:///storage/Documents/BillX/$fileName'),
      );

      final useCase = SaveExcelBackupUseCase(
        exporter: ExcelBackupExporter(
          getDatabase: () async {
            final gate = exportGate;
            if (gate != null) {
              await gate.future;
            }
            return db;
          },
          clock: () => now,
          useIsolate: false,
        ),
        manualSaver: BackupManualSaver(
          adapter: saveAdapter,
          writeDesktopFileIfPath: false,
        ),
        autoStorageFactory: ({allowInteractivePermissionPrompt = false}) =>
            FakeBackupStorage(),
        statusStore: statusStore,
        mutex: BackupExecutionMutex.inMemory(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BackupActions(
              layout: BackupActionsLayout.full,
              saveUseCase: useCase,
              noticeStore: noticeStore,
              clock: () => now,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. First manual save: pause mid-export to assert spinner & disabled controls
      exportGate = Completer<void>();
      await tester.tap(find.byKey(const ValueKey('backup_actions_save_button')));
      await tester.pump();

      expect(
        find.byKey(const ValueKey('backup_actions_export_spinner')),
        findsOneWidget,
      );
      final cloudIcon = tester.widget<IconButton>(
        find.byKey(const ValueKey('backup_actions_cloud_button')),
      );
      expect(cloudIcon.onPressed, isNull);

      exportGate.complete();
      exportGate = null;
      await tester.pumpAndSettle();

      expect(find.textContaining('Saved to '), findsOneWidget);
      expect(
        find.text(FirstManualSaveNoticeStore.noticeText),
        findsOneWidget,
      );
      expect(find.text('Last saved: Today 5:00 PM'), findsOneWidget);

      // 2. Second manual save: notice does NOT repeat
      await tester.tap(find.byKey(const ValueKey('backup_actions_save_button')));
      await tester.pumpAndSettle();
      expect(find.textContaining('Saved to '), findsOneWidget);
      expect(
        find.text(FirstManualSaveNoticeStore.noticeText),
        findsNothing,
      );

      // 3. Cancelled save: shows Backup cancelled snackbar
      saveAdapter.handler = (_, _) async => null;
      await tester.tap(find.byKey(const ValueKey('backup_actions_save_button')));
      await tester.pumpAndSettle();
      expect(find.text('Backup cancelled'), findsOneWidget);

      // 4. Storage full failure: shows concise failure snackbar
      saveAdapter.handler = (_, _) => throw StateError('disk full (ENOSPC)');
      await tester.tap(find.byKey(const ValueKey('backup_actions_save_button')));
      await tester.pumpAndSettle();
      expect(find.text('Save failed: storage full.'), findsOneWidget);
    });
  });
}
