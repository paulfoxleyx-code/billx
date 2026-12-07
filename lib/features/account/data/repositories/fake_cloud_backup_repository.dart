import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kDebugMode;

import '../../../../core/config/feature_flags.dart';
import '../../domain/repositories/cloud_backup_repository.dart';

/// Debug-only [CloudBackupRepository] copying uploaded `.xlsx` backups and
/// JSON metadata into a local temp directory to exercise upload UX offline.
class FakeCloudBackupRepository implements CloudBackupRepository {
  final Directory? targetDirectory;
  final CloudBackupUploadStatus simulatedStatus;
  final Duration stepDelay;
  final int maxUploadBytes;
  Directory? _ownedTempDirectory;

  FakeCloudBackupRepository({
    this.targetDirectory,
    this.simulatedStatus = CloudBackupUploadStatus.success,
    this.stepDelay = const Duration(milliseconds: 10),
    this.maxUploadBytes = CloudBackupRepository.defaultMaxUploadBytes,
  });

  Future<Directory> _resolveDir() async {
    if (targetDirectory != null) {
      if (!await targetDirectory!.exists()) {
        await targetDirectory!.create(recursive: true);
      }
      return targetDirectory!;
    }
    _ownedTempDirectory ??=
        await Directory.systemTemp.createTemp('billx_fake_cloud_backups_');
    return _ownedTempDirectory!;
  }

  @override
  Future<CloudBackupUploadResult> upload(
    Uint8List bytes,
    CloudBackupMeta meta, {
    CloudUploadProgressCallback? onProgress,
    CloudBackupCancellationToken? cancelToken,
  }) async {
    if (!kDebugMode || FeatureFlags.isReleaseBuild) {
      return const CloudBackupUploadResult(
        status: CloudBackupUploadStatus.serverError,
        message: 'Debug cloud repository is disabled in release builds.',
      );
    }

    if (cancelToken?.isCancelled ?? false) {
      throw const CloudBackupCancelledException();
    }

    if (bytes.length > maxUploadBytes) {
      return const CloudBackupUploadResult(
        status: CloudBackupUploadStatus.tooLarge,
        message: 'Backup file exceeds maximum upload size.',
      );
    }

    onProgress?.call(0.25, 'Connecting to backup storage...');
    if (stepDelay > Duration.zero) {
      await Future<void>.delayed(stepDelay);
    }
    if (cancelToken?.isCancelled ?? false) {
      throw const CloudBackupCancelledException();
    }

    if (simulatedStatus != CloudBackupUploadStatus.success) {
      return CloudBackupUploadResult(
        status: simulatedStatus,
        message: _defaultMessageForStatus(simulatedStatus),
      );
    }

    onProgress?.call(0.75, 'Uploading encrypted snapshot...');
    if (stepDelay > Duration.zero) {
      await Future<void>.delayed(stepDelay);
    }
    if (cancelToken?.isCancelled ?? false) {
      throw const CloudBackupCancelledException();
    }

    final dir = await _resolveDir();
    final safeName = meta.fileName.replaceAll(RegExp(r'[^A-Za-z0-9._-]'), '_');
    final sep = Platform.pathSeparator;
    final xlsxPath = dir.path.endsWith(sep) ? '${dir.path}$safeName' : '${dir.path}$sep$safeName';
    final metaPath = '$xlsxPath.meta.json';

    await File(xlsxPath).writeAsBytes(bytes, flush: true);
    await File(metaPath).writeAsString(jsonEncode(meta.toJson()), flush: true);

    onProgress?.call(1.0, 'Uploaded');
    final prefixLen = meta.sha256.length >= 12 ? 12 : meta.sha256.length;
    return CloudBackupUploadResult(
      status: CloudBackupUploadStatus.success,
      backupId: 'fake_${meta.sha256.substring(0, prefixLen)}',
      message: 'Copied backup to temp folder.',
    );
  }

  static String _defaultMessageForStatus(CloudBackupUploadStatus status) {
    switch (status) {
      case CloudBackupUploadStatus.success:
        return 'Uploaded.';
      case CloudBackupUploadStatus.offline:
        return 'No internet connection.';
      case CloudBackupUploadStatus.unauthorized:
        return 'Please sign in again before uploading.';
      case CloudBackupUploadStatus.notPro:
        return 'Cloud backup requires an active Pro plan.';
      case CloudBackupUploadStatus.tooLarge:
        return 'Backup file is too large to upload.';
      case CloudBackupUploadStatus.serverError:
        return 'Cloud backup server error.';
    }
  }
}
