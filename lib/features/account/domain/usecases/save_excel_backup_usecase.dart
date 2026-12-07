import '../../../../core/backup/excel/backup_manual_saver.dart';
import '../../../../core/backup/excel/backup_mutex.dart';
import '../../../../core/backup/excel/backup_retention.dart';
import '../../../../core/backup/excel/backup_status.dart';
import '../../../../core/backup/excel/backup_storage.dart';
import '../../../../core/backup/excel/excel_backup_exporter.dart';

/// Outcome returned by [SaveExcelBackupUseCase.saveManual].
class ExcelManualSaveOutcome {
  final bool cancelled;
  final ExcelBackupExportResult exported;
  final ManualBackupSaveResult saveResult;
  final BackupStatus status;

  const ExcelManualSaveOutcome({
    required this.cancelled,
    required this.exported,
    required this.saveResult,
    required this.status,
  });

  bool get saved => !cancelled && saveResult.saved;
}

/// Outcome returned by [SaveExcelBackupUseCase.runAutoBackup].
class ExcelAutoSaveOutcome {
  final ExcelBackupExportResult exported;
  final BackupRetentionResult retention;
  final BackupStatus status;

  const ExcelAutoSaveOutcome({
    required this.exported,
    required this.retention,
    required this.status,
  });
}

/// Application use case coordinating `.xlsx` snapshot export, storage
/// persistence (manual dialog vs platform auto-backup storage), 14-day +
/// same-day retention, and [BackupStatus] persistence.
class SaveExcelBackupUseCase {
  final ExcelBackupExporter exporter;
  final BackupManualSaver manualSaver;
  final BackupStorage Function({bool allowInteractivePermissionPrompt})
      autoStorageFactory;
  final BackupRetentionManager retentionManager;
  final BackupStatusStore statusStore;
  final BackupExecutionMutex? mutex;

  const SaveExcelBackupUseCase({
    required this.exporter,
    required this.manualSaver,
    this.autoStorageFactory = PlatformAutoBackupStorage.resolve,
    this.retentionManager = const BackupRetentionManager(),
    required this.statusStore,
    this.mutex,
  });

  /// Generates a fresh `.xlsx` snapshot and prompts the user via the OS file
  /// save dialog (`"Save to..."`).
  ///
  /// User cancellation returns [ExcelManualSaveOutcome.cancelled == true]
  /// without marking [BackupStatus.lastError]. Real failures record a failure
  /// status and rethrow.
  Future<ExcelManualSaveOutcome> saveManual({
    void Function()? onBeforePrompt,
  }) async {
    Future<ExcelManualSaveOutcome> execute() async {
      try {
        final exported = await exporter.exportBytes();
        onBeforePrompt?.call();
        final saveResult = await manualSaver.saveToUserPickedLocation(
          fileName: exported.fileName,
          bytes: exported.bytes,
        );
        if (!saveResult.saved) {
          final current = await statusStore.load();
          return ExcelManualSaveOutcome(
            cancelled: true,
            exported: exported,
            saveResult: saveResult,
            status: current,
          );
        }

        final updatedStatus = await statusStore.recordSuccess(
          trigger: BackupTrigger.manual,
          locationLabel: saveResult.locationLabel ?? exported.fileName,
          timestamp: exported.exportedAtUtc,
        );
        return ExcelManualSaveOutcome(
          cancelled: false,
          exported: exported,
          saveResult: saveResult,
          status: updatedStatus,
        );
      } catch (e) {
        await statusStore.recordFailure(
          trigger: BackupTrigger.manual,
          error: e.toString(),
        );
        rethrow;
      }
    }

    final guard = mutex;
    if (guard != null) {
      return guard.runExclusive(execute);
    }
    return execute();
  }

  /// Generates a fresh `.xlsx` snapshot, writes it to the platform auto-backup
  /// storage (`Documents/BillX` on Android, `Documents/BillX Backups` on iOS),
  /// replaces any prior same-day file owned by this app, enforces 14-file
  /// retention, and records [BackupStatus].
  Future<ExcelAutoSaveOutcome> runAutoBackup({
    required BackupTrigger trigger,
    bool allowInteractivePermissionPrompt = false,
    bool skipMutex = false,
  }) async {
    Future<ExcelAutoSaveOutcome> execute() async {
      final storage = autoStorageFactory(
        allowInteractivePermissionPrompt: allowInteractivePermissionPrompt,
      );
      try {
        final exported = await exporter.exportBytes();
        final retention = await retentionManager.saveAutoBackupWithRetention(
          storage: storage,
          fileName: exported.fileName,
          bytes: exported.bytes,
          localDate: exported.exportedAtUtc.toLocal(),
        );
        final updatedStatus = await statusStore.recordSuccess(
          trigger: trigger,
          locationLabel: retention.saved.locationLabel,
          timestamp: exported.exportedAtUtc,
        );
        return ExcelAutoSaveOutcome(
          exported: exported,
          retention: retention,
          status: updatedStatus,
        );
      } catch (e) {
        await statusStore.recordFailure(
          trigger: trigger,
          error: e.toString(),
          locationLabel: storage.locationLabel,
        );
        rethrow;
      }
    }

    final guard = skipMutex ? null : mutex;
    if (guard != null) {
      return guard.runExclusive(execute);
    }
    return execute();
  }

  Future<BackupStatus> loadStatus() => statusStore.load();
}
