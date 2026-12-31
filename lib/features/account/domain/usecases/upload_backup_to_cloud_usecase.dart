import '../../../../core/backup/excel/backup_mutex.dart';
import '../../../../core/backup/excel/excel_backup_exporter.dart';
import '../repositories/cloud_backup_repository.dart';

/// Outcome returned by [UploadBackupToCloudUseCase].
class UploadBackupToCloudOutcome {
  final bool cancelled;
  final CloudBackupUploadResult? uploadResult;
  final ExcelBackupExportResult? exported;

  const UploadBackupToCloudOutcome({
    required this.cancelled,
    this.uploadResult,
    this.exported,
  });

  const UploadBackupToCloudOutcome.cancelled({this.exported})
      : cancelled = true,
        uploadResult = null;

  bool get isSuccess => !cancelled && (uploadResult?.isSuccess ?? false);

  String userMessage() {
    if (cancelled) {
      return 'Cloud upload cancelled';
    }
    final res = uploadResult;
    if (res == null) {
      return 'Cloud upload did not complete.';
    }
    switch (res.status) {
      case CloudBackupUploadStatus.success:
        return 'Backup uploaded to cloud';
      case CloudBackupUploadStatus.offline:
        return 'No internet connection. Try again when online.';
      case CloudBackupUploadStatus.unauthorized:
        return 'Session expired. Please sign in again to upload backups.';
      case CloudBackupUploadStatus.notPro:
        return 'Cloud backup requires an active Pro plan.';
      case CloudBackupUploadStatus.tooLarge:
        return 'Backup file exceeds maximum cloud upload size.';
      case CloudBackupUploadStatus.serverError:
        final detail = res.message?.trim() ?? '';
        return detail.isNotEmpty ? detail : 'Could not upload backup to cloud.';
    }
  }
}

/// Application use case that exports a consistent `.xlsx` snapshot via
/// [ExcelBackupExporter] and uploads it via [CloudBackupRepository] with
/// progress updates and cancellation support.
class UploadBackupToCloudUseCase {
  final ExcelBackupExporter exporter;
  final CloudBackupRepository repository;
  final BackupExecutionMutex? mutex;
  final int maxUploadBytes;
  final Future<bool> Function()? checkInternetConnection;

  const UploadBackupToCloudUseCase({
    required this.exporter,
    required this.repository,
    this.mutex,
    this.maxUploadBytes = CloudBackupRepository.defaultMaxUploadBytes,
    this.checkInternetConnection,
  });

  Future<UploadBackupToCloudOutcome> call({
    CloudUploadProgressCallback? onProgress,
    CloudBackupCancellationToken? cancelToken,
  }) {
    if (cancelToken?.isCancelled ?? false) {
      return Future<UploadBackupToCloudOutcome>.value(
        const UploadBackupToCloudOutcome.cancelled(),
      );
    }

    Future<UploadBackupToCloudOutcome> execute() async {
      ExcelBackupExportResult? exported;
      try {
        if (cancelToken?.isCancelled ?? false) {
          return const UploadBackupToCloudOutcome.cancelled();
        }

        onProgress?.call(0.1, 'Preparing Excel snapshot...');
        exported = await exporter.exportBytes();

        if (cancelToken?.isCancelled ?? false) {
          return UploadBackupToCloudOutcome.cancelled(exported: exported);
        }

        if (exported.bytes.length > maxUploadBytes) {
          return UploadBackupToCloudOutcome(
            cancelled: false,
            exported: exported,
            uploadResult: const CloudBackupUploadResult(
              status: CloudBackupUploadStatus.tooLarge,
              message: 'Backup file exceeds the 25 MB upload limit.',
            ),
          );
        }

        onProgress?.call(0.5, 'Uploading backup...');

        if (checkInternetConnection != null) {
          final isOnline = await checkInternetConnection!();
          if (!isOnline) {
            return UploadBackupToCloudOutcome(
              cancelled: false,
              exported: exported,
              uploadResult: const CloudBackupUploadResult(
                status: CloudBackupUploadStatus.offline,
              ),
            );
          }
        }

        final meta = CloudBackupMeta(
          fileName: exported.fileName,
          sha256: exported.sha256Hex,
          appVersion: exporter.getAppVersion(),
          schemaVersion: exported.schemaVersion,
          exportedAt: exported.exportedAtUtc,
          sizeBytes: exported.bytes.length,
        );

        final result = await repository.upload(
          exported.bytes,
          meta,
          cancelToken: cancelToken,
          onProgress: (uploadProgress, stage) {
            final total = 0.5 + (uploadProgress.clamp(0.0, 1.0) * 0.5);
            onProgress?.call(total, stage);
          },
        );
        return UploadBackupToCloudOutcome(
          cancelled: false,
          exported: exported,
          uploadResult: result,
        );
      } on CloudBackupCancelledException {
        return UploadBackupToCloudOutcome.cancelled(exported: exported);
      }
    }

    final guard = mutex;
    if (guard != null) {
      return guard.runExclusive(execute);
    }
    return execute();
  }
}
