import 'dart:convert';

import 'package:billx/core/backup/excel/backup_file_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _RecordingPickerAdapter implements RawFilePickerAdapter {
  final List<({FileType type, List<String>? allowedExtensions})> calls = [];
  final Future<PickedBackupFile?> Function(
    FileType type,
    List<String>? allowedExtensions,
  ) onPick;

  _RecordingPickerAdapter(this.onPick);

  @override
  Future<PickedBackupFile?> pick({
    required FileType type,
    List<String>? allowedExtensions,
    required String dialogTitle,
  }) {
    calls.add((type: type, allowedExtensions: allowedExtensions));
    return onPick(type, allowedExtensions);
  }
}

void main() {
  group('BackupFilePickerService', () {
    final validZipHeaderBytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 1, 2]);

    test('uses FileType.custom with xlsx extension and accepts valid PK payload', () async {
      final adapter = _RecordingPickerAdapter((type, exts) async {
        return PickedBackupFile(
          fileName: 'BillX_Backup_Shop_2026-12-07.xlsx',
          bytes: validZipHeaderBytes,
        );
      });
      final service = BackupFilePickerService(adapter: adapter);

      final picked = await service.pickExcelBackup();
      expect(picked, isNotNull);
      expect(picked!.fileName, 'BillX_Backup_Shop_2026-12-07.xlsx');
      expect(adapter.calls, hasLength(1));
      expect(adapter.calls.first.type, FileType.custom);
      expect(adapter.calls.first.allowedExtensions, ['xlsx']);
    });

    test('falls back to FileType.any when FileType.custom throws PlatformException', () async {
      final adapter = _RecordingPickerAdapter((type, exts) async {
        if (type == FileType.custom) {
          throw PlatformException(code: 'UNSUPPORTED_FILTER');
        }
        return PickedBackupFile(
          fileName: 'backup.XLSX',
          bytes: validZipHeaderBytes,
        );
      });
      final service = BackupFilePickerService(adapter: adapter);

      final picked = await service.pickExcelBackup();
      expect(picked, isNotNull);
      expect(adapter.calls.map((c) => c.type), [FileType.custom, FileType.any]);
    });

    test('supports explicit forceAnyFileType fallback when OEM greys out .xlsx', () async {
      final adapter = _RecordingPickerAdapter((type, exts) async {
        return PickedBackupFile(
          fileName: 'manual.xlsx',
          bytes: validZipHeaderBytes,
        );
      });
      final service = BackupFilePickerService(adapter: adapter);

      final picked = await service.pickExcelBackup(forceAnyFileType: true);
      expect(picked, isNotNull);
      expect(adapter.calls.single.type, FileType.any);
      expect(adapter.calls.single.allowedExtensions, isNull);
    });

    test('rejects non-.xlsx extension under FileType.any fallback', () async {
      final adapter = _RecordingPickerAdapter((type, exts) async {
        return PickedBackupFile(
          fileName: 'notes.pdf',
          bytes: validZipHeaderBytes,
        );
      });
      final service = BackupFilePickerService(adapter: adapter);

      await expectLater(
        () => service.pickExcelBackup(forceAnyFileType: true),
        throwsA(isA<BackupFilePickerException>()),
      );
    });

    test('rejects .xlsx file lacking ZIP PK header', () async {
      final adapter = _RecordingPickerAdapter((type, exts) async {
        return PickedBackupFile(
          fileName: 'fake.xlsx',
          bytes: Uint8List.fromList(utf8.encode('<html>not zip</html>')),
        );
      });
      final service = BackupFilePickerService(adapter: adapter);

      await expectLater(
        () => service.pickExcelBackup(forceAnyFileType: true),
        throwsA(isA<BackupFilePickerException>()),
      );
    });

    test('returns null cleanly when user cancels', () async {
      final adapter = _RecordingPickerAdapter((type, exts) async => null);
      final service = BackupFilePickerService(adapter: adapter);

      expect(await service.pickExcelBackup(), isNull);
    });
  });
}
