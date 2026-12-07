import 'dart:convert';

import 'package:billx/core/backup/excel/auto_backup_settings.dart';
import 'package:billx/core/backup/excel/backup_manual_saver.dart';
import 'package:billx/core/backup/excel/backup_mutex.dart';
import 'package:billx/core/backup/excel/backup_scheduler.dart';
import 'package:billx/core/backup/excel/backup_status.dart';
import 'package:billx/core/backup/excel/backup_storage.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/notifications/app_notification_manager.dart';
import 'package:billx/core/services/notifications/firebase_notification_service.dart';
import 'package:billx/core/services/notifications/local_notification_service.dart';
import 'package:billx/features/account/domain/usecases/save_excel_backup_usecase.dart';
import 'package:billx/features/account/presentation/widgets/app_startup_gate.dart';
import 'package:billx/main.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _RecordingLocalNotificationService extends LocalNotificationService {
  bool initializeCalled = false;
  final List<String> failureReasons = <String>[];

  @override
  Future<void> initialize() async {
    initializeCalled = true;
  }

  @override
  Future<void> showBackupFailureNotification({required String reason}) async {
    failureReasons.add(reason);
  }
}

class _TrackingSharedPreferences implements SharedPreferences {
  final SharedPreferences _inner;
  int reloadCalls = 0;

  _TrackingSharedPreferences(this._inner);

  @override
  Future<void> reload() async {
    reloadCalls += 1;
    return _inner.reload();
  }

  @override
  Future<bool> clear() => _inner.clear();

  @override
  Future<bool> commit() async => true;

  @override
  bool containsKey(String key) => _inner.containsKey(key);

  @override
  Object? get(String key) => _inner.get(key);

  @override
  bool? getBool(String key) => _inner.getBool(key);

  @override
  double? getDouble(String key) => _inner.getDouble(key);

  @override
  int? getInt(String key) => _inner.getInt(key);

  @override
  Set<String> getKeys() => _inner.getKeys();

  @override
  String? getString(String key) => _inner.getString(key);

  @override
  List<String>? getStringList(String key) => _inner.getStringList(key);

  @override
  Future<bool> remove(String key) => _inner.remove(key);

  @override
  Future<bool> setBool(String key, bool value) => _inner.setBool(key, value);

  @override
  Future<bool> setDouble(String key, double value) =>
      _inner.setDouble(key, value);

  @override
  Future<bool> setInt(String key, int value) => _inner.setInt(key, value);

  @override
  Future<bool> setString(String key, String value) =>
      _inner.setString(key, value);

