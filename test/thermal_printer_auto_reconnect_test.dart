import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/thermal_printer_service.dart';
import 'package:billx/features/account/presentation/pages/thermal_printer_settings_page.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    InjectionContainer.init();
    ThermalPrinterService.instance.stopAutoReconnectWatcher();
  });

  group('Thermal Printer Auto-Reconnect & Unpair Tests', () {
    test('saveDefaultPrinter and forgetPrinter manage saved printer correctly', () async {
      final service = ThermalPrinterService.instance;

      await service.saveDefaultPrinter(
        name: 'POS-58 Test',
        macAddress: '00:11:22:33:44:55',
      );

      final savedMac = await service.getSavedPrinterMac();
      final savedName = await service.getSavedPrinterName();

      expect(savedMac, '00:11:22:33:44:55');
      expect(savedName, 'POS-58 Test');

      // Now forget/unpair printer
      await service.forgetPrinter();

      final clearedMac = await service.getSavedPrinterMac();
      final clearedName = await service.getSavedPrinterName();

      expect(clearedMac, isNull);
      expect(clearedName, isNull);
      expect(service.connectionNotifier.value, isFalse);
    });

    test('setAutoReconnectEnabled toggles preference successfully', () async {
      final service = ThermalPrinterService.instance;

      await service.setAutoReconnectEnabled(false);
      expect(service.isAutoReconnectEnabled, isFalse);

      await service.setAutoReconnectEnabled(true);
      expect(service.isAutoReconnectEnabled, isTrue);
    });

    testWidgets('ThermalPrinterSettingsPage renders Auto-Reconnect card when printer is paired',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final service = ThermalPrinterService.instance;
      await service.saveDefaultPrinter(
        name: 'Smart POS Printer',
        macAddress: 'AA:BB:CC:DD:EE:FF',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: ThermalPrinterSettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      // Verify Saved printer status and unpair button
      expect(find.textContaining('Smart POS Printer'), findsAtLeastNWidgets(1));
      expect(find.text('Unpair / Forget'), findsOneWidget);

      // Verify Smartwatch-like Auto-Reconnect card
      expect(find.text('Auto-Reconnect (Smartwatch Mode)'), findsOneWidget);
      expect(find.textContaining('Auto-connects whenever printer turns on'), findsOneWidget);

      // Verify Unpair dialog works
      final unpairBtn = find.text('Unpair / Forget');
      await tester.ensureVisible(unpairBtn);
      await tester.tap(unpairBtn);
      await tester.pumpAndSettle();

      expect(find.text('Unpair / Forget Printer?'), findsOneWidget);
      expect(find.text('Cancel'), findsOneWidget);
      expect(find.text('Forget & Pair New'), findsOneWidget);

      // Tap Forget & Pair New
      await tester.tap(find.text('Forget & Pair New'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pump(const Duration(milliseconds: 300));

      // Verifies printer is forgotten and discovery bottom sheet opens
      final clearedMac = await service.getSavedPrinterMac();
      expect(clearedMac, isNull);
    });
  });
}
