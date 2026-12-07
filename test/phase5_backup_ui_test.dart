import 'dart:typed_data';

import 'package:billx/core/backup/excel/backup_manual_saver.dart';
import 'package:billx/core/backup/excel/backup_mutex.dart';
import 'package:billx/core/backup/excel/backup_status.dart';
import 'package:billx/core/backup/excel/backup_status_formatter.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/config/feature_flags.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/account_plan.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/backup_and_export_page.dart';
import 'package:billx/features/account/presentation/pages/confirm_logout_page.dart';
import 'package:billx/features/account/presentation/pages/welcome_page.dart';
import 'package:billx/features/account/presentation/widgets/backup_actions.dart';
import 'package:billx/features/ai_assistant/presentation/bloc/ai_vision_bloc.dart';
import 'package:billx/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:billx/features/dashboard/presentation/bloc/dashboard_bloc.dart';
import 'package:billx/features/dashboard/presentation/pages/dashboard_page.dart';
import 'package:billx/features/dashboard/presentation/pages/sync_page.dart';
import 'package:billx/features/dashboard/presentation/widgets/sync_status_card.dart';
import 'package:billx/features/parties/presentation/bloc/parties_bloc.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubSaveAdapter implements RawSaveFileAdapter {
  Future<Uri?> Function(String fileName, Uint8List bytes) handler;

  _StubSaveAdapter(this.handler);

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required String dialogTitle,
  }) {
    return handler(fileName, bytes);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() async {
    FeatureFlags.resetTestOverrides();
    AccountPlanProvider.resetDebugOverride();
    InjectionContainer.setExcelBackupOverrides();
    await InjectionContainer.closeDatabase();
  });

  group('Phase 5 UI surfaces & compact/full BackupActions', () {
    testWidgets(
        'Dashboard SyncStatusCard shows compact BackupActions and opens SyncPage on tap',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      InjectionContainer.init(isAuthenticated: true);

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<DashboardBloc>(
              create: (_) => InjectionContainer.createDashboardBloc(),
            ),
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
            BlocProvider<AiVisionBloc>(
              create: (_) => InjectionContainer.createAiVisionBloc(),
            ),
          ],
          child: const MaterialApp(home: DashboardPage(showHeader: true)),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SyncStatusCard), findsOneWidget);
      final compactActions = tester.widget<BackupActions>(
        find.byType(BackupActions),
      );
      expect(compactActions.layout, BackupActionsLayout.compact);
      expect(find.text('Not saved yet'), findsOneWidget);
      expect(find.byTooltip('Save to...'), findsOneWidget);
      // Hidden by default when enableCloudUpload is false / Free plan
      expect(find.byTooltip('Upload to cloud'), findsNothing);
      expect(find.text('Syncing offline sales...'), findsNothing);

      // Tap the SyncStatusCard title area to open SyncPage
      await tester.tap(find.text('Excel Backup'));
      await tester.pumpAndSettle();

      expect(find.byType(SyncPage), findsOneWidget);
      final syncActions = tester.widget<BackupActions>(
        find.byType(BackupActions),
      );
      expect(syncActions.layout, BackupActionsLayout.full);
      expect(find.text('Backup & Sync'), findsOneWidget);
      expect(find.text('Auto-save & Restore'), findsOneWidget);
    });

    testWidgets(
        'SyncPage saves manually and updates Dashboard SyncStatusCard on pop',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );

      final now = DateTime.now();
      final statusStore = BackupStatusStore(
        getSharedPreferences: () async => prefs,
        clock: () => now,
      );
      final saveAdapter = _StubSaveAdapter(
        (fileName, bytes) async =>
            Uri.parse('file:///storage/Documents/BillX/$fileName'),
      );
      final exporter = ExcelBackupExporter(
        getDatabase: () async => db,
        getSharedPreferences: () async => prefs,
        clock: () => now,
        useIsolate: false,
      );
      InjectionContainer.setExcelBackupOverrides(
        exporter: exporter,
        manualSaver: BackupManualSaver(
          adapter: saveAdapter,
          writeDesktopFileIfPath: false,
        ),
        statusStore: statusStore,
        executionMutex: BackupExecutionMutex.inMemory(),
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<DashboardBloc>(
              create: (_) => InjectionContainer.createDashboardBloc(),
            ),
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
            BlocProvider<AiVisionBloc>(
              create: (_) => InjectionContainer.createAiVisionBloc(),
            ),
          ],
          child: const MaterialApp(home: DashboardPage(showHeader: true)),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Excel Backup'));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('backup_actions_save_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('Last saved: Today '), findsOneWidget);
      expect(
        find.text(FirstManualSaveNoticeStore.noticeText),
        findsOneWidget,
      );

      // Pop back to Dashboard -> compact card also reflects today's save via revision
      await tester.tap(find.byTooltip('Back'));
      await tester.pumpAndSettle();

      expect(find.byType(DashboardPage), findsOneWidget);
      expect(find.textContaining('Last saved: Today '), findsOneWidget);
    });

    testWidgets(
        'BackupAndExportPage includes full BackupActions alongside auto-save settings & Restore',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      InjectionContainer.init(isAuthenticated: true);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
            BlocProvider<DashboardBloc>(
              create: (_) => InjectionContainer.createDashboardBloc(),
            ),
            BlocProvider<BillingBloc>(
              create: (_) => InjectionContainer.createBillingBloc(),
            ),
            BlocProvider<QuickBillBloc>(
              create: (_) => InjectionContainer.createQuickBillBloc(),
            ),
            BlocProvider<ProductsBloc>(
              create: (_) => InjectionContainer.createProductsBloc(),
            ),
            BlocProvider<PartiesBloc>(
              create: (_) => InjectionContainer.createPartiesBloc(),
            ),
          ],
          child: const MaterialApp(home: BackupAndExportPage()),
        ),
      );
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      final fullActions = tester.widget<BackupActions>(
        find.byType(BackupActions),
      );
      expect(fullActions.layout, BackupActionsLayout.full);
      expect(find.byKey(const ValueKey('auto_save_daily_switch')), findsOneWidget);
      expect(
        find.byKey(const ValueKey('restore_excel_backup_button')),
        findsOneWidget,
      );
    });

    testWidgets(
        'WelcomePage shows ONLY Restore from backup button and ConfirmLogoutPage has zero backup action buttons',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      InjectionContainer.init(isAuthenticated: false);

      await tester.pumpWidget(const MaterialApp(home: WelcomePage()));
      await tester.pumpAndSettle();

      expect(find.text('Restore from backup'), findsOneWidget);
      expect(find.byType(BackupActions), findsNothing);
      expect(find.text('Save to...'), findsNothing);
      expect(find.byTooltip('Upload to cloud'), findsNothing);

      await tester.pumpWidget(const MaterialApp(home: ConfirmLogoutPage()));
      await tester.pumpAndSettle();

      expect(find.byType(BackupActions), findsNothing);
      expect(find.text('Save to...'), findsNothing);
      expect(find.byTooltip('Upload to cloud'), findsNothing);
      expect(find.text('Restore from backup'), findsNothing);
    });
  });
}