  @override
  Future<bool> setStringList(String key, List<String> value) =>
      _inner.setStringList(key, value);
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    InjectionContainer.setExcelBackupOverrides();
    await InjectionContainer.closeDatabase();
  });

  group('BackupScheduler scheduling & catch-up', () {
    test(
        'schedules Android one-off daily task with storageNotLow constraint and skips on iOS',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AutoBackupSettingsStore.enabledKey: true,
        AutoBackupSettingsStore.hourKey: 17,
        AutoBackupSettingsStore.minuteKey: 0,
      });

      final taskScheduler = FakeBackupTaskScheduler();
      final statusStore = BackupStatusStore();
      final nowLocal = DateTime(2026, 12, 7, 10, 15);

      final androidScheduler = BackupScheduler(
        settingsStore: AutoBackupSettingsStore(),
        statusStore: statusStore,
        mutex: BackupExecutionMutex.inMemory(),
        saveUseCaseFactory: () => throw UnimplementedError(),
        taskScheduler: taskScheduler,
        clock: () => nowLocal,
        isAndroid: () => true,
      );

      await androidScheduler.syncSchedule();
      expect(
        taskScheduler.initializedDispatcher,
        excelBackupBackgroundEntryPoint,
      );
      expect(taskScheduler.scheduledRequests, hasLength(1));
      final req = taskScheduler.scheduledRequests.single;
      expect(req.uniqueName, BackupScheduler.dailyUniqueTaskName);
      expect(req.taskName, BackupScheduler.dailyTaskName);
      expect(req.requiresStorageNotLow, isTrue);
      expect(req.initialDelay, const Duration(hours: 6, minutes: 45));

      // Turning auto-save OFF cancels existing scheduled task.
      await AutoBackupSettingsStore().setEnabled(false);
      await androidScheduler.syncSchedule();
      expect(
        taskScheduler.cancelledUniqueNames,
        <String>[BackupScheduler.dailyUniqueTaskName],
      );

      // iOS does ZERO background scheduling.
      await AutoBackupSettingsStore().setEnabled(true);
      final iosTaskScheduler = FakeBackupTaskScheduler();
      final iosScheduler = BackupScheduler(
        settingsStore: AutoBackupSettingsStore(),
        statusStore: statusStore,
        mutex: BackupExecutionMutex.inMemory(),
        saveUseCaseFactory: () => throw UnimplementedError(),
        taskScheduler: iosTaskScheduler,
        clock: () => nowLocal,
        isAndroid: () => false,
      );
      await iosScheduler.syncSchedule();
      expect(iosTaskScheduler.scheduledRequests, isEmpty);
      expect(iosTaskScheduler.cancelledUniqueNames, isEmpty);
    });

    test(
        'runCatchUpIfDue exports once after 5 PM, ignores duplicate triggers, and skips when up to date',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AutoBackupSettingsStore.enabledKey: true,
        AutoBackupSettingsStore.hourKey: 17,
        AutoBackupSettingsStore.minuteKey: 0,
      });

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final fakeStorage = FakeBackupStorage(
        locationLabel: 'Documents/BillX',
        clock: () => DateTime(2026, 12, 7, 17, 25),
      );
      var exportCount = 0;
      final currentTime = DateTime(2026, 12, 7, 17, 25);
      final statusStore = BackupStatusStore(clock: () => currentTime);
      final settingsStore = AutoBackupSettingsStore();
      final mutex = BackupExecutionMutex.inMemory();
      final taskScheduler = FakeBackupTaskScheduler();

      final scheduler = BackupScheduler(
        settingsStore: settingsStore,
        statusStore: statusStore,
        mutex: mutex,
        taskScheduler: taskScheduler,
        clock: () => currentTime,
        isAndroid: () => true,
        saveUseCaseFactory: () {
          exportCount += 1;
          return SaveExcelBackupUseCase(
            exporter: ExcelBackupExporter(
              getDatabase: () async => db,
              clock: () => currentTime,
              useIsolate: false,
            ),
            manualSaver: const BackupManualSaver(),
            autoStorageFactory: ({allowInteractivePermissionPrompt = false}) =>
                fakeStorage,
            statusStore: statusStore,
          );
        },
      );

      // Fire two overlapping catch-ups simultaneously (start + resume).
      final results = await Future.wait(<Future<bool>>[
        scheduler.runCatchUpIfDue(),
        scheduler.runCatchUpIfDue(),
      ]);
      expect(results.where((v) => v).length, 1);
      expect(exportCount, 1);
      expect(await fakeStorage.listOwned(), hasLength(1));

      // Calling again afterwards sees today's success >= 5:00 PM -> no-op.
      final second = await scheduler.runCatchUpIfDue();
      expect(second, isFalse);
      expect(exportCount, 1);
    });
  });

  group('Headless @pragma(vm:entry-point) worker isolate runner', () {
    test(
        'opens own DB, reloads prefs, saves snapshot, reschedules, and stays silent on success',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AutoBackupSettingsStore.enabledKey: true,
        AutoBackupSettingsStore.hourKey: 17,
        AutoBackupSettingsStore.minuteKey: 0,
      });
      final trackingPrefs =
          _TrackingSharedPreferences(await SharedPreferences.getInstance());

      var openedOwnDbs = 0;
      AppDatabase? spawnedDb;
      final fakeStorage = FakeBackupStorage(
        locationLabel: 'Documents/BillX',
        clock: () => DateTime(2026, 12, 7, 17, 0),
      );
      final fakeLocalNotif = _RecordingLocalNotificationService();
      final manager = AppNotificationManager(
        localService: fakeLocalNotif,
        firebaseService: FirebaseNotificationService(fakeLocalNotif),
      );
      final fakeTaskScheduler = FakeBackupTaskScheduler();
      final now = DateTime(2026, 12, 7, 17, 1);

      final result = await runHeadlessScheduledBackupTask(
        databaseFactory: () {
          openedOwnDbs += 1;
          final memDb = AppDatabase(NativeDatabase.memory());
          spawnedDb = memDb;
          return memDb;
        },
        sharedPreferencesFactory: () async => trackingPrefs,
        autoStorageFactory: ({allowInteractivePermissionPrompt = false}) {
          expect(allowInteractivePermissionPrompt, isFalse);
          return fakeStorage;
        },
        notificationManager: manager,
        taskScheduler: fakeTaskScheduler,
        mutex: BackupExecutionMutex.inMemory(),
        clock: () => now,
        isAndroid: () => true,
        useIsolate: false,
      );

      expect(result, isTrue);
      expect(openedOwnDbs, 1);
      expect(trackingPrefs.reloadCalls, 1);
      expect(await fakeStorage.listOwned(), hasLength(1));
      // No notification on success!
      expect(fakeLocalNotif.failureReasons, isEmpty);
      // Rescheduled for tomorrow 5:00 PM (23h 59m from 17:01).
      expect(fakeTaskScheduler.scheduledRequests, hasLength(1));
      expect(
        fakeTaskScheduler.scheduledRequests.single.initialDelay,
        const Duration(hours: 23, minutes: 59),
      );
      // Verify the spawned DB was closed at the end of the worker run.
      await expectLater(
        () => spawnedDb!.select(spawnedDb!.products).get(),
        throwsStateError,
      );
    });

    test(
        'notifies ONLY on failure via billx_backup_channel and still reschedules next occurrence',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AutoBackupSettingsStore.enabledKey: true,
        AutoBackupSettingsStore.hourKey: 17,
        AutoBackupSettingsStore.minuteKey: 0,
      });
      final trackingPrefs =
          _TrackingSharedPreferences(await SharedPreferences.getInstance());
      final failingStorage = FakeBackupStorage(
        locationLabel: 'Documents/BillX',
      )..failSaveWith = StateError('Simulated MediaStore disk full failure');
      final fakeLocalNotif = _RecordingLocalNotificationService();
      final manager = AppNotificationManager(
        localService: fakeLocalNotif,
        firebaseService: FirebaseNotificationService(fakeLocalNotif),
      );
      final fakeTaskScheduler = FakeBackupTaskScheduler();
      final now = DateTime(2026, 12, 7, 17, 2);

      final result = await runHeadlessScheduledBackupTask(
        databaseFactory: () => AppDatabase(NativeDatabase.memory()),
        sharedPreferencesFactory: () async => trackingPrefs,
        autoStorageFactory: ({allowInteractivePermissionPrompt = false}) =>
            failingStorage,
        notificationManager: manager,
        taskScheduler: fakeTaskScheduler,
        mutex: BackupExecutionMutex.inMemory(),
        clock: () => now,
        isAndroid: () => true,
        useIsolate: false,
      );

      expect(result, isTrue);
      expect(fakeLocalNotif.initializeCalled, isTrue);
      expect(fakeLocalNotif.failureReasons, hasLength(1));
      expect(
        fakeLocalNotif.failureReasons.single,
        contains('Simulated MediaStore disk full failure'),
      );

      final statusRaw = trackingPrefs.getString(BackupStatusStore.prefsKey)!;
      final statusJson = jsonDecode(statusRaw) as Map<String, dynamic>;
      expect(statusJson['lastTrigger'], BackupTrigger.daily.name);
      expect(
        statusJson['lastError'],
        contains('Simulated MediaStore disk full failure'),
      );

      // Must STILL reschedule for tomorrow despite failure!
      expect(fakeTaskScheduler.scheduledRequests, hasLength(1));
      expect(
        fakeTaskScheduler.scheduledRequests.single.initialDelay,
        const Duration(hours: 23, minutes: 58),
      );
    });
  });

  group('BillXApp & AppStartupGate start & resume catch-up hooks', () {
    testWidgets(
        'triggers non-blocking catch-up on app startup and resumed lifecycle events',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        AutoBackupSettingsStore.enabledKey: true,
        AutoBackupSettingsStore.hourKey: 17,
        AutoBackupSettingsStore.minuteKey: 0,
      });
      InjectionContainer.init(isAuthenticated: true);

      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);
      final now = DateTime(2026, 12, 7, 18, 0);
      final fakeStorage = FakeBackupStorage(
        locationLabel: 'Documents/BillX',
        clock: () => now,
      );
      final statusStore = BackupStatusStore(clock: () => now);
      var runs = 0;

      final scheduler = BackupScheduler(
        settingsStore: AutoBackupSettingsStore(),
        statusStore: statusStore,
        mutex: BackupExecutionMutex.inMemory(),
        taskScheduler: FakeBackupTaskScheduler(),
        clock: () => now,
        isAndroid: () => true,
        saveUseCaseFactory: () {
          runs += 1;
          return SaveExcelBackupUseCase(
            exporter: ExcelBackupExporter(
              getDatabase: () async => db,
              clock: () => now,
              useIsolate: false,
            ),
            manualSaver: const BackupManualSaver(),
            autoStorageFactory: ({allowInteractivePermissionPrompt = false}) =>
                fakeStorage,
            statusStore: statusStore,
          );
        },
      );
      InjectionContainer.setExcelBackupOverrides(scheduler: scheduler);

      // 1. Startup via AppStartupGate
      await tester.pumpWidget(
        const BillXApp(
          isAuthenticated: true,
          home: AppStartupGate(isAuthenticated: true),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
      expect(runs, 1);
      expect(await fakeStorage.listOwned(), hasLength(1));

      // 2. Resume after clearing status for simulation checks again cleanly
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(BackupStatusStore.prefsKey);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump(const Duration(seconds: 1));
      expect(runs, 2);
    });
  });
}
