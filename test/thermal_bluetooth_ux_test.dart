import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/thermal_printer_service.dart';
import 'package:billx/core/widgets/thermal_printer_connect_sheet.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/pages/thermal_printer_settings_page.dart';
import 'package:billx/features/quick_bill/domain/entities/bill_product_item.dart';
import 'package:billx/features/quick_bill/domain/entities/customer_selection.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_draft.dart';
import 'package:billx/features/quick_bill/presentation/pages/payment_collected_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const printChannel = MethodChannel('groons.web.app/print');

  final sampleDraft = QuickBillDraft(
    invoiceNumber: 'INV-2026-901',
    date: DateTime(2026, 12, 7, 14, 15),
    customer: const CustomerSelection(
      id: 'walkin',
      name: 'Walk-in Customer',
      description: 'Counter customer',
    ),
    paymentMethod: PaymentMethodType.cash,
    products: const [
      BillProductItem(
        id: 'p1',
        name: 'Tata Tea Gold',
        quantity: 2,
        unitPrice: 150.0,
      ),
    ],
  );

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    InjectionContainer.init();
    ThermalPrinterService.resetTestOverrides();
    ThermalPrinterService.instance.stopAutoReconnectWatcher();
    ThermalPrinterService.instance.isBluetoothEnabledNotifier.value = true;
    ThermalPrinterService.instance.isPermissionGrantedNotifier.value = true;
    ThermalPrinterService.instance.connectionNotifier.value = false;
  });

  tearDown(() async {
    ThermalPrinterService.instance.stopAutoReconnectWatcher();
    await ThermalPrinterService.instance.clearDefaultPrinter();
    ThermalPrinterService.resetTestOverrides();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(printChannel, null);
  });

  group('ThermalPrinterService Bluetooth Enable & Guide Controls', () {
    test('requestEnableBluetooth respects permissions and updates state',
        () async {
      ThermalPrinterService.debugPlatformOverride = TargetPlatform.android;
      var granted = false;
      ThermalPrinterService.debugPermissionStatusOverride = () async => granted;
      ThermalPrinterService.debugPermissionRequestOverride = () async => false;

      var nativeCalled = false;
      ThermalPrinterService.debugRequestEnableBluetoothOverride = () async {
        nativeCalled = true;
        return true;
      };

      expect(
        await ThermalPrinterService.instance.requestEnableBluetooth(),
        isFalse,
      );
      expect(nativeCalled, isFalse);

      ThermalPrinterService.debugPermissionRequestOverride = () async {
        granted = true;
        return true;
      };

      expect(
        await ThermalPrinterService.instance.requestEnableBluetooth(),
        isTrue,
      );
      expect(nativeCalled, isTrue);
      expect(
        ThermalPrinterService.instance.isBluetoothEnabledNotifier.value,
        isTrue,
      );
    });

    test('first-time printer guide state persists in SharedPreferences',
        () async {
      expect(
        await ThermalPrinterService.instance.hasSeenFirstTimeGuide(),
        isFalse,
      );
      await ThermalPrinterService.instance.markFirstTimeGuideSeen();
      expect(
        await ThermalPrinterService.instance.hasSeenFirstTimeGuide(),
        isTrue,
      );
    });

    test('openBluetoothSettings returns false cleanly on unsupported platforms',
        () async {
      ThermalPrinterService.debugPlatformOverride = TargetPlatform.windows;
      expect(
        await ThermalPrinterService.instance.openBluetoothSettings(),
        isFalse,
      );
    });

    test(
        'generateInvoiceReceiptBytes transliterates Rupee symbol and produces printable bytes',
        () async {
      final bytes =
          await ThermalPrinterService.instance.generateInvoiceReceiptBytes(
        storeName: 'BillX Store ₹',
        gstin: '27AAAAA0000A1Z5',
        invoiceNo: 'INV-101',
        date: '07-12-2026 14:30',
        customerName: 'Aarav — Walk-in',
        items: const [
          ThermalReceiptItem(
            name: 'Basmati Rice ₹',
            quantity: 2,
            rate: 120.0,
            total: 240.0,
          ),
        ],
        subtotal: 240.0,
        taxAmount: 12.0,
        grandTotal: 252.0,
        upiId: 'store@okicici',
        receiptFooter: 'Thanks — Visit Again!',
      );

      expect(bytes, isNotEmpty);
      final asciiOutput = String.fromCharCodes(
        bytes.where((b) => b >= 0x20 && b <= 0x7E),
      );
      expect(asciiOutput, contains('Rs. 240'));
      expect(asciiOutput, contains('Rs. 252'));
    });
  });

  group('Animated ThermalPrinterConnectSheet UX', () {
    testWidgets(
        'shows Bluetooth Off prompt with in-app Turn On Bluetooth button and transitions to ON with App Support and First-Time Guide',
        (tester) async {
      ThermalPrinterService.debugPlatformOverride = TargetPlatform.android;
      ThermalPrinterService.debugPermissionStatusOverride = () async => true;

      var bluetoothOn = false;
      ThermalPrinterService.debugBluetoothEnabledOverride =
          () async => bluetoothOn;
      ThermalPrinterService.debugRequestEnableBluetoothOverride = () async {
        bluetoothOn = true;
        return true;
      };
      ThermalPrinterService.debugPairedPrintersOverride = () async => [
            BluetoothInfo(name: 'POS-58 Thermal', macAdress: '11:22:33:44:55:66'),
          ];

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showThermalPrinterConnectSheet(
                    context,
                    onPrintNow: () async => true,
                    onPreviewReceipt: () {},
                  ),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      // Bluetooth OFF message + Turn On Bluetooth CTA + App Support
      expect(find.text('Bluetooth is Turned Off'), findsOneWidget);
      expect(find.byKey(const ValueKey('bt_sheet_turn_on_btn')), findsOneWidget);
      expect(find.text('App Support'), findsOneWidget);
      expect(find.text('Android · Classic (SPP) & BLE Supported'), findsOneWidget);

      // Tap Turn On Bluetooth inside the sheet
      await tester.tap(find.byKey(const ValueKey('bt_sheet_turn_on_btn')));
      await tester.pumpAndSettle();

      // Now Bluetooth is ON: shows No Thermal Printer Connected + First-Time Guide + Paired Printer list
      expect(find.text('No Thermal Printer Connected'), findsOneWidget);
      expect(find.text('First-Time Printer Pairing Guide'), findsOneWidget);
      expect(find.text('Turn on thermal printer'), findsOneWidget);
      expect(find.text('POS-58 Thermal'), findsOneWidget);
      expect(find.text('Connect & Print'), findsOneWidget);
    });

    testWidgets(
        'displays iOS BLE-only app support notice when running on iOS target',
        (tester) async {
      ThermalPrinterService.debugPlatformOverride = TargetPlatform.iOS;
      ThermalPrinterService.debugPermissionStatusOverride = () async => true;
      ThermalPrinterService.debugBluetoothEnabledOverride = () async => true;
      ThermalPrinterService.debugPairedPrintersOverride = () async => [];

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showThermalPrinterConnectSheet(context),
                  child: const Text('Open iOS Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open iOS Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('iOS · Bluetooth LE (BLE) Only'), findsOneWidget);
      expect(find.text('No Paired Thermal Printers Found'), findsOneWidget);
      expect(find.text('First-Time Printer Pairing Guide'), findsOneWidget);

      // Mark guide as seen collapses guide and saves preference
      await tester.ensureVisible(find.byKey(const ValueKey('bt_guide_got_it_btn')));
      await tester.tap(find.byKey(const ValueKey('bt_guide_got_it_btn')));
      await tester.pumpAndSettle();

      expect(
        await ThermalPrinterService.instance.hasSeenFirstTimeGuide(),
        isTrue,
      );
    });
  });

  group('Quick Bill PaymentCollectedPage & Settings Bluetooth Integration', () {
    testWidgets(
        'PaymentCollectedPage opens Turn On Bluetooth sheet when BT is off, then connects & prints receipt',
        (tester) async {
      ThermalPrinterService.debugPlatformOverride = TargetPlatform.android;
      ThermalPrinterService.debugPermissionStatusOverride = () async => true;

      var bluetoothOn = false;
      var connected = false;
      final printedCalls = <String>[];

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(printChannel, (call) async {
        if (call.method == 'connectionstatus') return connected;
        if (call.method == 'writebytes') {
          printedCalls.add('writebytes');
          return true;
        }
        return true;
      });

      ThermalPrinterService.debugBluetoothEnabledOverride =
          () async => bluetoothOn;
      ThermalPrinterService.debugRequestEnableBluetoothOverride = () async {
        bluetoothOn = true;
        return true;
      };
      ThermalPrinterService.debugConnectionStatusOverride = () async => connected;
      ThermalPrinterService.debugWriteBytesOverride = (bytes) async {
        printedCalls.add('writebytes');
        return true;
      };
      ThermalPrinterService.debugPairedPrintersOverride = () async => [
            BluetoothInfo(name: 'RPP02N Printer', macAdress: 'AA:BB:CC:11:22:33'),
          ];
      ThermalPrinterService.debugConnectOverride = (mac, {name}) async {
        connected = true;
        return true;
      };

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentCollectedPage(
            draft: sampleDraft,
            billingType: BillingType.thermal,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final printBtn = find.text('Print Thermal Receipt');
      await tester.ensureVisible(printBtn);
      await tester.tap(printBtn);
      await tester.pumpAndSettle();

      // Sheet appears instead of passive preview fallback when Bluetooth is OFF
      expect(find.text('Turn On Bluetooth to Print'), findsOneWidget);
      expect(find.text('Bluetooth is Turned Off'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('bt_sheet_turn_on_btn')));
      await tester.pumpAndSettle();

      // Paired printer is listed with Connect & Print
      expect(find.text('RPP02N Printer'), findsOneWidget);
      final connectPrintBtn =
          find.byKey(const ValueKey('bt_connect_device_AA:BB:CC:11:22:33'));
      await tester.ensureVisible(connectPrintBtn);
      await tester.tap(connectPrintBtn);
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 50)),
      );
      await tester.pumpAndSettle();

      expect(printedCalls, contains('writebytes'));
      expect(
        find.text('Thermal receipt printed successfully!'),
        findsOneWidget,
      );

      ThermalPrinterService.instance.stopAutoReconnectWatcher();
    });

    testWidgets(
        'PaymentCollectedPage shows No Thermal Printer Connected when BT is ON without device and lets user preview receipt',
        (tester) async {
      ThermalPrinterService.debugPlatformOverride = TargetPlatform.android;
      ThermalPrinterService.debugPermissionStatusOverride = () async => true;
      ThermalPrinterService.debugBluetoothEnabledOverride = () async => true;
      ThermalPrinterService.debugPairedPrintersOverride = () async => [];

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(printChannel, (call) async {
        if (call.method == 'connectionstatus') return false;
        return true;
      });

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        MaterialApp(
          home: PaymentCollectedPage(
            draft: sampleDraft,
            billingType: BillingType.thermal,
          ),
        ),
      );
      await tester.pumpAndSettle();

      final printBtn = find.text('Print Thermal Receipt');
      await tester.ensureVisible(printBtn);
      await tester.tap(printBtn);
      await tester.pumpAndSettle();

      expect(find.text('No Thermal Printer Connected'), findsOneWidget);
      expect(find.text('Preview Receipt'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('bt_sheet_preview_instead_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Thermal Receipt Preview'), findsOneWidget);
    });

    testWidgets(
        'ThermalPrinterSettingsPage renders Turn On Bluetooth, App Support, and First-Time Pairing Guide in-app',
        (tester) async {
      ThermalPrinterService.debugPlatformOverride = TargetPlatform.android;
      ThermalPrinterService.debugPermissionStatusOverride = () async => true;

      var bluetoothOn = false;
      ThermalPrinterService.debugBluetoothEnabledOverride =
          () async => bluetoothOn;
      ThermalPrinterService.debugRequestEnableBluetoothOverride = () async {
        bluetoothOn = true;
        return true;
      };
      ThermalPrinterService.debugPairedPrintersOverride = () async => [];

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: ThermalPrinterSettingsPage(),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Bluetooth is Turned Off'), findsOneWidget);
      expect(find.byKey(const ValueKey('settings_turn_on_bt_btn')), findsOneWidget);
      expect(find.text('App Support'), findsOneWidget);
      expect(find.text('First-Time Printer Pairing Guide'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const ValueKey('settings_turn_on_bt_btn')),
      );
      await tester.tap(find.byKey(const ValueKey('settings_turn_on_bt_btn')));
      await tester.pumpAndSettle();

      expect(find.text('No Printer Paired'), findsOneWidget);

      // Tapping bottom Test Print opens Setup & Test Print modal instead of fake SnackBar
      final bottomTestPrint = find.text('Test Print').last;
      await tester.ensureVisible(bottomTestPrint);
      await tester.tap(bottomTestPrint);
      await tester.pumpAndSettle();

      expect(find.text('Setup & Test Print'), findsOneWidget);
      expect(find.text('No Thermal Printer Connected'), findsOneWidget);
    });
  });
}
