import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';

/// Abstraction around `FilePicker.saveFile` for testing manual `"Save to..."`
/// flows cleanly without invoking native save dialogs.
abstract class RawSaveFileAdapter {
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required String dialogTitle,
  });
}

class PlatformRawSaveFileAdapter implements RawSaveFileAdapter {
  const PlatformRawSaveFileAdapter();

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required String dialogTitle,
  }) {
    return FilePicker.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      bytes: bytes,
      mimeType: mimeType,
    );
  }
}

/// Result returned after a manual `"Save to..."` user dialog attempt.
class ManualBackupSaveResult {
  final bool saved;
  final Uri? uri;
  final String? locationLabel;

  const ManualBackupSaveResult.cancelled()
      : saved = false,
        uri = null,
        locationLabel = null;

  const ManualBackupSaveResult.saved({
    required this.uri,
    required this.locationLabel,
  }) : saved = true;
}

/// Saves `.xlsx` backup snapshots to a user-chosen destination via the OS
/// system save dialog (`FilePicker.saveFile`).
///
/// Manual saves are owned exclusively by the user (Documents, Downloads, SD card
/// on Android; Files / iCloud Drive on iPhone) and are never pruned by auto-save
/// retention.
class BackupManualSaver {
  static const String xlsxMimeType =
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet';
  static const String csvMimeType = 'text/csv';

  final RawSaveFileAdapter adapter;
  final bool writeDesktopFileIfPath;

  const BackupManualSaver({
    this.adapter = const PlatformRawSaveFileAdapter(),
    bool? writeDesktopFileIfPath,
  }) : writeDesktopFileIfPath = writeDesktopFileIfPath ?? true;

  /// Prompts the user to save [bytes] under [fileName]. Returns
  /// [ManualBackupSaveResult.cancelled] when the dialog is dismissed.
  Future<ManualBackupSaveResult> saveToUserPickedLocation({
    required String fileName,
    required Uint8List bytes,
    String dialogTitle = 'Save BillX backup (.xlsx)',
    String? mimeType,
  }) async {
    final resolvedMime = mimeType ??
        (fileName.trim().toLowerCase().endsWith('.csv')
            ? csvMimeType
            : xlsxMimeType);
    final uri = await adapter.saveFile(
      dialogTitle: dialogTitle,
      fileName: fileName,
      bytes: bytes,
      mimeType: resolvedMime,
    );
    if (uri == null) {
      return const ManualBackupSaveResult.cancelled();
    }

    // On desktop targets (Windows/macOS/Linux), some FilePicker implementations
    // return the chosen file:// path without writing bytes directly.
    if (writeDesktopFileIfPath &&
        !kIsWeb &&
        (Platform.isWindows || Platform.isMacOS || Platform.isLinux) &&
        (uri.scheme.isEmpty || uri.scheme == 'file')) {
      final path = uri.scheme == 'file' ? uri.toFilePath() : uri.toString();
      if (path.isNotEmpty) {
        final file = File(path);
        if (!await file.exists() || await file.length() == 0) {
          await file.writeAsBytes(bytes, flush: true);
        }
      }
    }

    return ManualBackupSaveResult.saved(
      uri: uri,
      locationLabel: formatLocationLabel(uri: uri, fallbackName: fileName),
    );
  }

  static String formatLocationLabel({
    required Uri uri,
    required String fallbackName,
  }) {
    if (uri.scheme == 'content') {
      return 'Selected folder · $fallbackName';
    }
    final segments = uri.pathSegments.where((s) => s.isNotEmpty).toList();
    if (segments.length >= 2) {
      return '${segments[segments.length - 2]}/${segments.last}';
    }
    if (segments.isNotEmpty) {
      return segments.last;
    }
    return fallbackName;
  }
}
