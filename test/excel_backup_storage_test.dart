import 'dart:io';

import 'package:billx/core/backup/excel/backup_manual_saver.dart';
import 'package:billx/core/backup/excel/backup_retention.dart';
import 'package:billx/core/backup/excel/backup_status.dart';
import 'package:billx/core/backup/excel/backup_storage.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/backup/excel/excel_backup_importer.dart';
import 'package:billx/core/backup/excel/excel_backup_schema.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/models/user_profile_model.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/domain/usecases/save_excel_backup_usecase.dart';
import 'package:billx/features/account/presentation/pages/backup_and_export_page.dart';
import 'package:billx/main.dart';
import 'package:billx_storage/billx_storage.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubSaveFileAdapter implements RawSaveFileAdapter {
  final Uri? Function(String fileName, Uint8List bytes)? onSave;
  int callCount = 0;
  String? lastFileName;
  Uint8List? lastBytes;
  String? lastMimeType;

  _StubSaveFileAdapter(this.onSave);

  @override
  Future<Uri?> saveFile({
    required String fileName,
    required Uint8List bytes,
    required String mimeType,
    required String dialogTitle,
  }) async {
    callCount += 1;
    lastFileName = fileName;
    lastBytes = bytes;
    lastMimeType = mimeType;
    return onSave?.call(fileName, bytes);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late Directory tempDir;

  setUp(() async {
    tempDir = await Directory.systemTemp.createTemp('billx_phase3_');
  });

  tearDown(() async {
    InjectionContainer.setExcelBackupOverrides();
    await InjectionContainer.closeDatabase();
    const channel = MethodChannel(BillxStoragePlatform.channelName);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
    try {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    } catch (_) {}
  });

  group('Phase 3 Storage, Retention & BackupStatus', () {
    test('BackupRetentionManager keeps newest 14 auto-saves and replaces same-day file', () async {
      var now = DateTime(2026, 12, 1, 17, 0);
      final fakeStorage = FakeBackupStorage(
        locationLabel: 'Documents/BillX',
        clock: () => now,
      );
      const retention = BackupRetentionManager();

      // Write 17 distinct days of backups
      for (var day = 1; day <= 17; day++) {
        now = DateTime(2026, 12, day, 17, 0);
        final dd = day.toString().padLeft(2, '0');
        await retention.saveAutoBackupWithRetention(
          storage: fakeStorage,
          fileName: 'BillX_Backup_Store_2026-12-$dd.xlsx',
          bytes: Uint8List.fromList([day]),
          localDate: now,
        );
      }

      var owned = await fakeStorage.listOwned();
      expect(owned, hasLength(14));
      // Days 01, 02, 03 pruned; days 04..17 kept
      expect(
        owned.any((e) => e.name.endsWith('2026-12-03.xlsx')),
        isFalse,
      );
      expect(
        owned.any((e) => e.name.endsWith('2026-12-04.xlsx')),
        isTrue,
      );

      // Second auto-save on day 17 with a slightly changed business slug replaces day 17
      now = DateTime(2026, 12, 17, 21, 30);
      final sameDayReport = await retention.saveAutoBackupWithRetention(
        storage: fakeStorage,
        fileName: 'BillX_Backup_New_Slug_2026-12-17.xlsx',
        bytes: Uint8List.fromList([99, 100]),
        localDate: now,
      );

      expect(sameDayReport.retainedCount, 14);
      owned = await fakeStorage.listOwned();
      expect(owned, hasLength(14));
      expect(
        owned.where((e) => e.name.contains('2026-12-17')).map((e) => e.name),
        ['BillX_Backup_New_Slug_2026-12-17.xlsx'],
      );
    });

    test('failed save leaves existing owned auto-backups intact', () async {
      final fakeStorage = FakeBackupStorage(
        initialEntries: [
          StoredBackupEntry(
            id: 'fake://existing',
            name: 'BillX_Backup_Shop_2026-12-06.xlsx',
            savedAt: DateTime.utc(2026, 12, 6, 17),
          ),
        ],
      );
      fakeStorage.failSaveWith = StateError('Disk full');

      const retention = BackupRetentionManager();
      await expectLater(
        () => retention.saveAutoBackupWithRetention(
          storage: fakeStorage,
          fileName: 'BillX_Backup_Shop_2026-12-07.xlsx',
          bytes: Uint8List.fromList([1, 2, 3]),
          localDate: DateTime(2026, 12, 7),
        ),
        throwsStateError,
      );

      expect(fakeStorage.deletedIds, isEmpty);
      expect(await fakeStorage.listOwned(), hasLength(1));
    });

    test('AndroidAutoBackupStorage skips legacy permission on API 29+ and checks WRITE_EXTERNAL_STORAGE on API <= 28', () async {
      const channel = MethodChannel(BillxStoragePlatform.channelName);
      var sdkInt = 34;
      var hasLegacyPerm = false;
      var requestedPerm = false;
      var grantOnRequest = false;
      final methods = <String>[];

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        methods.add(call.method);
        switch (call.method) {
          case 'getAndroidSdkInt':
            return sdkInt;
          case 'hasLegacyWritePermission':
            return hasLegacyPerm;
          case 'requestLegacyWritePermission':
            requestedPerm = true;
            return grantOnRequest;
          case 'saveAutoBackup':
            return <Object?, Object?>{
              'id': 'content://media/external/file/99',
              'name': call.arguments['fileName'],
              'modifiedAtMillis': 1700000000000,
              'sizeBytes': 3,
              'locationLabel': 'Documents/BillX',
            };
        }
        return null;
      });

      // 1. Android 14 (API 34): zero permission checks/prompts needed
      const android14Storage = AndroidAutoBackupStorage(
        allowInteractivePermissionPrompt: false,
      );
      final qResult = await android14Storage.save(
        'BillX_Backup_Shop_2026-12-07.xlsx',
        Uint8List.fromList([1, 2, 3]),
      );
      expect(qResult.locationLabel, 'Documents/BillX');
      expect(methods, ['getAndroidSdkInt', 'saveAutoBackup']);

      // 2. Android 9 (API 28) headless without permission: fails cleanly
      methods.clear();
      sdkInt = 28;
      hasLegacyPerm = false;
      await expectLater(
        () => android14Storage.save(
          'BillX_Backup_Shop_2026-12-07.xlsx',
          Uint8List.fromList([1, 2, 3]),
        ),
        throwsA(isA<BackupStoragePermissionException>()),
      );
      expect(requestedPerm, isFalse);

      // 3. Android 9 (API 28) interactive prompt granted: succeeds
      grantOnRequest = true;
      const interactiveLegacy = AndroidAutoBackupStorage(
        allowInteractivePermissionPrompt: true,
      );
      final legacyResult = await interactiveLegacy.save(
        'BillX_Backup_Shop_2026-12-07.xlsx',
        Uint8List.fromList([1, 2, 3]),
      );
      expect(requestedPerm, isTrue);
      expect(legacyResult.locationLabel, 'Documents/BillX');
    });

    test('IosDocumentsBackupStorage writes strictly into Documents/BillX Backups and scopes deletes', () async {
      final fakeDocs = Directory('${tempDir.path}${Platform.pathSeparator}ios_docs');
      await fakeDocs.create(recursive: true);
      final outsideFile = File('${fakeDocs.path}${Platform.pathSeparator}important.txt');
      await outsideFile.writeAsString('keep me');

      final iosStorage = IosDocumentsBackupStorage(
        getDocumentsDirectory: () async => fakeDocs,
      );

      final saved = await iosStorage.save(
        'BillX_Backup_Shop_2026-12-07.xlsx',
        Uint8List.fromList([0x50, 0x4B, 1, 2]),
      );
      expect(
        saved.entry.id.contains('BillX Backups'),
        isTrue,
      );
      expect(
        saved.locationLabel,
        contains('BillX Backups'),
      );

      final owned = await iosStorage.listOwned();
      expect(owned.map((e) => e.name), ['BillX_Backup_Shop_2026-12-07.xlsx']);

      // Attempt to delete outside file must be refused cleanly
      await iosStorage.deleteOwned(outsideFile.path);
      expect(await outsideFile.exists(), isTrue);

      await iosStorage.deleteOwned(saved.entry.id);
      expect(await iosStorage.listOwned(), isEmpty);
    });

    test('BackupStatusStore & SaveExcelBackupUseCase record status and isolate manual saves from retention', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('p1'),
          name: drift.Value('Filter Coffee'),
          priceMinor: drift.Value(35000),
        ),
      );
      final prefDs = PreferencesLocalDataSourceImpl(prefs);
      final accountDs = AccountLocalDataSource(
        sharedPreferences: prefs,
        preferencesDataSource: prefDs,
      );
      await accountDs.updateUserProfile(
        const UserProfileModel(
          id: 'u1',
          name: 'Ravi',
          storeName: 'Kaveri Coffee',
          initials: 'RK',
          phoneNumber: '9999999999',
          email: '',
          gstin: '',
          address: '',
          upiId: '',
        ),
      );

      var now = DateTime(2026, 12, 7, 17, 0);
      final exporter = ExcelBackupExporter(
        getDatabase: () async => db,
        getSharedPreferences: () async => prefs,
        getAppVersion: () => '1.0.0+1',
        clock: () => now,
        useIsolate: false,
      );
      final fakeAutoStorage = FakeBackupStorage(
        locationLabel: 'Documents/BillX',
        clock: () => now,
      );
      final manualOutFile = File(
        '${tempDir.path}${Platform.pathSeparator}manual_downloads_copy.xlsx',
      );
      final saveAdapter = _StubSaveFileAdapter(
        (name, bytes) => Uri.file(manualOutFile.path),
      );
      final manualSaver = BackupManualSaver(adapter: saveAdapter);
      final statusStore = BackupStatusStore(
        getSharedPreferences: () async => prefs,
        clock: () => now,
      );

      final useCase = SaveExcelBackupUseCase(
        exporter: exporter,
        manualSaver: manualSaver,
        autoStorageFactory: ({allowInteractivePermissionPrompt = false}) =>
            fakeAutoStorage,
        statusStore: statusStore,
      );

      // Verify device status key excluded from Excel exports
      expect(
        ExcelBackupSchema.forbiddenSecretOrDeviceKeys
            .contains(BackupStatusStore.prefsKey),
        isTrue,
      );

      // 1. Auto-save (daily)
      final autoOutcome = await useCase.runAutoBackup(trigger: BackupTrigger.daily);
      expect(autoOutcome.status.lastTrigger, BackupTrigger.daily);
      expect(autoOutcome.status.lastLocationLabel, 'Documents/BillX');
      expect(autoOutcome.status.lastError, isNull);
      expect(autoOutcome.status.lastSuccessAt, now.toUtc());

      // 2. Manual save ("Save to...") writes file outside auto storage & leaves auto retention untouched
      now = DateTime(2026, 12, 7, 17, 15);
      final manualOutcome = await useCase.saveManual();
      expect(manualOutcome.saved, isTrue);
      expect(await manualOutFile.exists(), isTrue);
      expect(manualOutcome.status.lastTrigger, BackupTrigger.manual);
      expect(
        ExcelBackupImporter.hasZipMagicHeader(await manualOutFile.readAsBytes()),
        isTrue,
      );
      expect(fakeAutoStorage.deletedIds, isEmpty);

      // 3. Subsequent failed logout attempt updates lastError & lastAttemptAt while keeping lastSuccessAt
      final priorSuccessAt = manualOutcome.status.lastSuccessAt;
      now = DateTime(2026, 12, 7, 21, 0);
      fakeAutoStorage.failSaveWith = Exception('Permission revoked');
      await expectLater(
        () => useCase.runAutoBackup(trigger: BackupTrigger.logout),
        throwsException,
      );
      final failedStatus = await statusStore.load();
      expect(failedStatus.lastTrigger, BackupTrigger.logout);
      expect(failedStatus.lastAttemptAt, now.toUtc());
      expect(failedStatus.lastSuccessAt, priorSuccessAt);
      expect(failedStatus.lastError, contains('Permission revoked'));
      expect(failedStatus.lastLocationLabel, 'Documents/BillX');

      // 4. Cancelled manual save must not overwrite error/success status
      fakeAutoStorage.failSaveWith = null;
      final cancelUseCase = SaveExcelBackupUseCase(
        exporter: exporter,
        manualSaver: BackupManualSaver(
          adapter: _StubSaveFileAdapter((_, _) => null),
        ),
        autoStorageFactory: ({allowInteractivePermissionPrompt = false}) =>
            fakeAutoStorage,
        statusStore: statusStore,
      );
      final cancelOutcome = await cancelUseCase.saveManual();
      expect(cancelOutcome.cancelled, isTrue);
      expect((await statusStore.load()).lastTrigger, BackupTrigger.logout);
    });

    testWidgets('BackupAndExportPage Save to button exports xlsx via Save dialog and displays BackupStatus', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      SharedPreferences.setMockInitialValues({'billx_is_authenticated': true});
      final prefs = await SharedPreferences.getInstance();
      final db = AppDatabase(NativeDatabase.memory());

      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('p_ui'),
          name: drift.Value('Cardamom 100g'),
          priceMinor: drift.Value(42000),
        ),
      );
      await PreferencesLocalDataSourceImpl(prefs).savePreferences(
        const OnboardingPreferences(isOnboardingCompleted: true),
      );

      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );

      final outFile = File(
        '${tempDir.path}${Platform.pathSeparator}picked_backup.xlsx',
      );
      final saveAdapter = _StubSaveFileAdapter(
        (fileName, bytes) => Uri.file(outFile.path),
      );
      final exporter = ExcelBackupExporter(
        getDatabase: () async => db,
        getSharedPreferences: () async => prefs,
        clock: () => DateTime(2026, 12, 7, 17, 0),
        useIsolate: false,
      );
      final statusStore = BackupStatusStore(
        getSharedPreferences: () async => prefs,
        clock: () => DateTime(2026, 12, 7, 17, 0),
      );

      InjectionContainer.setExcelBackupOverrides(
        exporter: exporter,
        manualSaver: BackupManualSaver(adapter: saveAdapter),
        statusStore: statusStore,
      );

      await tester.pumpWidget(const BillXApp(home: BackupAndExportPage()));
      await tester.pumpAndSettle();

      final saveBtn = find.byKey(const ValueKey('save_excel_backup_button'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);

      await tester.pump();
      for (var i = 0; i < 15; i++) {
        await tester.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 40)),
        );
        await tester.pump(const Duration(milliseconds: 40));
        if (find.byKey(const ValueKey('excel_backup_status_label')).evaluate().isNotEmpty) {
          break;
        }
      }
      await tester.pumpAndSettle();

      expect(saveAdapter.callCount, 1);
      expect(saveAdapter.lastFileName, endsWith('.xlsx'));
      expect(saveAdapter.lastMimeType, BackupManualSaver.xlsxMimeType);
      expect(outFile.existsSync(), isTrue);
      expect(
        ExcelBackupImporter.hasZipMagicHeader(outFile.readAsBytesSync()),
        isTrue,
      );
      expect(
        find.byKey(const ValueKey('excel_backup_status_label')),
        findsOneWidget,
      );
      final persistedStatus = await statusStore.load();
      expect(persistedStatus.lastTrigger, BackupTrigger.manual);
      expect(persistedStatus.isLastAttemptSuccess, isTrue);
    });
  });
}
