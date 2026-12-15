import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, visibleForTesting;
import 'package:flutter/material.dart';

import '../../features/products/domain/entities/barcode_lookup_result.dart';
import '../../features/products/presentation/pages/barcode_scanner_page.dart';
import 'app_permission_service.dart';

/// Centralized barcode & QR scanner coordinator matching BillX's permission and
/// test-hook conventions (`ImagePickerService` / `ThermalPrinterService`).
class BarcodeScannerService {
  BarcodeScannerService._();

  /// Optional test hook allowing widget tests to simulate barcode scans
  /// without needing native camera streams.
  @visibleForTesting
  static Future<ScannedBarcodeData?> Function(BuildContext context)? mockScanner;

  @visibleForTesting
  static TargetPlatform? debugPlatformOverride;

  @visibleForTesting
  static bool? debugIsWebOverride;

  @visibleForTesting
  static void resetTestOverrides() {
    mockScanner = null;
    debugPlatformOverride = null;
    debugIsWebOverride = null;
  }

  static bool get _effectiveIsWeb => debugIsWebOverride ?? kIsWeb;
  static TargetPlatform get _effectivePlatform =>
      debugPlatformOverride ?? defaultTargetPlatform;

  /// `mobile_scanner` supports live camera capture on Android, iOS, macOS and Web.
  /// Windows/Linux fall back cleanly to USB/Bluetooth HID keyboard-wedge or
  /// manual barcode entry without throwing `MissingPluginException`.
  static bool get isCameraScanningSupported {
    if (_effectiveIsWeb) return true;
    return _effectivePlatform == TargetPlatform.android ||
        _effectivePlatform == TargetPlatform.iOS ||
        _effectivePlatform == TargetPlatform.macOS;
  }

  /// Opens the camera/manual barcode scanner screen and returns the scanned
  /// code and symbology, or `null` if cancelled.
  static Future<ScannedBarcodeData?> scanBarcode(
    BuildContext context, {
    String title = 'Scan Barcode',
    String subtitle = 'Align barcode or QR code inside the frame',
  }) async {
    if (mockScanner != null) {
      return mockScanner!(context);
    }

    var hasCameraPermission = true;
    if (isCameraScanningSupported && !_effectiveIsWeb) {
      hasCameraPermission = await AppPermissionService.requestCameraPermission(
        context,
      );
    }

    if (!context.mounted) return null;

    return Navigator.of(context).push<ScannedBarcodeData>(
      MaterialPageRoute(
        builder: (_) => BarcodeScannerPage(
          title: title,
          subtitle: subtitle,
          hasCameraPermission: hasCameraPermission,
        ),
      ),
    );
  }
}
