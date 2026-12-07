import 'dart:async';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../features/account/domain/usecases/save_excel_backup_usecase.dart';
import '../../database/app_database.dart';
import '../../services/notifications/app_notification_manager.dart';
import '../../services/notifications/firebase_notification_service.dart';
import '../../services/notifications/local_notification_service.dart';
import 'auto_backup_settings.dart';
import 'backup_manual_saver.dart';
import 'backup_mutex.dart';
import 'backup_retention.dart';
import 'backup_schedule_policy.dart';
import 'backup_status.dart';
import 'backup_storage.dart';
import 'excel_backup_exporter.dart';

/// Abstraction over Android's background OS task scheduler (`workmanager`).
///
/// Kept behind a narrow interface so pure-Dart/widget tests run offline with
/// [FakeBackupTaskScheduler], and [WorkmanagerStubTaskScheduler] can swap to
/// `Workmanager().initialize(...)` / `registerOneOffTask(...)` once the
/// `workmanager` package is resolved online.
abstract class BackupTaskScheduler {
  Future<void> initialize({required Function dispatcher});

  Future<void> scheduleDailyOneOff({
    required String uniqueName,
    required String taskName,
    required Duration initialDelay,
    bool requiresStorageNotLow = true,
  });

  Future<void> cancelByUniqueName(String uniqueName);
}

/// Recorded schedule command captured by [FakeBackupTaskScheduler] or
/// [WorkmanagerStubTaskScheduler].
class ScheduledBackupTaskRequest {
  final String uniqueName;
  final String taskName;
  final Duration initialDelay;
  final bool requiresStorageNotLow;

  const ScheduledBackupTaskRequest({
    required this.uniqueName,
    required this.taskName,
    required this.initialDelay,
    required this.requiresStorageNotLow,
  });
}

/// In-memory [BackupTaskScheduler] for unit and lifecycle tests.
class FakeBackupTaskScheduler implements BackupTaskScheduler {
  Function? initializedDispatcher;
  final List<ScheduledBackupTaskRequest> scheduledRequests =
      <ScheduledBackupTaskRequest>[];
  final List<String> cancelledUniqueNames = <String>[];

  @override
  Future<void> initialize({required Function dispatcher}) async {
    initializedDispatcher = dispatcher;
  }

  @override
  Future<void> scheduleDailyOneOff({
    required String uniqueName,
    required String taskName,
    required Duration initialDelay,
    bool requiresStorageNotLow = true,
  }) async {
    scheduledRequests.add(
      ScheduledBackupTaskRequest(
        uniqueName: uniqueName,
        taskName: taskName,
        initialDelay: initialDelay,
        requiresStorageNotLow: requiresStorageNotLow,
      ),
    );
  }

  @override
  Future<void> cancelByUniqueName(String uniqueName) async {
    cancelledUniqueNames.add(uniqueName);
  }
}

/// Default no-op OS task scheduler stub used while `workmanager` is blocked from
/// `pub.dev` resolution in this environment (see Decision #37 in
/// `docs/DECISIONS.md`).
///
/// To bind real Android WorkManager once `workmanager` is installed:
/// ```dart
/// Workmanager().initialize(excelBackupWorkmanagerDispatcher);
/// Workmanager().registerOneOffTask(
///   uniqueName,
///   taskName,
///   initialDelay: initialDelay,
///   existingWorkPolicy: ExistingWorkPolicy.replace,
///   constraints: Constraints(requiresStorageNotLow: requiresStorageNotLow),
/// );
/// ```
class WorkmanagerStubTaskScheduler implements BackupTaskScheduler {
  ScheduledBackupTaskRequest? lastScheduledRequest;
  String? lastCancelledUniqueName;
  bool isInitialized = false;

  static const bool isWorkmanagerLinked = false;

  @override
  Future<void> initialize({required Function dispatcher}) async {
    isInitialized = true;
  }

  @override
  Future<void> scheduleDailyOneOff({
    required String uniqueName,
    required String taskName,
    required Duration initialDelay,
    bool requiresStorageNotLow = true,
  }) async {
    lastScheduledRequest = ScheduledBackupTaskRequest(
      uniqueName: uniqueName,
      taskName: taskName,
      initialDelay: initialDelay,
      requiresStorageNotLow: requiresStorageNotLow,
    );
  }

  @override
  Future<void> cancelByUniqueName(String uniqueName) async {
    lastCancelledUniqueName = uniqueName;
  }
}

