import 'package:billx/core/backup/excel/backup_mutex.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/network_connectivity.dart';
import 'package:billx/core/services/notifications/app_notification_manager.dart';
import 'package:billx/core/services/notifications/firebase_notification_service.dart';
import 'package:billx/core/services/notifications/local_notification_service.dart';
import 'package:billx/core/theme/app_theme.dart';
import 'package:billx/features/account/domain/repositories/cloud_backup_repository.dart';
import 'package:billx/features/account/domain/usecases/upload_backup_to_cloud_usecase.dart';
import 'package:billx/features/account/presentation/pages/welcome_page.dart';
import 'package:billx/features/dashboard/presentation/pages/main_navigation_shell.dart';
import 'package:billx/features/invoice_preview/data/services/invoice_pdf_service.dart';
import 'package:billx/features/invoice_preview/domain/entities/business_entity.dart';
import 'package:billx/features/invoice_preview/domain/entities/client_address.dart';
import 'package:billx/features/invoice_preview/domain/entities/invoice_detail.dart';
import 'package:billx/features/products/data/datasources/barcode_catalog_datasource.dart';
import 'package:billx/features/products/domain/entities/barcode_lookup_result.dart';
import 'package:billx/main.dart';
import 'package:drift/native.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _SpyLocalNotificationService extends LocalNotificationService {
  int initCalls = 0;

  @override
  Future<void> initialize() async {
    initCalls++;
  }
}

class _SpyCloudBackupRepository implements CloudBackupRepository {
  int uploadCalls = 0;

