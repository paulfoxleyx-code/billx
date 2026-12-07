import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:billx/core/backup/excel/backup_mutex.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/config/feature_flags.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/repositories/fake_cloud_backup_repository.dart';
import 'package:billx/features/account/domain/entities/account_plan.dart';
import 'package:billx/features/account/domain/repositories/cloud_backup_repository.dart';
import 'package:billx/features/account/domain/usecases/upload_backup_to_cloud_usecase.dart';
import 'package:billx/features/account/presentation/pages/backup_and_export_page.dart';
import 'package:billx/features/account/presentation/widgets/backup_actions.dart';
import 'package:billx/features/dashboard/presentation/pages/sync_page.dart';
import 'package:billx/features/dashboard/presentation/widgets/sync_status_card.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CancellableSlowCloudRepo implements CloudBackupRepository {
  final Completer<void> gate = Completer<void>();
  bool uploadStarted = false;

  @override
  Future<CloudBackupUploadResult> upload(
    Uint8List bytes,
    CloudBackupMeta meta, {
    CloudUploadProgressCallback? onProgress,
    CloudBackupCancellationToken? cancelToken,
  }) async {
    uploadStarted = true;
    onProgress?.call(0.5, 'Uploading...');
    await gate.future;
    if (cancelToken?.isCancelled ?? false) {
      throw const CloudBackupCancelledException();
    }
    return const CloudBackupUploadResult(status: CloudBackupUploadStatus.success);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    FeatureFlags.resetTestOverrides();
    AccountPlanProvider.resetDebugOverride();
    InjectionContainer.setExcelBackupOverrides();
    await InjectionContainer.closeDatabase();
  });

  group('Phase 6 Cloud upload button gating (enableCloudUpload + AccountPlan)', () {
    testWidgets(
        'hides Upload to cloud unless enableCloudUpload is true AND AccountPlan is pro across all surfaces',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      InjectionContainer.init(isAuthenticated: true);

      // 1. Default (OFF + Free) -> hidden
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(body: SyncStatusCard()),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Upload to cloud'), findsNothing);

      // 2. Flag ON + Free -> still hidden ("hidden for Free users")
      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableCloudUpload: true,
      );
      AccountPlanProvider.setDebugOverride(AccountPlan.free);
      await tester.pumpWidget(
        const MaterialApp(
          key: ValueKey('flag_on_free'),
          home: SyncPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Upload to cloud'), findsNothing);

      // 3. Flag OFF + Pro -> still hidden
      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableCloudUpload: false,
      );
      AccountPlanProvider.setDebugOverride(AccountPlan.pro);
      await tester.pumpWidget(
        const MaterialApp(
          key: ValueKey('flag_off_pro'),
          home: BackupAndExportPage(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();
      expect(find.byTooltip('Upload to cloud'), findsNothing);

      // 4. Flag ON + Pro (non-release) -> visible everywhere!
      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableCloudUpload: true,
      );
      AccountPlanProvider.setDebugOverride(AccountPlan.pro);
      await tester.pumpWidget(
        const MaterialApp(
          key: ValueKey('flag_on_pro'),
          home: SyncPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Upload to cloud'), findsOneWidget);
      expect(find.bySemanticsLabel('Upload to cloud'), findsOneWidget);

      // 5. Release build lock forces hidden even with overrides enabled
      FeatureFlags.setTestOverrides(
        isReleaseOverride: true,
        enableCloudUpload: true,
      );
      await tester.pumpWidget(
        const MaterialApp(
          key: ValueKey('release_locked'),
          home: SyncPage(),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byTooltip('Upload to cloud'), findsNothing);
    });

    testWidgets(
        'tapping Upload to cloud shows progress, writes via FakeCloudBackupRepository, and supports Cancel',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableCloudUpload: true,
      );
      AccountPlanProvider.setDebugOverride(AccountPlan.pro);

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final tempDir =
          Directory.systemTemp.createTempSync('billx_cloud_ui_test_');
      addTearDown(() {
        if (tempDir.existsSync()) {
          tempDir.deleteSync(recursive: true);
        }
      });

      final fakeRepo = FakeCloudBackupRepository(
        targetDirectory: tempDir,
        stepDelay: Duration.zero,
      );
      final successUseCase = UploadBackupToCloudUseCase(
        exporter: ExcelBackupExporter(
          getDatabase: () async => db,
          clock: () => DateTime(2026, 12, 7, 17, 0),
          useIsolate: false,
        ),
        repository: fakeRepo,
        mutex: BackupExecutionMutex.inMemory(),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BackupActions(
              layout: BackupActionsLayout.full,
              cloudUploadUseCase: successUseCase,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Upload to cloud'));
      await tester.pump();
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 25));
        if (find.text('Backup uploaded to cloud').evaluate().isNotEmpty) {
          break;
        }
      }
      await tester.pumpAndSettle();

      expect(find.text('Backup uploaded to cloud'), findsOneWidget);
      expect(
        tempDir.listSync().whereType<File>().any((f) => f.path.endsWith('.xlsx')),
        isTrue,
      );

      // Cancel mid-upload flow
      final slowRepo = _CancellableSlowCloudRepo();
      final slowUseCase = UploadBackupToCloudUseCase(
        exporter: ExcelBackupExporter(
          getDatabase: () async => db,
          clock: () => DateTime(2026, 12, 7, 17, 0),
          useIsolate: false,
        ),
        repository: slowRepo,
        mutex: BackupExecutionMutex.inMemory(),
      );

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('cancel_flow'),
          home: Scaffold(
            body: BackupActions(
              layout: BackupActionsLayout.full,
              cloudUploadUseCase: slowUseCase,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Upload to cloud'));
      await tester.pump();
      for (var i = 0; i < 30; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 25));
        if (slowRepo.uploadStarted) {
          break;
        }
      }

      expect(slowRepo.uploadStarted, isTrue);
      expect(
        find.byKey(const ValueKey('cloud_upload_progress_dialog')),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('cloud_upload_cancel_button')));
      slowRepo.gate.complete();
      await tester.pumpAndSettle();

      expect(find.text('Cloud upload cancelled'), findsOneWidget);

      // Failure outcome (offline / notPro / notConfigured) surfaces clear SnackBar
      final offlineUseCase = UploadBackupToCloudUseCase(
        exporter: ExcelBackupExporter(
          getDatabase: () async => db,
          clock: () => DateTime(2026, 12, 7, 17, 0),
          useIsolate: false,
        ),
        repository: FakeCloudBackupRepository(
          simulatedStatus: CloudBackupUploadStatus.offline,
          stepDelay: Duration.zero,
        ),
        mutex: BackupExecutionMutex.inMemory(),
      );

      await tester.pumpWidget(
        MaterialApp(
          key: const ValueKey('offline_flow'),
          home: Scaffold(
            body: BackupActions(
              layout: BackupActionsLayout.full,
              cloudUploadUseCase: offlineUseCase,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Upload to cloud'));
      await tester.pump();
      for (var i = 0; i < 20; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 25)),
        );
        await tester.pump(const Duration(milliseconds: 25));
        if (find.textContaining('No internet connection').evaluate().isNotEmpty) {
          break;
        }
      }
      await tester.pumpAndSettle();
      expect(
        find.text('No internet connection. Try again when online.'),
        findsOneWidget,
      );
    });
  });
}