/// Top-level background worker entry point invoked in a separate Flutter
/// isolate by Android's task scheduler.
@pragma('vm:entry-point')
Future<bool> excelBackupBackgroundEntryPoint([
  String taskName = BackupScheduler.dailyTaskName,
  Map<String, dynamic>? inputData,
]) {
  return runHeadlessScheduledBackupTask(taskName: taskName);
}

/// Headless daily backup worker implementation runnable both inside the OS
/// background isolate and directly inside unit tests with injected fakes.
@pragma('vm:entry-point')
Future<bool> runHeadlessScheduledBackupTask({
  String taskName = BackupScheduler.dailyTaskName,
  AppDatabase Function()? databaseFactory,
  Future<SharedPreferences> Function()? sharedPreferencesFactory,
  BackupStorage Function({bool allowInteractivePermissionPrompt})?
      autoStorageFactory,
  AppNotificationManager? notificationManager,
  BackupTaskScheduler? taskScheduler,
  BackupExecutionMutex? mutex,
  DateTime Function()? clock,
  bool Function()? isAndroid,
  bool useIsolate = true,
  ExcelBackupExporter Function({
    required AppDatabase database,
    required SharedPreferences prefs,
    required DateTime Function() clock,
    required bool useIsolate,
  })? exporterFactory,
}) async {
  WidgetsFlutterBinding.ensureInitialized();

  final nowFn = clock ?? DateTime.now;
  final androidCheck = isAndroid ?? () => Platform.isAndroid;
  final scheduler = taskScheduler ?? WorkmanagerStubTaskScheduler();
  final guard = mutex ?? BackupExecutionMutex();
  final prefsProvider =
      sharedPreferencesFactory ?? SharedPreferences.getInstance;
  final prefs = await prefsProvider();
  await prefs.reload();

  final settingsStore = AutoBackupSettingsStore(
    getSharedPreferences: () async => prefs,
  );
  final statusStore = BackupStatusStore(
    getSharedPreferences: () async => prefs,
    clock: nowFn,
  );
  final settings = await settingsStore.load(reload: false);

  try {
    if (!settings.enabled) {
      return true;
    }

    final mutexOutcome = await guard.runIfIdle<void>(() async {
      final db = (databaseFactory ?? () => AppDatabase())();
      try {
        final exporter = exporterFactory != null
            ? exporterFactory(
                database: db,
                prefs: prefs,
                clock: nowFn,
                useIsolate: useIsolate,
              )
            : ExcelBackupExporter(
                getDatabase: () async => db,
                getSharedPreferences: () async => prefs,
                clock: nowFn,
                useIsolate: useIsolate,
              );

        final saveUseCase = SaveExcelBackupUseCase(
          exporter: exporter,
          manualSaver: const BackupManualSaver(),
          autoStorageFactory:
              autoStorageFactory ?? PlatformAutoBackupStorage.resolve,
          retentionManager: const BackupRetentionManager(),
          statusStore: statusStore,
        );

        await saveUseCase.runAutoBackup(
          trigger: BackupTrigger.daily,
          allowInteractivePermissionPrompt: false,
          skipMutex: true,
        );
      } finally {
        await db.close();
      }
    });

    if (!mutexOutcome.acquired) {
      return true;
    }
    return true;
  } catch (error) {
    final status = await statusStore.load();
    if (status.isLastAttemptSuccess || !status.hasAttempt) {
      await statusStore.recordFailure(
        trigger: BackupTrigger.daily,
        error: error.toString(),
      );
    }
    final notifier = notificationManager ?? _createDefaultNotifier();
    try {
      await notifier.localService.initialize();
      await notifier.notifyBackupFailed(reason: error.toString());
    } catch (_) {}
    return true;
  } finally {
    if (androidCheck()) {
      try {
        final latestSettings = await settingsStore.load(reload: false);
        if (latestSettings.enabled) {
          await scheduler.scheduleDailyOneOff(
            uniqueName: BackupScheduler.dailyUniqueTaskName,
            taskName: taskName,
            initialDelay: BackupSchedulePolicy.nextInitialDelay(
              nowLocal: nowFn(),
              settings: latestSettings,
            ),
            requiresStorageNotLow: true,
          );
        } else {
          await scheduler.cancelByUniqueName(
            BackupScheduler.dailyUniqueTaskName,
          );
        }
      } catch (_) {}
    }
  }
}

