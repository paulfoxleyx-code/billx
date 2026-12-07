import '../../../../core/backup/excel/backup_file_picker.dart';
import '../../../../core/backup/excel/excel_backup_importer.dart';

/// Holds a validated, inspected `.xlsx` backup selection prior to destructive
/// confirmation.
class ExcelRestoreSelection {
  final PickedBackupFile file;
  final ExcelBackupInspectResult inspected;
  final bool requiresDestructiveConfirmation;

  const ExcelRestoreSelection({
    required this.file,
    required this.inspected,
    required this.requiresDestructiveConfirmation,
  });
}

/// Application use case orchestrating `.xlsx` picking, isolate validation,
/// destructive-overwrite detection, and atomic replace-mode restore.
class RestoreExcelBackupUseCase {
  final BackupFilePickerService filePicker;
  final ExcelBackupImporter importer;

  const RestoreExcelBackupUseCase({
    required this.filePicker,
    required this.importer,
  });

  /// Prompts the user to select a `.xlsx` backup via the system document picker
  /// and validates it in an isolate. Returns `null` if the user cancels.
  Future<ExcelRestoreSelection?> pickAndInspect({
    bool forceAnyFileType = false,
  }) async {
    final picked = await filePicker.pickExcelBackup(
      forceAnyFileType: forceAnyFileType,
    );
    if (picked == null) return null;

    final inspected = await importer.inspectBytes(picked.bytes);
    final hasLocalData = await importer.hasExistingLocalData();

    return ExcelRestoreSelection(
      file: picked,
      inspected: inspected,
      requiresDestructiveConfirmation: hasLocalData,
    );
  }

  /// Atomically restores [selection] in Replace mode (creating a pre-restore
  /// snapshot first when existing local data is present).
  Future<ExcelBackupRestoreResult> restore(ExcelRestoreSelection selection) {
    return importer.restorePrepared(
      selection.inspected,
      savePreRestoreSnapshotIfNeeded: selection.requiresDestructiveConfirmation,
    );
  }
}
