import 'dart:convert';
import 'dart:io';

import 'package:billx/core/backup/excel/backup_file_picker.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/backup/excel/excel_backup_importer.dart';
import 'package:billx/core/backup/excel/ooxml_workbook.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/models/user_profile_model.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/pages/backup_and_export_page.dart';
import 'package:billx/features/account/presentation/pages/business_tax_location_page.dart';
import 'package:billx/features/account/presentation/pages/sign_in_page.dart';
import 'package:billx/features/account/presentation/pages/welcome_page.dart';
import 'package:billx/features/account/presentation/utils/onboarding_navigator.dart';
import 'package:billx/features/dashboard/presentation/pages/main_navigation_shell.dart';
import 'package:billx/main.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubPickerAdapter implements RawFilePickerAdapter {
  final PickedBackupFile? Function(FileType type)? onPick;
  final List<FileType> pickedTypes = [];

  _StubPickerAdapter(this.onPick);

  @override
  Future<PickedBackupFile?> pick({
    required FileType type,
    List<String>? allowedExtensions,
    required String dialogTitle,
  }) async {
    pickedTypes.add(type);
    return onPick?.call(type);
  }
}

Future<void> _pumpThroughRealIo(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 20; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 50)),
    );
    await tester.pump(const Duration(milliseconds: 50));
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty && i >= 3) {
      break;
    }
  }
  await tester.pump(const Duration(milliseconds: 350));
  await tester.pump(const Duration(milliseconds: 350));
}

