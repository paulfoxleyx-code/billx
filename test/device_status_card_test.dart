import 'package:billx/core/backup/excel/backup_status.dart';
import 'package:billx/core/config/feature_flags.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/thermal_printer_service.dart';
import 'package:billx/features/account/domain/entities/account_plan.dart';
import 'package:billx/features/account/presentation/widgets/backup_actions.dart';
import 'package:billx/features/dashboard/presentation/pages/sync_page.dart';
import 'package:billx/features/dashboard/presentation/widgets/device_status_card.dart';
import 'package:billx/features/dashboard/presentation/widgets/sync_status_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
    ThermalPrinterService.instance.connectionNotifier.value = false;
    ThermalPrinterService.instance.isBluetoothEnabledNotifier.value = true;
  });

  tearDown(() {
    FeatureFlags.resetTestOverrides();
    AccountPlanProvider.resetDebugOverride();
  });

  group('DeviceStatusCard tests', () {
    testWidgets('shows Disconnected / Not Connected when no printer is connected',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DeviceStatusCard(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Device Status'), findsOneWidget);
      expect(find.textContaining('No printer connected'), findsOneWidget);
      expect(find.text('Not Connected'), findsOneWidget);
    });

    testWidgets('shows Bluetooth Off when Bluetooth is turned off',
        (tester) async {
      ThermalPrinterService.instance.isBluetoothEnabledNotifier.value = false;
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DeviceStatusCard(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Device Status'), findsOneWidget);
      expect(find.textContaining('Bluetooth is turned off'), findsOneWidget);
      expect(find.text('Bluetooth Off'), findsOneWidget);
    });

    testWidgets('dynamically reacts to ThermalPrinterService connectionNotifier',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: DeviceStatusCard(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Not Connected'), findsOneWidget);

      // Simulate connection
      ThermalPrinterService.instance.connectionNotifier.value = true;
      await tester.pump();

      expect(find.text('Connected'), findsOneWidget);
      expect(find.textContaining('Thermal POS Printer'), findsOneWidget);

      // Simulate disconnection
      ThermalPrinterService.instance.connectionNotifier.value = false;
      await tester.pump();

      expect(find.text('Not Connected'), findsOneWidget);
      expect(find.textContaining('No printer connected'), findsOneWidget);
    });

    testWidgets('tapping DeviceStatusCard invokes onTap callback',
        (tester) async {
      bool tapped = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DeviceStatusCard(
              onTap: () => tapped = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(DeviceStatusCard));
      await tester.pumpAndSettle();

      expect(tapped, isTrue);
    });
  });

  group('SyncStatusCard tests', () {
    testWidgets('renders Excel Backup compact Not saved yet and action buttons',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SyncStatusCard(
              initialBackupStatus: BackupStatus.empty,
              clock: () => DateTime(2026, 12, 7, 17, 30),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Excel Backup'), findsOneWidget);
      expect(find.text('Not saved yet'), findsOneWidget);
      expect(find.text('All sales synced'), findsNothing);
      final compact = tester.widget<BackupActions>(find.byType(BackupActions));
      expect(compact.layout, BackupActionsLayout.compact);
      expect(find.byTooltip('Save to...'), findsOneWidget);
      expect(find.byTooltip('Upload to cloud'), findsNothing);
    });

    testWidgets('renders Last saved time, Pro cloud icon, and opens SyncPage on card tap',
        (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      FeatureFlags.setTestOverrides(
        isReleaseOverride: false,
        enableCloudUpload: true,
      );
      AccountPlanProvider.setDebugOverride(AccountPlan.pro);
      final now = DateTime(2026, 12, 7, 17, 30);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SyncStatusCard(
              initialBackupStatus: BackupStatus(
                lastSuccessAt: DateTime(2026, 12, 7, 17, 0).toUtc(),
                lastAttemptAt: DateTime(2026, 12, 7, 17, 0).toUtc(),
                lastTrigger: BackupTrigger.daily,
              ),
              clock: () => now,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Last saved: Today 5:00 PM'), findsOneWidget);
      expect(find.byTooltip('Upload to cloud'), findsOneWidget);

      await tester.tap(find.text('Excel Backup'));
      await tester.pumpAndSettle();

      expect(find.byType(SyncPage), findsOneWidget);
    });
  });
}