AppNotificationManager _createDefaultNotifier() {
  final local = LocalNotificationService();
  return AppNotificationManager(
    localService: local,
    firebaseService: FirebaseNotificationService(local),
  );
}

/// Coordinates Android background one-off scheduling and cross-platform
/// app-start / app-resume catch-up for automatic Excel snapshots.
///
/// iOS intentionally performs zero background scheduling and adds no
/// `UIBackgroundModes`, relying on pre-logout, catch-up, and `"Save to..."`.
class BackupScheduler {
  static const String dailyUniqueTaskName =
      'com.salesmarker.in.daily_excel_backup';
  static const String dailyTaskName = 'billx_daily_excel_backup_task';

  final AutoBackupSettingsStore settingsStore;
  final BackupStatusStore statusStore;
  final BackupExecutionMutex mutex;
  final SaveExcelBackupUseCase Function() saveUseCaseFactory;
  final BackupTaskScheduler taskScheduler;
  final DateTime Function() clock;
  final bool Function() isAndroid;

  bool _schedulerInitialized = false;

  BackupScheduler({
    required this.settingsStore,
    required this.statusStore,
    required this.mutex,
    required this.saveUseCaseFactory,
    BackupTaskScheduler? taskScheduler,
    DateTime Function()? clock,
    bool Function()? isAndroid,
  })  : taskScheduler = taskScheduler ?? WorkmanagerStubTaskScheduler(),
        clock = clock ?? DateTime.now,
        isAndroid = isAndroid ?? (() => Platform.isAndroid);

  /// Registers or cancels the single Android one-off task for the next
  /// occurrence of the user's configured backup time.
  ///
  /// Strictly no-op on iOS and desktop platforms.
  Future<void> syncSchedule() async {
    if (!isAndroid()) return;
    if (!_schedulerInitialized) {
      await taskScheduler.initialize(dispatcher: excelBackupBackgroundEntryPoint);
      _schedulerInitialized = true;
    }

    final settings = await settingsStore.load();
    if (!settings.enabled) {
      await taskScheduler.cancelByUniqueName(dailyUniqueTaskName);
      return;
    }

    final initialDelay = BackupSchedulePolicy.nextInitialDelay(
      nowLocal: clock(),
      settings: settings,
    );
    await taskScheduler.scheduleDailyOneOff(
      uniqueName: dailyUniqueTaskName,
      taskName: dailyTaskName,
      initialDelay: initialDelay,
      requiresStorageNotLow: true,
    );
  }

  /// Checks whether today's scheduled backup time has passed without a
  /// subsequent successful save, and if so executes an auto-backup under the
  /// non-blocking [BackupExecutionMutex.runIfIdle] guard.
  Future<bool> runCatchUpIfDue({bool syncScheduleToo = true}) async {
    if (syncScheduleToo) {
      await syncSchedule();
    }

    final settings = await settingsStore.load(reload: true);
    final status = await statusStore.load();
    if (!BackupSchedulePolicy.shouldRunCatchUp(
      settings: settings,
      status: status,
      nowLocal: clock(),
    )) {
      return false;
    }

    var ranCatchUp = false;
    final mutexResult = await mutex.runIfIdle<bool>(() async {
      // Re-verify inside the mutex so a just-finished worker isn't duplicated.
      final freshSettings = await settingsStore.load(reload: true);
      final freshStatus = await statusStore.load();
      if (!BackupSchedulePolicy.shouldRunCatchUp(
        settings: freshSettings,
        status: freshStatus,
        nowLocal: clock(),
      )) {
        return false;
      }

      try {
        await saveUseCaseFactory().runAutoBackup(
          trigger: BackupTrigger.daily,
          allowInteractivePermissionPrompt: false,
          skipMutex: true,
        );
        return true;
      } catch (_) {
        // Silent background catch-up records failure in BackupStatusStore;
        // UI must never crash or show blocking popups.
        return false;
      }
    });

    ranCatchUp = mutexResult.acquired && (mutexResult.value ?? false);

    if (syncScheduleToo && ranCatchUp) {
      await syncSchedule();
    }
    return ranCatchUp;
  }

  /// Schedules catch-up & daily sync asynchronously without blocking startup or
  /// resume frames.
  void triggerNonBlockingStartOrResumeCheck() {
    unawaited(
      runCatchUpIfDue().catchError((_) => false),
    );
  }
}