Future<Uint8List> _buildBackupBytes({
  required bool completedProfile,
  OnboardingStep step = OnboardingStep.completed,
}) async {
  SharedPreferences.setMockInitialValues({});
  final srcPrefs = await SharedPreferences.getInstance();
  final srcDb = AppDatabase(NativeDatabase.memory());
  try {
    final prefDs = PreferencesLocalDataSourceImpl(srcPrefs);
    final accountDs = AccountLocalDataSource(
      sharedPreferences: srcPrefs,
      preferencesDataSource: prefDs,
    );

    await accountDs.updateUserProfile(
      UserProfileModel(
        id: 'usr_src',
        name: completedProfile ? 'Asha Nair' : '',
        storeName: completedProfile ? 'Malabar Traders' : '',
        initials: completedProfile ? 'AN' : '',
        phoneNumber: completedProfile ? '00919876543210' : '',
        email: 'asha@malabar.in',
        gstin: '32AABCM1234F1Z9',
        address: 'Kochi',
        upiId: '',
      ),
    );
    await prefDs.savePreferences(
      OnboardingPreferences(
        businessType: BusinessType.both,
        businessCategory: 'Grocery',
        isOnboardingCompleted: completedProfile,
        country: 'India',
        state: 'Kerala',
      ),
    );
    await prefDs.setOnboardingStep(step, allowDowngrade: true);

    await srcDb.insertProduct(
      const ProductsCompanion(
        id: drift.Value('src-prod-1'),
        uuid: drift.Value('11111111-1111-4111-8111-111111111111'),
        name: drift.Value('Basmati Rice'),
        priceMinor: drift.Value(24050),
        unit: drift.Value('kg'),
        stockQuantity: drift.Value(12),
        category: drift.Value('Grains'),
      ),
    );

    final exporter = ExcelBackupExporter(
      getDatabase: () async => srcDb,
      getSharedPreferences: () async => srcPrefs,
      getAppVersion: () => '1.0.0+1',
      clock: () => DateTime(2026, 12, 7, 17, 0),
      useIsolate: false,
    );
    return (await exporter.exportBytes()).bytes;
  } finally {
    await srcDb.close();
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  const secureStorageChannel = MethodChannel(
    'plugins.it_nomads.com/flutter_secure_storage',
  );

  setUp(() async {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, (_) async => null);
    tempDir = await Directory.systemTemp.createTemp('billx_excel_route_');
  });

  tearDown(() async {
    InjectionContainer.setExcelBackupOverrides();
    await InjectionContainer.closeDatabase();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(secureStorageChannel, null);
    try {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  testWidgets(
    'WelcomePage Restore from backup on fresh install skips confirmation, goes to SignIn, and sign-in with different phone lands in MainNavigationShell without wiping data',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final backupBytes = await _buildBackupBytes(completedProfile: true);

      SharedPreferences.setMockInitialValues({
        'billx_is_authenticated': false,
      });
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());

      InjectionContainer.initProduction(
        isAuthenticated: false,
        sharedPreferences: dstPrefs,
        db: dstDb,
      );

      final adapter = _StubPickerAdapter(
        (_) => PickedBackupFile(
          fileName: 'BillX_Backup_Malabar_2026-12-07.xlsx',
          bytes: backupBytes,
        ),
      );
      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        getBackupsDirectory: () async =>
            Directory('${tempDir.path}${Platform.pathSeparator}w_b'),
        getLogosDirectory: () async =>
            Directory('${tempDir.path}${Platform.pathSeparator}w_l'),
        useIsolate: false,
      );
      InjectionContainer.setExcelBackupOverrides(
        importer: importer,
        filePicker: BackupFilePickerService(adapter: adapter),
      );

      await tester.pumpWidget(const BillXApp());
      await _pumpThroughRealIo(tester);

      expect(find.byType(WelcomePage), findsOneWidget);
      final restoreBtn = find.byKey(const ValueKey('welcome_restore_backup_button'));
      expect(restoreBtn, findsOneWidget);

      await tester.tap(restoreBtn);
      await _pumpThroughRealIo(tester);

      // Fresh install had empty DB -> NO destructive confirmation dialog shown.
      expect(find.byKey(const ValueKey('excel_restore_confirm_dialog')), findsNothing);

      // Navigated to SignInPage cleanly so restored user signs in without hitting onboarding later.
      expect(find.byType(SignInPage), findsOneWidget);
      expect(
        (await dstDb.getAllProducts()).map((e) => e.name),
        ['Basmati Rice'],
      );
      expect(
        (await InjectionContainer.getOnboardingPreferencesUseCase())
            .isOnboardingCompleted,
        isTrue,
      );

      // Sign in with a DIFFERENT/new phone number (`+919000012345` vs backup `00919876543210`)
      // must NOT wipe the freshly restored database or push user into onboarding!
      final BuildContext signInContext = tester.element(find.byType(SignInPage));
      final postOtpScreen = await OnboardingNavigator.completeAuthenticatedSignIn(
        context: signInContext,
        verifiedPhoneNumber: '+919000012345',
        selectedCountry: 'India',
      );

      expect(postOtpScreen, isA<MainNavigationShell>());
      expect(
        (await dstDb.getAllProducts()).map((e) => e.name),
        ['Basmati Rice'],
      );

      // Cold restart with stored auth + onboarding state resolves to MainNavigationShell too.
      await tester.pumpWidget(BillXApp(key: UniqueKey()));
      await _pumpThroughRealIo(tester);
      expect(find.byType(MainNavigationShell), findsOneWidget);
    },
  );

  testWidgets(
    'BackupAndExportPage Restore with existing data prompts confirmation, saves pre-restore snapshot, and routes to MainNavigationShell',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final backupBytes = await _buildBackupBytes(completedProfile: true);

      SharedPreferences.setMockInitialValues({
        'billx_is_authenticated': true,
      });
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());

      await dstDb.insertProduct(
        const ProductsCompanion(
          id: drift.Value('local-old'),
          name: drift.Value('Old Local Item'),
          priceMinor: drift.Value(5000),
        ),
      );
      await PreferencesLocalDataSourceImpl(dstPrefs).savePreferences(
        const OnboardingPreferences(isOnboardingCompleted: true),
      );

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: dstPrefs,
        db: dstDb,
      );

      final backupsDir =
          Directory('${tempDir.path}${Platform.pathSeparator}b_backups');
      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        getBackupsDirectory: () async => backupsDir,
        getLogosDirectory: () async =>
            Directory('${tempDir.path}${Platform.pathSeparator}b_logos'),
        useIsolate: false,
      );
      final adapter = _StubPickerAdapter(
        (_) => PickedBackupFile(
          fileName: 'BillX_Backup_Malabar_2026-12-07.xlsx',
          bytes: backupBytes,
        ),
      );
      InjectionContainer.setExcelBackupOverrides(
        importer: importer,
        filePicker: BackupFilePickerService(adapter: adapter),
      );

      await tester.pumpWidget(const BillXApp(home: BackupAndExportPage()));
      await tester.pumpAndSettle();

      final restoreBtn = find.byKey(const ValueKey('restore_excel_backup_button'));
      await tester.ensureVisible(restoreBtn);
      await tester.tap(restoreBtn);
      await tester.pumpAndSettle();

      // Existing data present -> destructive confirmation required.
      expect(
        find.byKey(const ValueKey('excel_restore_confirm_dialog')),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancel'));
      await tester.pumpAndSettle();
      expect(
        (await dstDb.getAllProducts()).map((e) => e.name),
        ['Old Local Item'],
      );

      // Re-pick & confirm
      await tester.tap(restoreBtn);
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const ValueKey('confirm_excel_restore_button')),
      );
      await _pumpThroughRealIo(tester);

      // Old item replaced, pre-restore snapshot written, navigated to Home shell
      expect(
        (await dstDb.getAllProducts()).map((e) => e.name),
        ['Basmati Rice'],
      );
      expect(backupsDir.existsSync(), isTrue);
      final snapFiles = backupsDir
          .listSync()
          .whereType<File>()
          .where((f) => f.path.endsWith('.xlsx'))
          .toList();
      expect(snapFiles, hasLength(1));
      final snapParsed = OoxmlWorkbookReader.read(snapFiles.single.readAsBytesSync());
      expect(
        snapParsed['Products']!.rows.any((r) => r.contains('Old Local Item')),
        isTrue,
      );
      expect(find.byType(MainNavigationShell), findsOneWidget);
    },
  );

  testWidgets(
    'BackupAndExportPage Restore routes to saved incomplete OnboardingStep and browse-all button uses FileType.any',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final incompleteBytes = await _buildBackupBytes(
        completedProfile: false,
        step: OnboardingStep.locationTax,
      );

      SharedPreferences.setMockInitialValues({
        'billx_is_authenticated': true,
      });
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: dstPrefs,
        db: dstDb,
      );

      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        getBackupsDirectory: () async =>
            Directory('${tempDir.path}${Platform.pathSeparator}inc_b'),
        getLogosDirectory: () async =>
            Directory('${tempDir.path}${Platform.pathSeparator}inc_l'),
        useIsolate: false,
      );
      final adapter = _StubPickerAdapter(
        (_) => PickedBackupFile(
          fileName: 'incomplete_backup.xlsx',
          bytes: incompleteBytes,
        ),
      );
      InjectionContainer.setExcelBackupOverrides(
        importer: importer,
        filePicker: BackupFilePickerService(adapter: adapter),
      );

      await tester.pumpWidget(const BillXApp(home: BackupAndExportPage()));
      await tester.pumpAndSettle();

      final browseAllBtn =
          find.byKey(const ValueKey('restore_excel_browse_all_button'));
      await tester.ensureVisible(browseAllBtn);
      await tester.tap(browseAllBtn);
      await _pumpThroughRealIo(tester);

      // Verify FileType.any was used for OEM greyed-out fallback
      expect(adapter.pickedTypes, [FileType.any]);

      // Existing backup has 1 product (Wait: empty DB -> skips confirm dialog!)
      expect(find.byType(BusinessTaxLocationPage), findsOneWidget);
    },
  );

  testWidgets(
    'WelcomePage shows error dialog cleanly when invalid file is selected',
    (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({
        'billx_is_authenticated': false,
      });
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());

      InjectionContainer.initProduction(
        isAuthenticated: false,
        sharedPreferences: dstPrefs,
        db: dstDb,
      );

      final adapter = _StubPickerAdapter(
        (_) => PickedBackupFile(
          fileName: 'corrupt.xlsx',
          bytes: Uint8List.fromList(utf8.encode('not-a-zip')),
        ),
      );
      InjectionContainer.setExcelBackupOverrides(
        importer: ExcelBackupImporter(
          getDatabase: () async => dstDb,
          getSharedPreferences: () async => dstPrefs,
          useIsolate: false,
        ),
        filePicker: BackupFilePickerService(adapter: adapter),
      );

      await tester.pumpWidget(const BillXApp(home: WelcomePage()));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('welcome_restore_backup_button')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('excel_restore_error_dialog')), findsOneWidget);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);
    },
  );
}
