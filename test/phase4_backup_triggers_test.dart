import 'dart:async';

import 'package:billx/core/backup/excel/auto_backup_settings.dart';
import 'package:billx/core/backup/excel/backup_manual_saver.dart';
import 'package:billx/core/backup/excel/backup_mutex.dart';
import 'package:billx/core/backup/excel/backup_scheduler.dart';
import 'package:billx/core/backup/excel/backup_status.dart';
import 'package:billx/core/backup/excel/backup_storage.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/usecases/save_excel_backup_usecase.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/backup_and_export_page.dart';
import 'package:billx/features/account/presentation/pages/confirm_logout_page.dart';
import 'package:billx/features/account/presentation/pages/welcome_page.dart';
import 'package:drift/drift.dart' show Value;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    InjectionContainer.setExcelBackupOverrides();
    await InjectionContainer.closeDatabase();
  });

  Future<AppDatabase> createDbWithSeededProduct() async {
    final db = AppDatabase(NativeDatabase.memory());
    await db.into(db.products).insert(
          ProductsCompanion.insert(
            id: 'prod-1',
            name: 'PreLogout Soap',
            priceMinor: 4500,
            stockQuantity: const Value(10),
            unit: const Value('Pcs'),
            category: const Value('General'),
            uuid: const Value('22222222-2222-4222-8222-222222222222'),
          ),
        );
    return db;
  }

  group('ConfirmLogoutPage pre-logout blocking backup & failure flow', () {
    testWidgets(
        'shows blocking progress, saves Excel snapshot with trigger=logout, logs out, and preserves local DB data',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'billx_is_authenticated': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final db = await createDbWithSeededProduct();
      addTearDown(db.close);

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );

      final fakeStorage = FakeBackupStorage(
        locationLabel: 'Documents/BillX',
        clock: () => DateTime(2026, 12, 7, 19, 10),
      );
      final statusStore = BackupStatusStore(
        getSharedPreferences: () async => prefs,
        clock: () => DateTime(2026, 12, 7, 19, 10),
      );
      final exportCompleter = Completer<void>();

      final saveUseCase = SaveExcelBackupUseCase(
        exporter: ExcelBackupExporter(
          getDatabase: () async {
            await exportCompleter.future;
            return db;
          },
          getSharedPreferences: () async => prefs,
          clock: () => DateTime(2026, 12, 7, 19, 10),
          useIsolate: false,
        ),
        manualSaver: const BackupManualSaver(),
        autoStorageFactory: ({allowInteractivePermissionPrompt = false}) =>
            fakeStorage,
        statusStore: statusStore,
        mutex: BackupExecutionMutex.inMemory(),
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        BlocProvider<AccountBloc>(
          create: (_) => InjectionContainer.createAccountBloc(),
          child: MaterialApp(
            home: ConfirmLogoutPage(
              businessName: 'Sunrise Mart',
              email: 'owner@sunrise.in',
              saveBackupUseCase: saveUseCase,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Log Out'));
      await tester.pump();

      // Blocking progress dialog is displayed while export is running.
      expect(
        find.byKey(const ValueKey('logout_backup_progress_dialog')),
        findsOneWidget,
      );
      expect(find.byType(WelcomePage), findsNothing);

      // Complete export -> logs out cleanly and moves to WelcomePage.
      exportCompleter.complete();
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(await fakeStorage.listOwned(), hasLength(1));

      final status = await statusStore.load();
      expect(status.lastTrigger, BackupTrigger.logout);
      expect(status.lastError, isNull);

      // Auth session cleared, but local business database is NEVER erased on logout.
      expect(prefs.getBool('billx_is_authenticated'), isFalse);
      final products = await db.select(db.products).get();
      expect(products, hasLength(1));
      expect(products.single.name, 'PreLogout Soap');
    });

    testWidgets(
        'on pre-logout backup failure shows Cancel / Log out anyway prompt',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'billx_is_authenticated': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final db = await createDbWithSeededProduct();
      addTearDown(db.close);

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );

      final failingStorage = FakeBackupStorage(
        locationLabel: 'Documents/BillX',
      )..failSaveWith = StateError('Storage full');
      final statusStore = BackupStatusStore(
        getSharedPreferences: () async => prefs,
      );

      final saveUseCase = SaveExcelBackupUseCase(
        exporter: ExcelBackupExporter(
          getDatabase: () async => db,
          getSharedPreferences: () async => prefs,
          useIsolate: false,
        ),
        manualSaver: const BackupManualSaver(),
        autoStorageFactory: ({allowInteractivePermissionPrompt = false}) =>
            failingStorage,
        statusStore: statusStore,
        mutex: BackupExecutionMutex.inMemory(),
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        BlocProvider<AccountBloc>(
          create: (_) => InjectionContainer.createAccountBloc(),
          child: MaterialApp(
            home: ConfirmLogoutPage(
              businessName: 'Sunrise Mart',
              saveBackupUseCase: saveUseCase,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Tap Log Out -> failure prompt shown -> Cancel keeps user logged in
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('logout_backup_failed_dialog')),
        findsOneWidget,
      );
      expect(find.text('Backup failed. Log out anyway?'), findsOneWidget);

      await tester.tap(
        find.byKey(const ValueKey('logout_backup_failed_cancel_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmLogoutPage), findsOneWidget);
      expect(find.byType(WelcomePage), findsNothing);
      expect(prefs.getBool('billx_is_authenticated'), isTrue);

      // 2. Tap Log Out again -> Log out anyway proceeds to logout and retains local data
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('logout_backup_failed_proceed_button')),
      );
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(prefs.getBool('billx_is_authenticated'), isFalse);
      final products = await db.select(db.products).get();
      expect(products, hasLength(1));
    });
  });

  group('BackupAndExportPage Auto-save daily switch & time picker', () {
    testWidgets(
        'defaults to Auto-save daily ON at 5:00 PM, persists switch and custom scheduled time, and syncs scheduler',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      InjectionContainer.init(isAuthenticated: true);

      final taskScheduler = FakeBackupTaskScheduler();
      final settingsStore = AutoBackupSettingsStore();
      final scheduler = BackupScheduler(
        settingsStore: settingsStore,
        statusStore: BackupStatusStore(),
        mutex: BackupExecutionMutex.inMemory(),
        saveUseCaseFactory: () => throw UnimplementedError(),
        taskScheduler: taskScheduler,
        clock: () => DateTime(2026, 12, 7, 10, 0),
        isAndroid: () => true,
      );

      await tester.binding.setSurfaceSize(const Size(390, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => InjectionContainer.createAccountBloc()),
            BlocProvider(
              create: (_) => InjectionContainer.createDashboardBloc(),
            ),
            BlocProvider(create: (_) => InjectionContainer.createBillingBloc()),
            BlocProvider(
              create: (_) => InjectionContainer.createQuickBillBloc(),
            ),
            BlocProvider(
              create: (_) => InjectionContainer.createProductsBloc(),
            ),
            BlocProvider(create: (_) => InjectionContainer.createPartiesBloc()),
          ],
          child: MaterialApp(
            home: BackupAndExportPage(
              autoSettingsStore: settingsStore,
              backupScheduler: scheduler,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      // Default values rendered cleanly
      final switchFinder = find.byKey(const ValueKey('auto_save_daily_switch'));
      await tester.ensureVisible(switchFinder);
      expect(tester.widget<Switch>(switchFinder).value, isTrue);
      expect(
        find.byKey(const ValueKey('auto_save_time_value')),
        findsOneWidget,
      );
      expect(find.text('5:00 PM'), findsOneWidget);

      // Tap time row and pick a new scheduled time (8:30 PM -> 20:30 in 24h picker dial / text input)
      await tester.ensureVisible(
        find.byKey(const ValueKey('auto_save_time_tile')),
      );
      await tester.tap(find.byKey(const ValueKey('auto_save_time_tile')));
      await tester.pumpAndSettle();

      // Switch Flutter TimePickerDialog to keyboard input mode and enter 8:30 PM cleanly.
      final keyboardModeBtn = find.byIcon(Icons.keyboard_outlined);
      if (keyboardModeBtn.evaluate().isNotEmpty) {
        await tester.tap(keyboardModeBtn);
        await tester.pumpAndSettle();
      }
      final fields = find.byType(TextFormField);
      expect(fields, findsNWidgets(2));
      await tester.enterText(fields.at(0), '8');
      await tester.enterText(fields.at(1), '30');
      await tester.tap(find.text('PM'));
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      expect(find.text('8:30 PM'), findsOneWidget);
      var loaded = await settingsStore.load(reload: true);
      expect(loaded.enabled, isTrue);
      expect(loaded.hour, 20);
      expect(loaded.minute, 30);
      expect(taskScheduler.scheduledRequests, isNotEmpty);

      // Toggle Auto-save daily OFF -> persisted and cancels Android schedule
      await tester.ensureVisible(switchFinder);
      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      expect(tester.widget<Switch>(switchFinder).value, isFalse);
      loaded = await settingsStore.load(reload: true);
      expect(loaded.enabled, isFalse);
      expect(
        taskScheduler.cancelledUniqueNames,
        contains(BackupScheduler.dailyUniqueTaskName),
      );
    });
  });
}
