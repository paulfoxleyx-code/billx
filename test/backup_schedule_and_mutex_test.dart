import 'dart:async';
import 'dart:io';

import 'package:billx/core/backup/excel/auto_backup_settings.dart';
import 'package:billx/core/backup/excel/backup_mutex.dart';
import 'package:billx/core/backup/excel/backup_schedule_policy.dart';
import 'package:billx/core/backup/excel/backup_status.dart';
import 'package:billx/core/backup/excel/excel_backup_schema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('AutoBackupSettings & AutoBackupSettingsStore', () {
    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    test('defaults to ON at 5:00 PM and formats 12h labels', () async {
      final store = AutoBackupSettingsStore();
      final initial = await store.load();
      expect(initial.enabled, isTrue);
      expect(initial.hour, 17);
      expect(initial.minute, 0);
      expect(initial.formattedTime12h(), '5:00 PM');

      expect(
        const AutoBackupSettings(hour: 0, minute: 5).formattedTime12h(),
        '12:05 AM',
      );
      expect(
        const AutoBackupSettings(hour: 12, minute: 0).formattedTime12h(),
        '12:00 PM',
      );
      expect(
        const AutoBackupSettings(hour: 9, minute: 30).formattedTime12h(),
        '9:30 AM',
      );
    });

    test('persists enabled toggle and custom time across reloads', () async {
      final store = AutoBackupSettingsStore();
      await store.setEnabled(false);
      await store.setScheduledTime(hour: 21, minute: 45);

      final reloaded = await store.load(reload: true);
      expect(reloaded.enabled, isFalse);
      expect(reloaded.hour, 21);
      expect(reloaded.minute, 45);
      expect(reloaded.formattedTime12h(), '9:45 PM');

      expect(
        ExcelBackupSchema.forbiddenSecretOrDeviceKeys,
        containsAll(<String>[
          AutoBackupSettingsStore.enabledKey,
          AutoBackupSettingsStore.hourKey,
          AutoBackupSettingsStore.minuteKey,
        ]),
      );
    });
  });

  group('BackupSchedulePolicy', () {
    const settings = AutoBackupSettings(enabled: true, hour: 17, minute: 0);

    test('schedules today when before configured time and skips catch-up', () {
      final now = DateTime(2026, 12, 7, 16, 40);
      final next = BackupSchedulePolicy.nextScheduledRunLocal(
        nowLocal: now,
        settings: settings,
      );
      expect(next, DateTime(2026, 12, 7, 17, 0));
      expect(
        BackupSchedulePolicy.nextInitialDelay(nowLocal: now, settings: settings),
        const Duration(minutes: 20),
      );
      expect(
        BackupSchedulePolicy.shouldRunCatchUp(
          settings: settings,
          status: BackupStatus.empty,
          nowLocal: now,
        ),
        isFalse,
      );
    });

    test('schedules tomorrow across year boundary when at/after configured time', () {
      final now = DateTime(2026, 12, 31, 17, 15);
      final next = BackupSchedulePolicy.nextScheduledRunLocal(
        nowLocal: now,
        settings: settings,
      );
      expect(next, DateTime(2027, 1, 1, 17, 0));
      expect(
        BackupSchedulePolicy.nextInitialDelay(nowLocal: now, settings: settings),
        const Duration(hours: 23, minutes: 45),
      );
    });

    test('triggers catch-up after configured time only if no success since target', () {
      final now = DateTime(2026, 12, 7, 18, 30);

      // No prior backup -> catch-up due
      expect(
        BackupSchedulePolicy.shouldRunCatchUp(
          settings: settings,
          status: BackupStatus.empty,
          nowLocal: now,
        ),
        isTrue,
      );

      // Succeeded earlier today BEFORE 5:00 PM -> catch-up due
      expect(
        BackupSchedulePolicy.shouldRunCatchUp(
          settings: settings,
          status: BackupStatus(
            lastSuccessAt: DateTime(2026, 12, 7, 14, 0).toUtc(),
          ),
          nowLocal: now,
        ),
        isTrue,
      );

      // Succeeded at 5:00 PM exactly -> catch-up NOT due
      expect(
        BackupSchedulePolicy.shouldRunCatchUp(
          settings: settings,
          status: BackupStatus(
            lastSuccessAt: DateTime(2026, 12, 7, 17, 0).toUtc(),
          ),
          nowLocal: now,
        ),
        isFalse,
      );

      // Succeeded after 5:00 PM -> catch-up NOT due
      expect(
        BackupSchedulePolicy.shouldRunCatchUp(
          settings: settings,
          status: BackupStatus(
            lastSuccessAt: DateTime(2026, 12, 7, 17, 45).toUtc(),
          ),
          nowLocal: now,
        ),
        isFalse,
      );

      // Disabled setting -> catch-up NEVER due
      expect(
        BackupSchedulePolicy.shouldRunCatchUp(
          settings: settings.copyWith(enabled: false),
          status: BackupStatus.empty,
          nowLocal: now,
        ),
        isFalse,
      );
    });
  });

  group('BackupExecutionMutex', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('billx_mutex_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('runIfIdle ignores duplicate triggers inside same isolate and across instances', () async {
      final mutexA = BackupExecutionMutex(
        lockParentDirProvider: () async => tempDir,
      );
      final mutexB = BackupExecutionMutex(
        lockParentDirProvider: () async => tempDir,
      );

      final gate = Completer<void>();
      var executionCount = 0;

      final first = mutexA.runIfIdle(() async {
        executionCount += 1;
        await gate.future;
        return 'ok';
      });

      // Give first future a microtask tick to acquire lock dir.
      await Future<void>.delayed(const Duration(milliseconds: 10));

      final sameIsolateDup = await mutexA.runIfIdle(() async {
        executionCount += 1;
        return 'dup1';
      });
      final otherIsolateDup = await mutexB.runIfIdle(() async {
        executionCount += 1;
        return 'dup2';
      });

      expect(sameIsolateDup.acquired, isFalse);
      expect(otherIsolateDup.acquired, isFalse);

      gate.complete();
      final firstResult = await first;
      expect(firstResult.acquired, isTrue);
      expect(firstResult.value, 'ok');
      expect(executionCount, 1);

      // Lock is released afterwards.
      final subsequent = await mutexB.runIfIdle(() async {
        executionCount += 1;
        return 'second';
      });
      expect(subsequent.acquired, isTrue);
      expect(subsequent.value, 'second');
      expect(executionCount, 2);
    });

    test('runExclusive waits for active cross-instance lock and serializes runs', () async {
      final bgMutex = BackupExecutionMutex(
        lockParentDirProvider: () async => tempDir,
      );
      final fgMutex = BackupExecutionMutex(
        lockParentDirProvider: () async => tempDir,
      );

      final events = <String>[];
      final bgStarted = Completer<void>();
      final bgRelease = Completer<void>();

      final bgFuture = bgMutex.runIfIdle(() async {
        events.add('bg_start');
        bgStarted.complete();
        await bgRelease.future;
        events.add('bg_end');
        return 1;
      });

      await bgStarted.future;

      final logoutFuture = fgMutex.runExclusive(() async {
        events.add('logout_start');
        events.add('logout_end');
        return 2;
      });

      // Confirm logoutFuture has not started yet while background holds lock.
      await Future<void>.delayed(const Duration(milliseconds: 60));
      expect(events, <String>['bg_start']);

      bgRelease.complete();
      await bgFuture;
      final logoutVal = await logoutFuture;

      expect(logoutVal, 2);
      expect(events, <String>['bg_start', 'bg_end', 'logout_start', 'logout_end']);
    });

    test('runIfIdle reclaims stale filesystem lock left by crashed run', () async {
      final now = DateTime.utc(2026, 12, 7, 17, 30);
      final lockFile = File(
        '${tempDir.path}${Platform.pathSeparator}${BackupExecutionMutex.lockFileName}',
      );
      final staleTs = now.subtract(const Duration(minutes: 25));
      await lockFile.writeAsString('${staleTs.toIso8601String()}|dead_token');

      final mutex = BackupExecutionMutex(
        lockParentDirProvider: () async => tempDir,
        clock: () => now,
      );

      final outcome = await mutex.runIfIdle(() async => 'recovered');
      expect(outcome.acquired, isTrue);
      expect(outcome.value, 'recovered');
      expect(await lockFile.exists(), isFalse);
    });
  });
}