  @override
  Future<CloudBackupUploadResult> upload(
    Uint8List bytes,
    CloudBackupMeta meta, {
    CloudUploadProgressCallback? onProgress,
    CloudBackupCancellationToken? cancelToken,
  }) async {
    uploadCalls++;
    onProgress?.call(1.0, 'Uploaded');
    return const CloudBackupUploadResult(status: CloudBackupUploadStatus.success);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  tearDown(() {
    NetworkConnectivity.debugCheckOverride = null;
    debugDefaultTargetPlatformOverride = null;
  });

  group('Offline-first launch & on-demand connectivity checks', () {
    test('NetworkConnectivity defaults safely to false in offline test runs',
        () async {
      expect(await NetworkConnectivity.hasInternet(), isFalse);

      NetworkConnectivity.debugCheckOverride = () async => true;
      expect(await NetworkConnectivity.hasInternet(), isTrue);

      NetworkConnectivity.debugCheckOverride = () async => false;
      expect(await NetworkConnectivity.hasInternet(), isFalse);
    });

    testWidgets(
      'App startup and bundled Inter theme render offline with zero connectivity checks',
      (tester) async {
        GoogleFonts.config.allowRuntimeFetching = false;
        var internetChecks = 0;
        NetworkConnectivity.debugCheckOverride = () async {
          internetChecks++;
          return false;
        };

        InjectionContainer.init(isAuthenticated: false);
        await tester.binding.setSurfaceSize(const Size(390, 844));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        expect(AppTheme.lightTheme.textTheme.bodyMedium?.fontFamily, 'Inter');

        await tester.pumpWidget(const BillXApp(isAuthenticated: false));
        await tester.pumpAndSettle();

        expect(find.byType(WelcomePage), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(internetChecks, 0);

        InjectionContainer.init(isAuthenticated: true);
        await tester.pumpWidget(const BillXApp(isAuthenticated: true));
        await tester.pumpAndSettle();

        expect(find.byType(MainNavigationShell), findsOneWidget);
        expect(find.text('Add Products'), findsOneWidget);
        expect(tester.takeException(), isNull);
        expect(internetChecks, 0);
      },
    );

    test(
      'Local notifications initialize offline without checking internet; Firebase push skips when offline',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        var internetChecks = 0;
        var firebaseInitCalls = 0;

        final local = _SpyLocalNotificationService();
        final firebase = FirebaseNotificationService(
          local,
          internetChecker: () async {
            internetChecks++;
            return false;
          },
          ensureFirebaseInitialized: () async {
            firebaseInitCalls++;
            return false;
          },
        );
        final manager = AppNotificationManager(
          localService: local,
          firebaseService: firebase,
        );

        await manager.initializeLocal();
        expect(local.initCalls, 1);
        expect(internetChecks, 0);
        expect(firebaseInitCalls, 0);

        await firebase.initialize();
        expect(internetChecks, 1);
        expect(firebaseInitCalls, 0);
        expect(firebase.isInitialized, isFalse);

        final subOk = await manager.subscribeToAdminTopic('admin_notifications');
        final unsubOk =
            await manager.unsubscribeFromAdminTopic('admin_notifications');
        expect(subOk, isFalse);
        expect(unsubOk, isFalse);
        expect(internetChecks, 3);
        expect(firebaseInitCalls, 0);
      },
    );

    test(
      'BarcodeCatalogDataSource resolves learned & internal barcodes offline without checking internet, checks internet only for unknown GTINs',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final prefs = await SharedPreferences.getInstance();
        var internetChecks = 0;

        final ds = BarcodeCatalogDataSource(
          sharedPreferences: prefs,
          internetChecker: () async {
            internetChecks++;
            return false;
          },
        );

        await ds.learnBarcode(
          const BarcodeCatalogEntry(
            barcode: '8901234567890',
            productName: 'Rose Serum 30ml',
            unit: 'piece',
          ),
        );

        final learned = await ds.lookupBarcode('8901234567890');
        expect(learned?.source, BarcodeLookupSource.learnedHistory);
        expect(internetChecks, 0);

        final internalMiss = await ds.lookupBarcode('2000000000015');
        expect(internalMiss, isNull);
        expect(internetChecks, 0);

        final unknownGtin = await ds.lookupBarcode('4006381333931');
        expect(unknownGtin, isNull);
        expect(internetChecks, 1);
      },
    );

    test(
      'UploadBackupToCloudUseCase checks internet on demand before invoking cloud repository',
      () async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final db = AppDatabase(NativeDatabase.memory());
        addTearDown(db.close);

        final exporter = ExcelBackupExporter(
          getDatabase: () async => db,
          clock: () => DateTime(2026, 12, 31, 16, 0),
          useIsolate: false,
        );
        final spyRepo = _SpyCloudBackupRepository();

        var checks = 0;
        var simulatedOnline = false;
        final useCase = UploadBackupToCloudUseCase(
          exporter: exporter,
          repository: spyRepo,
          mutex: BackupExecutionMutex.inMemory(),
          checkInternetConnection: () async {
            checks++;
            return simulatedOnline;
          },
        );

        final offlineOutcome = await useCase();
        expect(checks, 1);
        expect(spyRepo.uploadCalls, 0);
        expect(offlineOutcome.isSuccess, isFalse);
        expect(offlineOutcome.uploadResult?.status, CloudBackupUploadStatus.offline);
        expect(
          offlineOutcome.userMessage(),
          'No internet connection. Try again when online.',
        );

        simulatedOnline = true;
        final onlineOutcome = await useCase();
        expect(checks, 2);
        expect(spyRepo.uploadCalls, 1);
        expect(onlineOutcome.isSuccess, isTrue);
      },
    );

    test(
      'InvoicePdfService web WhatsApp text sender checks internet on demand and aborts offline',
      () async {
        var checks = 0;
        NetworkConnectivity.debugCheckOverride = () async {
          checks++;
          return false;
        };

        final invoice = InvoiceDetail(
          invoiceNumber: 'INV-OFL-1',
          issuer: const BusinessEntity(name: 'Shop', initials: 'SH', gstin: ''),
          client: ClientAddress(
            clientName: 'Walk-in',
            address: 'Counter',
            invoiceDate: DateTime(2026, 12, 31),
          ),
          items: const [],
          subtotal: 100,
          discount: 0,
          gstPercentage: 0,
          gstAmount: 0,
          total: 100,
          isPaid: true,
          paymentMethod: 'Cash',
          paymentDate: DateTime(2026, 12, 31),
          note: '',
        );

        final ok = await InvoicePdfService.sendWhatsAppTextMessage(
          invoice: invoice,
          layout: 'Classic',
        );
        expect(ok, isFalse);
        expect(checks, 1);
      },
    );
  });
}
