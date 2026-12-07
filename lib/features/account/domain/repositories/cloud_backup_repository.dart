import 'dart:typed_data';

import 'package:flutter/foundation.dart' show VoidCallback;

/// Outcome statuses returned by [CloudBackupRepository.upload].
enum CloudBackupUploadStatus {
  success,
  offline,
  unauthorized,
  notPro,
  tooLarge,
  serverError,
}

/// Metadata attached alongside `.xlsx` bytes in cloud backup uploads.
class CloudBackupMeta {
  final String fileName;
  final String sha256;
  final String appVersion;
  final int schemaVersion;
  final DateTime exportedAt;
  final int sizeBytes;

  const CloudBackupMeta({
    required this.fileName,
    required this.sha256,
    required this.appVersion,
    required this.schemaVersion,
    required this.exportedAt,
    required this.sizeBytes,
  });

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'fileName': fileName,
      'sha256': sha256,
      'appVersion': appVersion,
      'schemaVersion': schemaVersion,
      'exportedAt': exportedAt.toUtc().toIso8601String(),
      'sizeBytes': sizeBytes,
    };
  }
}

/// Typed upload outcome returned by [CloudBackupRepository.upload].
class CloudBackupUploadResult {
  final CloudBackupUploadStatus status;
  final String? backupId;
  final String? message;

  const CloudBackupUploadResult({
    required this.status,
    this.backupId,
    this.message,
  });

  bool get isSuccess => status == CloudBackupUploadStatus.success;
}

/// Thrown internally by repositories or coordinators when an upload is
/// cancelled via [CloudBackupCancellationToken].
class CloudBackupCancelledException implements Exception {
  const CloudBackupCancelledException();

  @override
  String toString() => 'Cloud upload cancelled';
}

/// Cancellable handle passed across export + cloud upload stages.
class CloudBackupCancellationToken {
  bool _isCancelled = false;
  final List<VoidCallback> _listeners = <VoidCallback>[];

  bool get isCancelled => _isCancelled;

  void addListener(VoidCallback listener) {
    if (_isCancelled) {
      listener();
      return;
    }
    _listeners.add(listener);
  }

  void removeListener(VoidCallback listener) {
    _listeners.remove(listener);
  }

  void cancel() {
    if (_isCancelled) return;
    _isCancelled = true;
    for (final listener in List<VoidCallback>.of(_listeners)) {
      listener();
    }
    _listeners.clear();
  }
}

/// Progress callback reporting normalized `[0.0, 1.0]` progress and a concise
/// human-readable status message.
typedef CloudUploadProgressCallback = void Function(
  double progress,
  String message,
);

/// Domain repository contract for uploading `.xlsx` snapshot backups to the
/// BillX backend cloud storage service.
abstract class CloudBackupRepository {
  static const int defaultMaxUploadBytes = 25 * 1024 * 1024; // 25 MB

  Future<CloudBackupUploadResult> upload(
    Uint8List bytes,
    CloudBackupMeta meta, {
    CloudUploadProgressCallback? onProgress,
    CloudBackupCancellationToken? cancelToken,
  });
}
