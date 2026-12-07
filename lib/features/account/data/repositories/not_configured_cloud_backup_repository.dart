import 'dart:typed_data';

import '../../domain/repositories/cloud_backup_repository.dart';

/// Safe default [CloudBackupRepository] used on this branch while backend
/// cloud backup endpoints are not yet deployed.
class NotConfiguredCloudBackupRepository implements CloudBackupRepository {
  const NotConfiguredCloudBackupRepository();

  @override
  Future<CloudBackupUploadResult> upload(
    Uint8List bytes,
    CloudBackupMeta meta, {
    CloudUploadProgressCallback? onProgress,
    CloudBackupCancellationToken? cancelToken,
  }) async {
    if (cancelToken?.isCancelled ?? false) {
      throw const CloudBackupCancelledException();
    }
    return const CloudBackupUploadResult(
      status: CloudBackupUploadStatus.serverError,
      message: 'Cloud backup server is not configured yet.',
    );
  }
}
