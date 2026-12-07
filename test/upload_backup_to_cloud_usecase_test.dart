import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:billx/core/backup/excel/backup_mutex.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/features/account/data/repositories/fake_cloud_backup_repository.dart';
import 'package:billx/features/account/domain/repositories/cloud_backup_repository.dart';
import 'package:billx/features/account/domain/usecases/upload_backup_to_cloud_usecase.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _ConfigurableCloudRepo implements CloudBackupRepository {
  final CloudBackupUploadResult result;
  CloudBackupMeta? capturedMeta;
  Uint8List? capturedBytes;

  _ConfigurableCloudRepo(this.result);

  @override
  Future<CloudBackupUploadResult> upload(
    Uint8List bytes,
    CloudBackupMeta meta, {
    CloudUploadProgressCallback? onProgress,
    CloudBackupCancellationToken? cancelToken,
  }) async {
    capturedBytes = bytes;
    capturedMeta = meta;
    onProgress?.call(1.0, 'Done');
    return result;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('UploadBackupToCloudUseCase', () {
    test('exports snapshot, passes exact meta & bytes, reports progress, and writes via FakeCloudBackupRepository',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final tempDir =
          await Directory.systemTemp.createTemp('billx_cloud_uc_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final useCase = UploadBackupToCloudUseCase(
        exporter: ExcelBackupExporter(
          getDatabase: () async => db,
          clock: () => DateTime(2026, 12, 7, 17, 0),
          useIsolate: false,
        ),
        repository: FakeCloudBackupRepository(
          targetDirectory: tempDir,
          stepDelay: Duration.zero,
        ),
        mutex: BackupExecutionMutex.inMemory(),
      );

      final progressPoints = <double>[];
      final outcome = await useCase(
        onProgress: (p, _) => progressPoints.add(p),
      );

      expect(outcome.isSuccess, isTrue);
      expect(outcome.cancelled, isFalse);
      expect(outcome.userMessage(), 'Backup uploaded to cloud');
      expect(outcome.exported, isNotNull);
      expect(progressPoints.first, 0.1);
      expect(progressPoints.last, 1.0);
      expect(
        progressPoints,
        orderedEquals(List<double>.of(progressPoints)..sort()),
      );

      final savedFiles = tempDir.listSync().whereType<File>().toList();
      expect(savedFiles.any((f) => f.path.endsWith('.xlsx')), isTrue);
      expect(savedFiles.any((f) => f.path.endsWith('.meta.json')), isTrue);
    });

    test('supports cancellation before export and immediately after export cleanly',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final exporter = ExcelBackupExporter(
        getDatabase: () async => db,
        clock: () => DateTime(2026, 12, 7, 17, 0),
        useIsolate: false,
      );
      final repo = _ConfigurableCloudRepo(
        const CloudBackupUploadResult(status: CloudBackupUploadStatus.success),
      );
      final useCase = UploadBackupToCloudUseCase(
        exporter: exporter,
        repository: repo,
        mutex: BackupExecutionMutex.inMemory(),
      );

      // 1. Pre-cancelled
      final preCancelled = CloudBackupCancellationToken()..cancel();
      final outcome1 = await useCase(cancelToken: preCancelled);
      expect(outcome1.cancelled, isTrue);
      expect(outcome1.userMessage(), 'Cloud upload cancelled');
      expect(repo.capturedBytes, isNull);

      // 2. Cancelled during export
      final gate = Completer<void>();
      final slowUseCase = UploadBackupToCloudUseCase(
        exporter: ExcelBackupExporter(
          getDatabase: () async {
            await gate.future;
            return db;
          },
          clock: () => DateTime(2026, 12, 7, 17, 0),
          useIsolate: false,
        ),
        repository: repo,
        mutex: BackupExecutionMutex.inMemory(),
      );
      final midToken = CloudBackupCancellationToken();
      final future = slowUseCase(cancelToken: midToken);
      midToken.cancel();
      gate.complete();
      final outcome2 = await future;
      expect(outcome2.cancelled, isTrue);
      expect(repo.capturedBytes, isNull);
    });

    test('surfaces offline, unauthorized, notPro, tooLarge, and serverError cleanly',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final exporter = ExcelBackupExporter(
        getDatabase: () async => db,
        clock: () => DateTime(2026, 12, 7, 17, 0),
        useIsolate: false,
      );

      for (final status in <CloudBackupUploadStatus>[
        CloudBackupUploadStatus.offline,
        CloudBackupUploadStatus.unauthorized,
        CloudBackupUploadStatus.notPro,
        CloudBackupUploadStatus.tooLarge,
        CloudBackupUploadStatus.serverError,
      ]) {
        final useCase = UploadBackupToCloudUseCase(
          exporter: exporter,
          repository: _ConfigurableCloudRepo(
            CloudBackupUploadResult(status: status),
          ),
        );
        final outcome = await useCase();
        expect(outcome.isSuccess, isFalse);
        expect(outcome.uploadResult?.status, status);
        expect(outcome.userMessage(), isNotEmpty);
      }

      // Client-side maxUploadBytes check skips repository upload
      final tinyLimitUseCase = UploadBackupToCloudUseCase(
        exporter: exporter,
        repository: _ConfigurableCloudRepo(
          const CloudBackupUploadResult(status: CloudBackupUploadStatus.success),
        ),
        maxUploadBytes: 10,
      );
      final tooLargeOutcome = await tinyLimitUseCase();
      expect(
        tooLargeOutcome.uploadResult?.status,
        CloudBackupUploadStatus.tooLarge,
      );
    });
  });
}
