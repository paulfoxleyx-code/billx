import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

import 'excel_backup_importer.dart';

/// Picked `.xlsx` backup file name and in-memory bytes.
class PickedBackupFile {
  final String fileName;
  final Uint8List bytes;
  final String? path;

  const PickedBackupFile({
    required this.fileName,
    required this.bytes,
    this.path,
  });
}

/// User-facing exception thrown when a picked file is not a valid `.xlsx`
/// backup (wrong extension, unreadable bytes, or missing ZIP `"PK"` header).
class BackupFilePickerException implements Exception {
  final String message;

  const BackupFilePickerException(this.message);

  @override
  String toString() => message;
}

/// Low-level abstraction around `file_picker` for unit & widget testing.
abstract class RawFilePickerAdapter {
  Future<PickedBackupFile?> pick({
    required FileType type,
    List<String>? allowedExtensions,
    required String dialogTitle,
  });
}

class PlatformRawFilePickerAdapter implements RawFilePickerAdapter {
  const PlatformRawFilePickerAdapter();

  @override
  Future<PickedBackupFile?> pick({
    required FileType type,
    List<String>? allowedExtensions,
    required String dialogTitle,
  }) async {
    final PlatformFile? file = await FilePicker.pickFile(
      dialogTitle: dialogTitle,
      type: type,
      allowedExtensions: allowedExtensions,
    );
    if (file == null) return null;

    Uint8List? bytes;
    try {
      bytes = await file.readAsBytes();
    } catch (_) {
      if (file.path != null && file.path!.isNotEmpty) {
        final ioFile = File(file.path!);
        if (await ioFile.exists()) {
          bytes = await ioFile.readAsBytes();
        }
      }
    }

    if (bytes == null || bytes.isEmpty) {
      throw BackupFilePickerException(
        'Could not read "${file.name}". Please ensure the file is available offline on your device.',
      );
    }

    return PickedBackupFile(
      fileName: file.name,
      bytes: bytes,
      path: file.path,
    );
  }
}

/// System-picker `.xlsx` selector requiring zero storage permissions.
///
/// Picks using `FileType.custom` (`allowedExtensions: ['xlsx']`) by default. If
/// the platform picker rejects custom extension filtering or the caller falls
/// back via [forceAnyFileType] (when a device picker greys out `.xlsx`), uses
/// `FileType.any` and strictly checks both the `.xlsx` extension and `"PK"` ZIP
/// header after picking.
class BackupFilePickerService {
  final RawFilePickerAdapter adapter;

  const BackupFilePickerService({
    this.adapter = const PlatformRawFilePickerAdapter(),
  });

  /// Picks an `.xlsx` backup file via the system document picker.
  ///
  /// Returns `null` when the user cancels selection.
  /// Throws [BackupFilePickerException] if the chosen file is not `.xlsx` or
  /// lacks a `"PK"` ZIP signature.
  Future<PickedBackupFile?> pickExcelBackup({
    bool forceAnyFileType = false,
  }) async {
    PickedBackupFile? picked;
    if (forceAnyFileType) {
      picked = await adapter.pick(
        type: FileType.any,
        dialogTitle: 'Select BillX backup (.xlsx)',
      );
    } else {
      try {
        picked = await adapter.pick(
          type: FileType.custom,
          allowedExtensions: const ['xlsx'],
          dialogTitle: 'Select BillX backup (.xlsx)',
        );
      } on PlatformException {
        picked = await adapter.pick(
          type: FileType.any,
          dialogTitle: 'Select BillX backup (.xlsx)',
        );
      } on UnsupportedError {
        picked = await adapter.pick(
          type: FileType.any,
          dialogTitle: 'Select BillX backup (.xlsx)',
        );
      }
    }

    if (picked == null) return null;

    if (!isSupportedXlsxFileName(picked.fileName)) {
      throw BackupFilePickerException(
        'Unsupported file "${picked.fileName}". Please choose a .xlsx BillX backup file.',
      );
    }

    if (!ExcelBackupImporter.hasZipMagicHeader(picked.bytes)) {
      throw BackupFilePickerException(
        '"${picked.fileName}" does not appear to be a valid .xlsx Excel file (missing PK header).',
      );
    }

    return picked;
  }

  static bool isSupportedXlsxFileName(String fileName) {
    return fileName.trim().toLowerCase().endsWith('.xlsx');
  }
}
