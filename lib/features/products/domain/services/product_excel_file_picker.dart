import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

import '../../../../core/backup/excel/backup_file_picker.dart';
import '../../../../core/backup/excel/excel_backup_importer.dart';

/// System document picker for `.xlsx` and `.csv` product spreadsheets.
class ProductExcelFilePicker {
  final RawFilePickerAdapter adapter;

  const ProductExcelFilePicker({
    this.adapter = const PlatformRawFilePickerAdapter(),
  });

  /// Prompts the user to pick an `.xlsx` or `.csv` product list file.
  ///
  /// Returns `null` if cancelled; throws [BackupFilePickerException] for
  /// unsupported extensions (such as legacy `.xls`) or corrupt `.xlsx` files.
  Future<PickedBackupFile?> pickProductSpreadsheet({
    bool forceAnyFileType = false,
  }) async {
    PickedBackupFile? picked;
    const title = 'Select product Excel (.xlsx or .csv)';

    if (forceAnyFileType) {
      picked = await adapter.pick(
        type: FileType.any,
        dialogTitle: title,
      );
    } else {
      try {
        picked = await adapter.pick(
          type: FileType.custom,
          allowedExtensions: const ['xlsx', 'csv'],
          dialogTitle: title,
        );
      } on PlatformException {
        picked = await adapter.pick(type: FileType.any, dialogTitle: title);
      } on UnsupportedError {
        picked = await adapter.pick(type: FileType.any, dialogTitle: title);
      }
    }

    if (picked == null) return null;

    final lower = picked.fileName.trim().toLowerCase();
    if (lower.endsWith('.xls')) {
      throw BackupFilePickerException(
        'Legacy .xls format ("${picked.fileName}") is not supported. Please save it as .xlsx or .csv and upload again.',
      );
    }

    if (!isSupportedProductSpreadsheetName(picked.fileName)) {
      throw BackupFilePickerException(
        'Unsupported file "${picked.fileName}". Please choose an .xlsx or .csv file.',
      );
    }

    if (lower.endsWith('.xlsx') &&
        !ExcelBackupImporter.hasZipMagicHeader(picked.bytes)) {
      throw BackupFilePickerException(
        '"${picked.fileName}" does not appear to be a valid .xlsx Excel file.',
      );
    }

    return picked;
  }

  static bool isSupportedProductSpreadsheetName(String fileName) {
    final lower = fileName.trim().toLowerCase();
    return lower.endsWith('.xlsx') || lower.endsWith('.csv');
  }
}
