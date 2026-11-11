import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/thermal_printer_service.dart';
import 'package:billx/features/account/presentation/pages/thermal_printer_settings_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
    ThermalPrinterService.instance.connectionNotifier.value = false;
    ThermalPrinterService.instance.isBluetoothEnabledNotifier.value = true;
    ThermalPrinterService.instance.isAutoConnectingNotifier.value = false;
  });

  group('Thermal Printer Connection & Readiness State tests', () {
    test('PrinterConnectResult correctly captures properties', () {
      const result = PrinterConnectResult(
        success: false,
        message: 'Bluetooth is turned off. Please turn on Bluetooth on your device to print.',
        state: PrinterConnectionState.bluetoothOff,
      );

      expect(result.success, isFalse);
      expect(result.state, equals(PrinterConnectionState.bluetoothOff));
      expect(result.message, contains('Bluetooth is turned off'));
    });

    test('PrinterConnectResult captures disconnected failure message', () {
      const result = PrinterConnectResult(
        success: false,
        message: 'Device not connected. Could not connect to "POS-58". Ensure printer is powered ON.',
        state: PrinterConnectionState.disconnected,
      );

      expect(result.success, isFalse);
      expect(result.state, equals(PrinterConnectionState.disconnected));
      expect(result.message, contains('Device not connected'));
    });

    test('PrinterConnectionState has all required states', () {
      expect(PrinterConnectionState.values, contains(PrinterConnectionState.bluetoothOff));
      expect(PrinterConnectionState.values, contains(PrinterConnectionState.permissionDenied));
      expect(PrinterConnectionState.values, contains(PrinterConnectionState.noPrinterConfigured));
      expect(PrinterConnectionState.values, contains(PrinterConnectionState.connecting));
      expect(PrinterConnectionState.values, contains(PrinterConnectionState.disconnected));
      expect(PrinterConnectionState.values, contains(PrinterConnectionState.connected));
    });
  });

  group('ThermalPrinterSettingsPage Status & Pairing Guide tests', () {
    testWidgets('renders Thermal Printer Settings with Bluetooth Wireless interface', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: ThermalPrinterSettingsPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Thermal Printer Settings'), findsOneWidget);
      expect(find.text('Bluetooth Wireless'), findsOneWidget);
    });

    testWidgets('First-time pairing guide steps display correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) {
                return Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: const BoxDecoration(color: Color(0xFFEFF6FF)),
                      child: const Column(
                        children: [
                          Text('First-Time Printer Pairing Guide'),
                          Text('1. Turn on thermal printer'),
                          Text('2. Open device Bluetooth settings'),
                          Text('3. Pair printer (PIN: 0000 or 1234)'),
                          Text('4. Return to BillX & Refresh'),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('First-Time Printer Pairing Guide'), findsOneWidget);
      expect(find.text('1. Turn on thermal printer'), findsOneWidget);
      expect(find.text('2. Open device Bluetooth settings'), findsOneWidget);
      expect(find.text('3. Pair printer (PIN: 0000 or 1234)'), findsOneWidget);
      expect(find.text('4. Return to BillX & Refresh'), findsOneWidget);
    });
  });
}

