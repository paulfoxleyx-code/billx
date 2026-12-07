import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:billx/core/config/feature_flags.dart';
import 'package:billx/features/account/data/repositories/fake_cloud_backup_repository.dart';
import 'package:billx/features/account/data/repositories/not_configured_cloud_backup_repository.dart';
import 'package:billx/features/account/domain/entities/account_plan.dart';
import 'package:billx/features/account/domain/repositories/cloud_backup_repository.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    FeatureFlags.resetTestOverrides();
    AccountPlanProvider.resetDebugOverride();
  });

  group('FeatureFlags.enableCloudUpload & AccountPlanProvider', () {
    test('default to OFF and Free; cloud button visible only when flag ON and Pro in debug',
        () {
      expect(FeatureFlags.enableCloudUpload, isFalse);
      expect(AccountPlanProvider.current, AccountPlan.free);
      expect(AccountPlanProvider.isCloudUploadVisible, isFalse);

      // Flag ON + Free -> hidden
      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableCloudUpload: true,
      );
      expect(AccountPlanProvider.isCloudUploadVisible, isFalse);

      // Flag OFF + Pro -> hidden
      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableCloudUpload: false,
      );
      AccountPlanProvider.setDebugOverride(AccountPlan.pro);
      expect(AccountPlanProvider.isCloudUploadVisible, isFalse);

      // Flag ON + Pro (debug/non-release) -> visible
      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableCloudUpload: true,
      );
      expect(AccountPlanProvider.isCloudUploadVisible, isTrue);

      // Release mode forces both OFF and Free
      FeatureFlags.setTestOverrides(
        isReleaseOverride: true,
        enableCloudUpload: true,
      );
      expect(FeatureFlags.enableCloudUpload, isFalse);
      expect(AccountPlanProvider.current, AccountPlan.free);
      expect(AccountPlanProvider.isCloudUploadVisible, isFalse);
    });
  });

  group('CloudBackupRepository implementations', () {
    final sampleMeta = CloudBackupMeta(
      fileName: 'BillX_Backup_Store_2026-12-07.xlsx',
      sha256: '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
      appVersion: '1.0.0+4',
      schemaVersion: 2,
      exportedAt: DateTime.utc(2026, 12, 7, 17, 0),
      sizeBytes: 4,
    );

    test('NotConfiguredCloudBackupRepository returns serverError by default', () async {
      const repo = NotConfiguredCloudBackupRepository();
      final result = await repo.upload(
        Uint8List.fromList([80, 75, 3, 4]),
        sampleMeta,
      );
      expect(result.status, CloudBackupUploadStatus.serverError);
      expect(result.isSuccess, isFalse);
    });

    test('FakeCloudBackupRepository writes xlsx & meta to temp folder, reports progress, and supports cancel & limits',
        () async {
      final tempDir =
          await Directory.systemTemp.createTemp('billx_cloud_repo_test_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final repo = FakeCloudBackupRepository(
        targetDirectory: tempDir,
        stepDelay: Duration.zero,
      );
      final progressValues = <double>[];
      final bytes = Uint8List.fromList([80, 75, 3, 4]);

      final result = await repo.upload(
        bytes,
        sampleMeta,
        onProgress: (p, _) => progressValues.add(p),
      );
      expect(result.status, CloudBackupUploadStatus.success);
      expect(result.backupId, 'fake_0123456789ab');
      expect(progressValues, <double>[0.25, 0.75, 1.0]);

      final savedXlsx = File(
        '${tempDir.path}${Platform.pathSeparator}BillX_Backup_Store_2026-12-07.xlsx',
      );
      final savedMeta = File('${savedXlsx.path}.meta.json');
      expect(savedXlsx.readAsBytesSync(), bytes);
      final decodedMeta =
          jsonDecode(savedMeta.readAsStringSync()) as Map<String, dynamic>;
      expect(decodedMeta['sha256'], sampleMeta.sha256);
      expect(decodedMeta['schemaVersion'], 2);

      // Too large check
      final smallLimitRepo = FakeCloudBackupRepository(
        targetDirectory: tempDir,
        maxUploadBytes: 2,
        stepDelay: Duration.zero,
      );
      final tooLargeResult = await smallLimitRepo.upload(bytes, sampleMeta);
      expect(tooLargeResult.status, CloudBackupUploadStatus.tooLarge);

      // Cancellation check
      final token = CloudBackupCancellationToken()..cancel();
      await expectLater(
        () => repo.upload(bytes, sampleMeta, cancelToken: token),
        throwsA(isA<CloudBackupCancelledException>()),
      );

      // Release build lock
      FeatureFlags.setTestOverrides(isReleaseOverride: true);
      final releaseResult = await repo.upload(bytes, sampleMeta);
      expect(releaseResult.status, CloudBackupUploadStatus.serverError);
    });
  });
}
