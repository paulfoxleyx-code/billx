import 'package:billx/core/backup/excel/backup_status.dart';
import 'package:billx/core/backup/excel/backup_status_formatter.dart';
import 'package:billx/core/backup/excel/backup_storage.dart';
import 'package:billx/core/backup/excel/excel_backup_schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('BackupStatusFormatter', () {
    test('formats null lastSuccessAt as Not saved yet', () {
      final display = BackupStatusFormatter.formatLastSaved(
        BackupStatus.empty,
        nowLocal: DateTime(2026, 12, 7, 18, 0),
      );
      expect(display.text, 'Not saved yet');
      expect(display.isNotSavedYet, isTrue);
    });

    test('formats Today, Yesterday, and older dates cleanly', () {
      final now = DateTime(2026, 12, 7, 19, 30);

      final todayDisplay = BackupStatusFormatter.formatLastSaved(
        BackupStatus(
          lastSuccessAt: DateTime(2026, 12, 7, 17, 0).toUtc(),
          lastAttemptAt: DateTime(2026, 12, 7, 17, 0).toUtc(),
          lastTrigger: BackupTrigger.daily,
        ),
        nowLocal: now,
      );
      expect(todayDisplay.isNotSavedYet, isFalse);
      expect(todayDisplay.text, 'Last saved: Today 5:00 PM');

      final yesterdayDisplay = BackupStatusFormatter.formatLastSaved(
        BackupStatus(
          lastSuccessAt: DateTime(2026, 12, 6, 9, 15).toUtc(),
          lastAttemptAt: DateTime(2026, 12, 6, 9, 15).toUtc(),
          lastTrigger: BackupTrigger.manual,
        ),
        nowLocal: now,
      );
      expect(yesterdayDisplay.text, 'Last saved: Yesterday 9:15 AM');

      final olderDisplay = BackupStatusFormatter.formatLastSaved(
        BackupStatus(
          lastSuccessAt: DateTime(2026, 12, 1, 14, 5).toUtc(),
          lastAttemptAt: DateTime(2026, 12, 1, 14, 5).toUtc(),
          lastTrigger: BackupTrigger.manual,
        ),
        nowLocal: now,
      );
      expect(olderDisplay.text, 'Last saved: 1 Dec 2026 2:05 PM');
    });

    test('normalizes storage full, permission denied, and generic failures', () {
      expect(
        BackupStatusFormatter.formatFailureReason(
          StateError('ENOSPC: no space left on device'),
        ),
        'Save failed: storage full.',
      );
      expect(
        BackupStatusFormatter.formatFailureReason(
          const BackupStoragePermissionException('Storage permission needed'),
        ),
        'Save failed: storage permission not allowed.',
      );
      expect(
        BackupStatusFormatter.formatFailureReason(
          Exception('User denied storage access'),
        ),
        'Save failed: permission not allowed.',
      );
      expect(
        BackupStatusFormatter.formatFailureReason(
          Exception('I/O write aborted'),
        ),
        'Save failed: I/O write aborted',
      );
    });
  });

  group('FirstManualSaveNoticeStore', () {
    test('returns true only once and key is excluded from Excel exports', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final store = FirstManualSaveNoticeStore();

      expect(await store.hasShown(), isFalse);
      expect(await store.consumeIfFirstSave(), isTrue);
      expect(await store.hasShown(), isTrue);
      expect(await store.consumeIfFirstSave(), isFalse);

      expect(
        ExcelBackupSchema.forbiddenSecretOrDeviceKeys,
        contains(FirstManualSaveNoticeStore.prefsKey),
      );
    });
  });
}
