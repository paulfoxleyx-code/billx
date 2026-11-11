import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/thermal_printer_service.dart';
import 'package:billx/features/dashboard/domain/entities/sync_status_info.dart';
import 'package:billx/features/dashboard/presentation/widgets/device_status_card.dart';
import 'package:billx/features/dashboard/presentation/widgets/sync_status_card.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
    ThermalPrinterService.instance.connectionNotifier.value = false;
    ThermalPrinterService.instance.isBluetoothEnabledNotifier.value = true;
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
    testWidgets('renders Synced pill with success style when not pending',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SyncStatusCard(
              syncStatus: SyncStatusInfo(
                offlineQueuedSalesCount: 0,
                isPending: false,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sync status'), findsOneWidget);
      expect(find.text('All sales synced'), findsOneWidget);
      expect(find.text('Synced'), findsOneWidget);
    });

    testWidgets('renders Pending pill when isPending is true',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SyncStatusCard(
              syncStatus: SyncStatusInfo(
                offlineQueuedSalesCount: 3,
                isPending: true,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sync status'), findsOneWidget);
      expect(find.text('3 offline sales queued'), findsOneWidget);
      expect(find.text('Pending'), findsOneWidget);
    });
  });
}
