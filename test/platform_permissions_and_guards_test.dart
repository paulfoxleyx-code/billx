import 'dart:convert';
import 'dart:io';

import 'package:billx/core/services/app_permission_service.dart';
import 'package:billx/core/services/notifications/firebase_notification_service.dart';
import 'package:billx/core/services/notifications/local_notification_service.dart';
import 'package:billx/core/services/thermal_printer_service.dart';
import 'package:billx/firebase_options.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  tearDown(() {
    ThermalPrinterService.debugPlatformOverride = null;
    ThermalPrinterService.debugIsWebOverride = null;
    debugDefaultTargetPlatformOverride = null;
  });

  group('Phase 6.3 Android Permissions & Photo Picker', () {
    test('AndroidManifest removes storage/media/boot and caps legacy BT at SDK 30',
        () {
      final xmlText =
          File('android/app/src/main/AndroidManifest.xml').readAsStringSync();
      final permissionTags = RegExp(r'<uses-permission\b[^>]*/>')
          .allMatches(xmlText)
          .map((m) => m.group(0)!)
          .toList();

      String? attr(String tag, String name) {
        final match = RegExp('$name="([^"]*)"').firstMatch(tag);
        return match?.group(1);
      }

      final permissions = permissionTags
          .map(
            (tag) => (
              name: attr(tag, 'android:name'),
              maxSdk: attr(tag, 'android:maxSdkVersion'),
            ),
          )
          .toList();

      final names = permissions.map((p) => p.name).toSet();
      expect(names.contains('android.permission.READ_MEDIA_IMAGES'), isFalse);
      expect(
          names.contains('android.permission.READ_EXTERNAL_STORAGE'), isFalse);
      expect(
          names.contains('android.permission.WRITE_EXTERNAL_STORAGE'), isFalse);
      expect(
          names.contains('android.permission.RECEIVE_BOOT_COMPLETED'), isFalse);
      expect(names.contains('android.permission.CAMERA'), isTrue);
      expect(names.contains('android.permission.BLUETOOTH_SCAN'), isTrue);
      expect(names.contains('android.permission.BLUETOOTH_CONNECT'), isTrue);

      final bt = permissions
          .firstWhere((p) => p.name == 'android.permission.BLUETOOTH');
      final btAdmin = permissions
          .firstWhere((p) => p.name == 'android.permission.BLUETOOTH_ADMIN');
      expect(bt.maxSdk, '30');
      expect(btAdmin.maxSdk, '30');
    });

    testWidgets(
        'AppPermissionService.requestPhotosPermission returns true without prompting',
        (tester) async {
      late bool allowed;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              return ElevatedButton(
                onPressed: () async {
                  allowed =
                      await AppPermissionService.requestPhotosPermission(context);
                },
                child: const Text('Pick'),
              );
            },
          ),
        ),
      );
      await tester.tap(find.text('Pick'));
      await tester.pump();
      expect(allowed, isTrue);
    });
  });

  group('Phase 6.4 iOS BLE-only Printer Handling & Guards', () {
    test('reports BLE-only mode and clear message on iOS', () {
      ThermalPrinterService.debugPlatformOverride = TargetPlatform.iOS;
      final svc = ThermalPrinterService.instance;
      expect(svc.isPlatformSupported, isTrue);
      expect(svc.isIosBleOnly, isTrue);
      expect(svc.discoveryModeLabel, 'Bluetooth Low Energy (BLE) Only');
      expect(svc.discoveryHelpMessage, contains('Bluetooth Low Energy (BLE)'));
      expect(svc.discoveryHelpMessage, contains('SPP/RFCOMM'));
    });

    test('non-mobile desktop targets return safe no-ops without crashing',
        () async {
      ThermalPrinterService.debugPlatformOverride = TargetPlatform.windows;
      final svc = ThermalPrinterService.instance;
      expect(svc.isPlatformSupported, isFalse);
      expect(svc.isIosBleOnly, isFalse);
      expect(await svc.isBluetoothEnabled(), isFalse);
      expect(await svc.isPermissionGranted(), isFalse);
      expect(await svc.getPairedPrinters(), isEmpty);
      expect(await svc.connect('AA:BB:CC:DD:EE:FF'), isFalse);
      expect(await svc.printBytes([0x1B, 0x40]), isFalse);

      final ready = await svc.ensureReadyForPrinting();
      expect(ready.success, isFalse);
      expect(ready.message, contains('Android and iOS'));
    });
  });

  group('Phase 6.5 Pubspec, Firebase Targets & Platform Notification Guards', () {
    test('firebase.json and DefaultFirebaseOptions target Android & iOS only',
        () {
      final raw = File('firebase.json').readAsStringSync();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      final platforms =
          (decoded['flutter'] as Map<String, dynamic>)['platforms']
              as Map<String, dynamic>;
      final configs = ((platforms['dart']
          as Map<String, dynamic>)['lib/firebase_options.dart']
          as Map<String, dynamic>)['configurations'] as Map<String, dynamic>;

      expect(configs.keys.toSet(), {'android', 'ios'});

      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      expect(DefaultFirebaseOptions.currentPlatform.appId,
          DefaultFirebaseOptions.android.appId);

      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
      expect(DefaultFirebaseOptions.currentPlatform.appId,
          DefaultFirebaseOptions.ios.appId);

      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      expect(() => DefaultFirebaseOptions.currentPlatform,
          throwsUnsupportedError);

      debugDefaultTargetPlatformOverride = TargetPlatform.macOS;
      expect(() => DefaultFirebaseOptions.currentPlatform,
          throwsUnsupportedError);
    });

    test('pubspec.yaml omits deprecated direct sqlite3_flutter_libs dependency',
        () {
      final pubspec = File('pubspec.yaml').readAsStringSync();
      expect(pubspec.contains('sqlite3_flutter_libs'), isFalse);
    });

    test('notification services skip cleanly on unsupported desktop platforms',
        () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.windows;
      final local = LocalNotificationService();
      final fb = FirebaseNotificationService(local);

      await local.initialize();
      await fb.initialize();
      await fb.subscribeToTopic('admin');
      await local.showBillCreatedNotification(
        invoiceNumber: 'INV-1',
        totalAmount: 100.0,
      );

      expect(local.isInitialized, isFalse);
      expect(fb.isInitialized, isFalse);
    });
  });
}
