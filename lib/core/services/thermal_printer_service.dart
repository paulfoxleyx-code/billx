import 'dart:async';
import 'dart:io' show Platform;
import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart' as esc;
import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb, visibleForTesting;
import 'package:flutter/widgets.dart';
// ignore: depend_on_referenced_packages
import 'package:image/image.dart' as img;
import 'package:permission_handler/permission_handler.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../features/account/domain/entities/onboarding_preferences.dart';
import '../../features/products/domain/entities/barcode_label_item.dart';

export 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart' show PaperSize;

/// Helper model for receipt items.
class ThermalReceiptItem {
  final String name;
  final int quantity;
  final double rate;
  final double total;

  const ThermalReceiptItem({
    required this.name,
    required this.quantity,
    required this.rate,
    required this.total,
  });
}

/// Model representing a discovered or saved Bluetooth thermal printer device.
class ThermalPrinterDevice {
  final String name;
  final String macAddress;
  final bool isConnected;

  const ThermalPrinterDevice({
    required this.name,
    required this.macAddress,
    this.isConnected = false,
  });
}

/// Detailed states of printer availability and Bluetooth readiness.
enum PrinterConnectionState {
  bluetoothOff,
  permissionDenied,
  noPrinterConfigured,
  connecting,
  disconnected,
  connected,
}

/// Comprehensive result model returned when verifying or connecting to a thermal printer.
class PrinterConnectResult {
  final bool success;
  final String message;
  final PrinterConnectionState state;

  const PrinterConnectResult({
    required this.success,
    required this.message,
    required this.state,
  });
}

/// Service class to handle Bluetooth thermal POS printer connectivity,
/// pairing state management, auto-reconnection, and ESC/POS receipt generation for BillX.
class ThermalPrinterService with WidgetsBindingObserver {
  ThermalPrinterService._() {
    _init();
  }

  static final ThermalPrinterService instance = ThermalPrinterService._();

  @visibleForTesting
  static TargetPlatform? debugPlatformOverride;

  @visibleForTesting
  static bool? debugIsWebOverride;

  @visibleForTesting
  static Future<bool> Function()? debugPermissionStatusOverride;

  @visibleForTesting
  static Future<bool> Function()? debugPermissionRequestOverride;

  @visibleForTesting
  static Future<bool> Function()? debugPermissionPermanentlyDeniedOverride;

  @visibleForTesting
  static Future<bool> Function()? debugBluetoothEnabledOverride;

  @visibleForTesting
  static void resetTestOverrides() {
    debugPlatformOverride = null;
    debugIsWebOverride = null;
    debugPermissionStatusOverride = null;
    debugPermissionRequestOverride = null;
    debugPermissionPermanentlyDeniedOverride = null;
    debugBluetoothEnabledOverride = null;
  }

  bool get _effectiveIsWeb => debugIsWebOverride ?? kIsWeb;
  TargetPlatform get _effectivePlatform =>
      debugPlatformOverride ?? defaultTargetPlatform;

  /// Bluetooth thermal printing via `print_bluetooth_thermal` is supported on
  /// Android and iOS only. Desktop and web targets return clean no-ops.
  bool get isPlatformSupported =>
      !_effectiveIsWeb &&
      (_effectivePlatform == TargetPlatform.android ||
          _effectivePlatform == TargetPlatform.iOS);

  /// `print_bluetooth_thermal` uses CoreBluetooth (`CBCentralManager`) on iOS,
  /// which discovers and prints to BLE peripherals only. Generic Bluetooth
  /// Classic (SPP/RFCOMM) thermal printers cannot work on iPhone/iPad.
  bool get isIosBleOnly =>
      !_effectiveIsWeb && _effectivePlatform == TargetPlatform.iOS;

  String get discoveryModeLabel => isIosBleOnly
      ? 'Bluetooth Low Energy (BLE) Only'
      : (isPlatformSupported ? 'Bluetooth Classic & BLE' : 'Unsupported Platform');

  String get discoveryHelpMessage {
    if (!isPlatformSupported) {
      return 'Bluetooth thermal printing is only supported on Android and iOS mobile devices.';
    }
    if (isIosBleOnly) {
      return 'iOS supports Bluetooth Low Energy (BLE) thermal printers only. '
          'Generic Bluetooth Classic (SPP/RFCOMM) printers are not supported on iPhone or iPad.';
    }
    return 'Make sure your printer is powered ON and paired in your phone Bluetooth settings (PIN is usually 0000 or 1234).';
  }

  static const String _keySavedPrinterMac = 'billx_pref_thermal_printer_mac';
  static const String _keySavedPrinterName = 'billx_pref_thermal_printer_name';
  static const String _keyAutoReconnectEnabled = 'billx_pref_thermal_auto_reconnect';

  /// Real-time ValueNotifier indicating whether a printer is actively connected.
  final ValueNotifier<bool> connectionNotifier = ValueNotifier<bool>(false);

  /// Real-time ValueNotifier indicating whether Bluetooth radio is turned ON on this device.
  final ValueNotifier<bool> isBluetoothEnabledNotifier = ValueNotifier<bool>(true);

  /// Real-time ValueNotifier indicating whether Bluetooth runtime permissions are granted.
  final ValueNotifier<bool> isPermissionGrantedNotifier = ValueNotifier<bool>(true);

  /// Real-time ValueNotifier indicating whether an auto-reconnect attempt is in progress.
  final ValueNotifier<bool> isAutoConnectingNotifier = ValueNotifier<bool>(false);

  String? _connectedMac;
  String? _connectedName;
  bool _isAutoConnecting = false;
  bool _isAutoReconnectEnabled = true;
  bool _isExplicitlyDisconnected = false;
  Timer? _watchdogTimer;
  bool _isInitialized = false;

  String? get connectedPrinterMac => _connectedMac;
  String? get connectedPrinterName => _connectedName;
  bool get isAutoConnecting => _isAutoConnecting;
  bool get isAutoReconnectEnabled => _isAutoReconnectEnabled;

  void _init() {
    if (_isInitialized) return;
    _isInitialized = true;
    try {
      WidgetsBinding.instance.addObserver(this);
    } catch (_) {}

    unawaited(_syncBluetoothStateSafely());
  }

  /// Checks Bluetooth permission silently before touching `PrintBluetoothThermal`
  /// so startup/background polling never triggers `PERMISSION_DENIED` or an
  /// unexpected system permission popup.
  Future<void> _syncBluetoothStateSafely() async {
    if (!isPlatformSupported) {
      isBluetoothEnabledNotifier.value = false;
      return;
    }

    await _loadAutoReconnectPreference();

    if (_effectivePlatform == TargetPlatform.iOS) {
      // Avoid creating CBCentralManager prematurely on iOS unless the user
      // has already configured a printer.
      final savedMac = await getSavedPrinterMac();
      if (savedMac == null || savedMac.isEmpty) {
        return;
      }
    }

    final hasPermission = await isPermissionGranted();
    if (!hasPermission) {
      return;
    }

    await isBluetoothEnabled();
    if (_isAutoReconnectEnabled && !_isExplicitlyDisconnected) {
      startAutoReconnectWatcher();
      await checkAndAutoReconnect();
    }
  }

  Future<void> _loadAutoReconnectPreference() async {
    final prefs = await _getPrefs();
    _isAutoReconnectEnabled = prefs?.getBool(_keyAutoReconnectEnabled) ?? true;
  }

  /// Toggle whether the app automatically reconnects to the saved printer when in range.
  Future<void> setAutoReconnectEnabled(bool enabled) async {
    _isAutoReconnectEnabled = enabled;
    final prefs = await _getPrefs();
    await prefs?.setBool(_keyAutoReconnectEnabled, enabled);
    if (enabled) {
      _isExplicitlyDisconnected = false;
      startAutoReconnectWatcher();
      checkAndAutoReconnect();
    } else {
      stopAutoReconnectWatcher();
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_syncBluetoothStateSafely());
    } else if (state == AppLifecycleState.paused) {
      stopAutoReconnectWatcher();
    }
  }

  /// Start background watchdog timer to automatically detect when the saved printer powers on.
  void startAutoReconnectWatcher() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      final hasPermission = await isPermissionGranted();
      if (!hasPermission) return;

      final bt = await isBluetoothEnabled();
      if (bt) {
        checkAndAutoReconnect();
      } else {
        if (connectionNotifier.value) {
          connectionNotifier.value = false;
        }
      }
    });
  }

  /// Stop background watchdog timer.
  void stopAutoReconnectWatcher() {
    _watchdogTimer?.cancel();
    _watchdogTimer = null;
  }

  Future<SharedPreferences?> _getPrefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }

  /// Check whether Bluetooth is turned ON on the device.
  ///
  /// Verifies runtime permissions silently first so the underlying plugin never
  /// fires `PlatformException(PERMISSION_DENIED)` when permission has not yet
  /// been granted.
  Future<bool> isBluetoothEnabled() async {
    if (!isPlatformSupported) {
      isBluetoothEnabledNotifier.value = false;
      return false;
    }
    if (debugBluetoothEnabledOverride != null) {
      final enabled = await debugBluetoothEnabledOverride!();
      isBluetoothEnabledNotifier.value = enabled;
      return enabled;
    }
    if (!await isPermissionGranted()) {
      return false;
    }
    try {
      final bool enabled = await PrintBluetoothThermal.bluetoothEnabled;
      isBluetoothEnabledNotifier.value = enabled;
      return enabled;
    } catch (_) {
      return false;
    }
  }

  /// Silently checks whether Bluetooth runtime permissions are granted without
  /// triggering a native permission prompt.
  Future<bool> isPermissionGranted() async {
    if (!isPlatformSupported) {
      isPermissionGrantedNotifier.value = false;
      return false;
    }
    if (debugPermissionStatusOverride != null) {
      final granted = await debugPermissionStatusOverride!();
      isPermissionGrantedNotifier.value = granted;
      return granted;
    }
    try {
      if (_effectivePlatform == TargetPlatform.android && Platform.isAndroid) {
        final statuses = await Future.wait([
          Permission.bluetoothConnect.status,
          Permission.bluetoothScan.status,
        ]);
        final granted = statuses.every((s) => s.isGranted || s.isLimited);
        isPermissionGrantedNotifier.value = granted;
        return granted;
      }

      final granted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
      isPermissionGrantedNotifier.value = granted;
      return granted;
    } catch (_) {
      isPermissionGrantedNotifier.value = false;
      return false;
    }
  }

  /// Requests Bluetooth runtime permissions required for scanning/connecting.
  ///
  /// Should be called from user-initiated printer settings or print actions,
  /// never during passive background polling.
  Future<bool> requestPermissions() async {
    if (!isPlatformSupported) {
      isPermissionGrantedNotifier.value = false;
      return false;
    }
    if (debugPermissionRequestOverride != null) {
      final granted = await debugPermissionRequestOverride!();
      isPermissionGrantedNotifier.value = granted;
      if (granted) {
        await isBluetoothEnabled();
      }
      return granted;
    }

    if (await isPermissionGranted()) {
      return true;
    }

    try {
      if (_effectivePlatform == TargetPlatform.android && Platform.isAndroid) {
        final statuses = await <Permission>[
          Permission.bluetoothConnect,
          Permission.bluetoothScan,
        ].request();
        final granted = statuses.values.every(
          (status) => status.isGranted || status.isLimited,
        );
        isPermissionGrantedNotifier.value = granted;
        if (granted) {
          await isBluetoothEnabled();
          if (_isAutoReconnectEnabled && !_isExplicitlyDisconnected) {
            startAutoReconnectWatcher();
            unawaited(checkAndAutoReconnect());
          }
        }
        return granted;
      }

      if (_effectivePlatform == TargetPlatform.iOS && Platform.isIOS) {
        final granted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
        isPermissionGrantedNotifier.value = granted;
        if (granted) {
          await isBluetoothEnabled();
        }
        return granted;
      }

      final granted = await PrintBluetoothThermal.isPermissionBluetoothGranted;
      isPermissionGrantedNotifier.value = granted;
      return granted;
    } catch (_) {
      isPermissionGrantedNotifier.value = false;
      return false;
    }
  }

  /// Returns true when Bluetooth permissions were permanently denied and must
  /// be enabled from system App Settings.
  Future<bool> isPermissionPermanentlyDenied() async {
    if (!isPlatformSupported) return false;
    if (debugPermissionPermanentlyDeniedOverride != null) {
      return await debugPermissionPermanentlyDeniedOverride!();
    }
    try {
      if (_effectivePlatform == TargetPlatform.android && Platform.isAndroid) {
        final statuses = await Future.wait([
          Permission.bluetoothConnect.status,
          Permission.bluetoothScan.status,
        ]);
        return statuses.any((s) => s.isPermanentlyDenied || s.isRestricted);
      }
      if (_effectivePlatform == TargetPlatform.iOS && Platform.isIOS) {
        return !(await PrintBluetoothThermal.isPermissionBluetoothGranted);
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Retrieve list of paired/discovered Bluetooth devices (Printers).
  ///
  /// Note: On iOS, `print_bluetooth_thermal` scans CoreBluetooth BLE
  /// peripherals only (generic Bluetooth Classic SPP/RFCOMM printers do not
  /// appear on iOS).
  Future<List<BluetoothInfo>> getPairedPrinters() async {
    if (!isPlatformSupported || !await isPermissionGranted()) {
      return const [];
    }
    try {
      final List<BluetoothInfo> devices = await PrintBluetoothThermal.pairedBluetooths;
      return devices;
    } catch (_) {
      return [];
    }
  }

  /// Connect to thermal printer by its MAC/BLE UUID address and track its name.
  Future<bool> connect(String macAddress, {String? name}) async {
    if (!isPlatformSupported || !await isPermissionGranted()) {
      connectionNotifier.value = false;
      return false;
    }
    try {
      final bool connected = await PrintBluetoothThermal.connect(macPrinterAddress: macAddress);
      if (connected) {
        _connectedMac = macAddress;
        _connectedName = name ?? _connectedName ?? 'POS Thermal Printer';
        await saveDefaultPrinter(name: _connectedName!, macAddress: macAddress);
        _isExplicitlyDisconnected = false;
        connectionNotifier.value = true;
        if (_isAutoReconnectEnabled) {
          startAutoReconnectWatcher();
        }
      } else {
        connectionNotifier.value = false;
      }
      return connected;
    } catch (_) {
      connectionNotifier.value = false;
      return false;
    }
  }

  /// Disconnect from the currently connected printer.
  /// If [temporary] is true, pauses auto-reconnecting until next user interaction or app resume.
  Future<bool> disconnect({bool temporary = true}) async {
    if (!isPlatformSupported || !await isPermissionGranted()) {
      _connectedMac = null;
      _connectedName = null;
      connectionNotifier.value = false;
      if (temporary) _isExplicitlyDisconnected = true;
      return false;
    }
    try {
      final res = await PrintBluetoothThermal.disconnect;
      _connectedMac = null;
      _connectedName = null;
      connectionNotifier.value = false;
      if (temporary) {
        _isExplicitlyDisconnected = true;
      }
      return res;
    } catch (_) {
      _connectedMac = null;
      _connectedName = null;
      connectionNotifier.value = false;
      if (temporary) {
        _isExplicitlyDisconnected = true;
      }
      return false;
    }
  }

  /// Check whether the printer is currently connected.
  Future<bool> isConnected() async {
    if (!isPlatformSupported || !await isPermissionGranted()) {
      _connectedMac = null;
      _connectedName = null;
      connectionNotifier.value = false;
      return false;
    }
    try {
      final bool status = await PrintBluetoothThermal.connectionStatus;
      if (!status) {
        _connectedMac = null;
        _connectedName = null;
      }
      connectionNotifier.value = status;
      return status;
    } catch (_) {
      connectionNotifier.value = false;
      return false;
    }
  }

  /// Get the MAC address of the default saved printer from persistent storage.
  Future<String?> getSavedPrinterMac() async {
    final prefs = await _getPrefs();
    return prefs?.getString(_keySavedPrinterMac);
  }

  /// Get the display name of the default saved printer from persistent storage.
  Future<String?> getSavedPrinterName() async {
    final prefs = await _getPrefs();
    return prefs?.getString(_keySavedPrinterName);
  }

  /// Save default printer details in persistent storage for automatic 1-tap reconnection.
  Future<void> saveDefaultPrinter({required String name, required String macAddress}) async {
    final prefs = await _getPrefs();
    await prefs?.setString(_keySavedPrinterMac, macAddress);
    await prefs?.setString(_keySavedPrinterName, name);
  }

  /// Clear the saved printer from persistent storage.
  Future<void> clearDefaultPrinter() async {
    final prefs = await _getPrefs();
    await prefs?.remove(_keySavedPrinterMac);
    await prefs?.remove(_keySavedPrinterName);
    _connectedMac = null;
    _connectedName = null;
    connectionNotifier.value = false;
  }

  /// Forget / unpair the currently saved printer completely so that the app stops auto-reconnecting to it,
  /// and allow pairing a new one.
  Future<void> forgetPrinter() async {
    stopAutoReconnectWatcher();
    await clearDefaultPrinter();
    await disconnect(temporary: false);
    _isExplicitlyDisconnected = false;
  }

  /// Checks if the saved printer is connected. If not, automatically reconnects in the background.
  Future<bool> checkAndAutoReconnect() async {
    if (!isPlatformSupported ||
        !_isAutoReconnectEnabled ||
        _isAutoConnecting ||
        _isExplicitlyDisconnected) {
      return false;
    }

    if (!await isPermissionGranted()) {
      return false;
    }

    try {
      final savedMac = await getSavedPrinterMac();
      if (savedMac == null || savedMac.isEmpty) {
        return false;
      }

      final bool alreadyConnected = await isConnected();
      if (alreadyConnected) return true;

      final bool btOn = await isBluetoothEnabled();
      if (!btOn) return false;

      _isAutoConnecting = true;
      isAutoConnectingNotifier.value = true;

      final savedName = await getSavedPrinterName();
      final bool success = await connect(savedMac, name: savedName);
      return success;
    } catch (_) {
      return false;
    } finally {
      _isAutoConnecting = false;
      isAutoConnectingNotifier.value = false;
    }
  }

  /// Automatically reconnect to the previously saved printer if not currently connected.
  Future<bool> autoConnect() async {
    _isExplicitlyDisconnected = false;
    return await checkAndAutoReconnect();
  }

  /// Evaluates the complete Bluetooth, permission, and printer pairing state.
  Future<PrinterConnectionState> getDetailedConnectionState() async {
    if (!isPlatformSupported) return PrinterConnectionState.bluetoothOff;

    final bool perm = await isPermissionGranted();
    if (!perm) return PrinterConnectionState.permissionDenied;

    final bool btOn = await isBluetoothEnabled();
    if (!btOn) return PrinterConnectionState.bluetoothOff;

    final bool connected = await isConnected();
    if (connected) return PrinterConnectionState.connected;

    if (_isAutoConnecting) return PrinterConnectionState.connecting;

    final savedMac = await getSavedPrinterMac();
    if (savedMac == null || savedMac.isEmpty) {
      return PrinterConnectionState.noPrinterConfigured;
    }

    return PrinterConnectionState.disconnected;
  }

  /// Verifies prerequisites (permissions, Bluetooth ON, printer paired/connected)
  /// and automatically attempts connection to the saved default printer if not yet connected.
  /// Returns a [PrinterConnectResult] with an end-user actionable message.
  Future<PrinterConnectResult> ensureReadyForPrinting() async {
    if (!isPlatformSupported) {
      return const PrinterConnectResult(
        success: false,
        message:
            'Bluetooth thermal printing is only supported on Android and iOS devices.',
        state: PrinterConnectionState.bluetoothOff,
      );
    }

    bool perm = await isPermissionGranted();
    if (!perm) {
      perm = await requestPermissions();
    }
    if (!perm) {
      return const PrinterConnectResult(
        success: false,
        message: 'Bluetooth permissions are required to connect to the printer. Please enable Nearby devices permission in App Settings.',
        state: PrinterConnectionState.permissionDenied,
      );
    }

    final bool btOn = await isBluetoothEnabled();
    if (!btOn) {
      return const PrinterConnectResult(
        success: false,
        message: 'Bluetooth is turned off. Please turn on Bluetooth on your device to print.',
        state: PrinterConnectionState.bluetoothOff,
      );
    }

    final bool alreadyConnected = await isConnected();
    if (alreadyConnected) {
      return PrinterConnectResult(
        success: true,
        message: 'Connected to ${_connectedName ?? "thermal printer"}',
        state: PrinterConnectionState.connected,
      );
    }

    final savedMac = await getSavedPrinterMac();
    final savedName = await getSavedPrinterName();
    if (savedMac == null || savedMac.isEmpty) {
      return const PrinterConnectResult(
        success: false,
        message: 'No thermal printer configured. Please pair and connect your printer first.',
        state: PrinterConnectionState.noPrinterConfigured,
      );
    }

    // Try auto-connecting to the saved printer
    try {
      _isAutoConnecting = true;
      isAutoConnectingNotifier.value = true;
      final bool connected = await connect(savedMac, name: savedName);
      if (connected) {
        return PrinterConnectResult(
          success: true,
          message: 'Connected to ${savedName ?? "thermal printer"}',
          state: PrinterConnectionState.connected,
        );
      }
    } catch (_) {
    } finally {
      _isAutoConnecting = false;
      isAutoConnectingNotifier.value = false;
    }

    return PrinterConnectResult(
      success: false,
      message: isIosBleOnly
          ? 'Could not connect to "${savedName ?? "printer"}". On iOS only Bluetooth Low Energy (BLE) printers are supported; generic Bluetooth Classic (SPP/RFCOMM) printers are incompatible.'
          : 'Device not connected. Could not connect to "${savedName ?? "printer"}". Ensure printer is powered ON and in Bluetooth range.',
      state: PrinterConnectionState.disconnected,
    );
  }

  /// Send raw ESC/POS bytes to the connected printer.
  Future<bool> printBytes(List<int> bytes) async {
    if (!isPlatformSupported || !await isPermissionGranted()) return false;
    try {
      final bool result = await PrintBluetoothThermal.writeBytes(bytes);
      return result;
    } catch (_) {
      return false;
    }
  }

  /// Print a fast test receipt to verify printer hardware, feed, and alignment.
  Future<bool> printTestReceipt({
    String? storeName,
    String? gstin,
    esc.PaperSize paperSize = esc.PaperSize.mm58,
  }) async {
    try {
      final now = DateTime.now();
      final dateStr =
          '${now.day.toString().padLeft(2, '0')}-${now.month.toString().padLeft(2, '0')}-${now.year} '
          '${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';

      final items = [
        const ThermalReceiptItem(
          name: 'Thermal Test Item 1',
          quantity: 1,
          rate: 10.0,
          total: 10.0,
        ),
      ];

      final bytes = await generateInvoiceReceiptBytes(
        storeName: storeName ?? 'BillX Store',
        gstin: gstin ?? '',
        invoiceNo: 'TEST-001',
        date: dateStr,
        customerName: 'Self Test',
        items: items,
        subtotal: 10.0,
        taxAmount: 0.0,
        grandTotal: 10.0,
        receiptFooter: 'Printer Connected & Ready!',
        paperSize: paperSize,
      );

      if (bytes.isEmpty) return false;
      return await printBytes(bytes);
    } catch (_) {
      return false;
    }
  }

  /// Strips or transliterates characters outside Latin-1 so ESC/POS text
  /// encoders never throw on symbols like `₹` or emojis.
  static String sanitizeThermalText(String input) {
    final replaced = input
        .replaceAll('\u20B9', 'Rs.')
        .replaceAll('×', 'x')
        .replaceAll('—', '-')
        .replaceAll('–', '-');
    final buf = StringBuffer();
    for (final unit in replaced.codeUnits) {
      if (unit >= 0x20 && unit <= 0xFF) {
        buf.writeCharCode(unit);
      }
    }
    return buf.toString().trim();
  }

  static String formatThermalPrice(double price) {
    if (price == price.roundToDouble()) {
      return 'Rs. ${price.toInt()}';
    }
    return 'Rs. ${price.toStringAsFixed(2)}';
  }

  Future<esc.CapabilityProfile?> _loadCapabilityProfile() async {
    try {
      return await esc.CapabilityProfile.load();
    } catch (_) {
      try {
        return await esc.CapabilityProfile.load(name: 'default');
      } catch (_) {
        return null;
      }
    }
  }

  /// Generates ESC/POS bytes for one or more product barcode labels on 58 mm
  /// or 80 mm roll paper. Prefers native ESC/POS barcode/QR commands (`GS k`
  /// with `{B` Code-Set B for Code 128) and falls back to `generator.imageRaster`
  /// (`GS v 0`) if native generation fails or [useBitmapFallback] is requested.
  Future<List<int>> generateBarcodeLabelBytes({
    required List<BarcodeLabelItem> items,
    required BarcodeSettings settings,
    esc.PaperSize paperSize = esc.PaperSize.mm58,
    String businessName = '',
    bool useBitmapFallback = false,
    esc.CapabilityProfile? capabilityProfileOverride,
  }) async {
    final expanded = <BarcodeLabelItem>[];
    for (final item in items) {
      if (item.barcodeValue.trim().isEmpty) continue;
      final copies = item.copies.clamp(1, 99);
      for (var i = 0; i < copies; i++) {
        expanded.add(item);
      }
    }
    if (expanded.isEmpty) return const [];

    final profile = capabilityProfileOverride ?? await _loadCapabilityProfile();
    if (profile == null) {
      return [0x1B, 0x40, 0x1B, 0x64, 0x02];
    }

    final generator = esc.Generator(paperSize, profile);
    final divider = paperSize == esc.PaperSize.mm80
        ? '------------------------------------------------'
        : '--------------------------------';
    final safeBusiness = sanitizeThermalText(businessName);
    final bytes = <int>[];

    for (var i = 0; i < expanded.length; i++) {
      final item = expanded[i];
      if (settings.showBusinessName && safeBusiness.isNotEmpty) {
        bytes.addAll(
          generator.text(
            safeBusiness,
            styles: const esc.PosStyles(
              align: esc.PosAlign.center,
              bold: true,
            ),
          ),
        );
      }
      if (settings.showName) {
        final safeName = sanitizeThermalText(item.productName);
        if (safeName.isNotEmpty) {
          bytes.addAll(
            generator.text(
              safeName,
              styles: const esc.PosStyles(
                align: esc.PosAlign.center,
                bold: true,
              ),
            ),
          );
        }
      }
      if (settings.showPrice) {
        bytes.addAll(
          generator.text(
            formatThermalPrice(item.price),
            styles: const esc.PosStyles(
              align: esc.PosAlign.center,
              bold: true,
            ),
          ),
        );
      }

      if (useBitmapFallback) {
        bytes.addAll(
          _buildRasterBarcodeBytes(
            generator,
            item: item,
            paperSize: paperSize,
            showCodeText: settings.showCodeText,
          ),
        );
      } else {
        try {
          bytes.addAll(
            _buildNativeBarcodeBytes(
              generator,
              item: item,
              showCodeText: settings.showCodeText,
            ),
          );
        } catch (_) {
          bytes.addAll(
            _buildRasterBarcodeBytes(
              generator,
              item: item,
              paperSize: paperSize,
              showCodeText: settings.showCodeText,
            ),
          );
        }
      }

      if (i < expanded.length - 1) {
        bytes.addAll(
          generator.text(
            divider,
            styles: const esc.PosStyles(align: esc.PosAlign.center),
          ),
        );
      } else {
        bytes.addAll(generator.feed(2));
        bytes.addAll(generator.cut());
      }
    }

    return bytes;
  }

  List<int> _buildNativeBarcodeBytes(
    esc.Generator generator, {
    required BarcodeLabelItem item,
    required bool showCodeText,
  }) {
    final code = item.barcodeValue.trim();
    final bytes = <int>[];
    final textPos = showCodeText
        ? esc.BarcodeText.below
        : esc.BarcodeText.none;

    switch (item.barcodeType) {
      case BarcodeType.qr:
        bytes.addAll(
          generator.qrcode(
            code,
            align: esc.PosAlign.center,
            size: esc.QRSize.size5,
          ),
        );
        if (showCodeText) {
          bytes.addAll(
            generator.text(
              sanitizeThermalText(code),
              styles: const esc.PosStyles(align: esc.PosAlign.center),
            ),
          );
        }
        break;
      case BarcodeType.code128:
        bytes.addAll(
          generator.barcode(
            esc.Barcode.code128('{B$code'.split('')),
            height: 64,
            textPos: textPos,
            align: esc.PosAlign.center,
          ),
        );
        break;
      case BarcodeType.ean13:
        bytes.addAll(
          generator.barcode(
            esc.Barcode.ean13(code.split('')),
            height: 64,
            textPos: textPos,
            align: esc.PosAlign.center,
          ),
        );
        break;
      case BarcodeType.ean8:
        bytes.addAll(
          generator.barcode(
            esc.Barcode.ean8(code.split('')),
            height: 64,
            textPos: textPos,
            align: esc.PosAlign.center,
          ),
        );
        break;
      case BarcodeType.upca:
        bytes.addAll(
          generator.barcode(
            esc.Barcode.upcA(code.split('')),
            height: 64,
            textPos: textPos,
            align: esc.PosAlign.center,
          ),
        );
        break;
    }

    return bytes;
  }

  List<int> _buildRasterBarcodeBytes(
    esc.Generator generator, {
    required BarcodeLabelItem item,
    required esc.PaperSize paperSize,
    required bool showCodeText,
  }) {
    final isQr = item.barcodeType == BarcodeType.qr;
    // Widths must be exact multiples of 8 for GS v 0 raster packing.
    final int widthPx = isQr
        ? 192
        : (paperSize == esc.PaperSize.mm80 ? 480 : 320);
    final int heightPx = isQr ? 192 : 96;

    final bw.Barcode symbology = switch (item.barcodeType) {
      BarcodeType.ean13 => bw.Barcode.ean13(),
      BarcodeType.ean8 => bw.Barcode.ean8(),
      BarcodeType.upca => bw.Barcode.upcA(),
      BarcodeType.qr => bw.Barcode.qrCode(),
      BarcodeType.code128 => bw.Barcode.code128(),
    };

    final image = img.Image(width: widthPx, height: heightPx);
    img.fill(image, color: img.ColorRgb8(255, 255, 255));
    final ops = symbology.make(
      item.barcodeValue.trim(),
      width: widthPx.toDouble(),
      height: heightPx.toDouble(),
      drawText: false,
    );
    for (final op in ops) {
      if (op is bw.BarcodeBar && op.black) {
        final x1 = op.left.floor().clamp(0, widthPx - 1);
        final y1 = op.top.floor().clamp(0, heightPx - 1);
        final x2 = (op.left + op.width).ceil().clamp(x1 + 1, widthPx) - 1;
        final y2 = (op.top + op.height).ceil().clamp(y1 + 1, heightPx) - 1;
        img.fillRect(
          image,
          x1: x1,
          y1: y1,
          x2: x2,
          y2: y2,
          color: img.ColorRgb8(0, 0, 0),
        );
      }
    }

    final bytes = <int>[];
    bytes.addAll(
      generator.imageRaster(
        image,
        align: esc.PosAlign.center,
      ),
    );
    if (showCodeText) {
      bytes.addAll(
        generator.text(
          sanitizeThermalText(item.barcodeValue.trim()),
          styles: const esc.PosStyles(align: esc.PosAlign.center),
        ),
      );
    }
    return bytes;
  }

  /// Prints product barcode labels over Bluetooth thermal printer connection.
  Future<bool> printBarcodeLabels({
    required List<BarcodeLabelItem> items,
    required BarcodeSettings settings,
    esc.PaperSize paperSize = esc.PaperSize.mm58,
    String businessName = '',
    bool useBitmapFallback = false,
  }) async {
    try {
      final readiness = await ensureReadyForPrinting();
      if (!readiness.success) return false;
      final bytes = await generateBarcodeLabelBytes(
        items: items,
        settings: settings,
        paperSize: paperSize,
        businessName: businessName,
        useBitmapFallback: useBitmapFallback,
      );
      if (bytes.isEmpty) return false;
      return await printBytes(bytes);
    } catch (_) {
      return false;
    }
  }

  /// Generate formatted ESC/POS receipt bytes for a thermal invoice according to
  /// paper width (58mm / 80mm) and selected template format (Standard, Compact, Detailed Tax).
  Future<List<int>> generateInvoiceReceiptBytes({
    required String storeName,
    required String gstin,
    required String invoiceNo,
    required String date,
    required String customerName,
    required List<ThermalReceiptItem> items,
    required double subtotal,
    required double taxAmount,
    required double grandTotal,
    String? upiId,
    esc.PaperSize paperSize = esc.PaperSize.mm58,
    String layout = 'Standard',
    String? receiptFooter,
    bool printGstBreakdown = true,
  }) async {
    final profile = await _loadCapabilityProfile();

    if (profile == null) {
      // In tests or environments where assets are absent, return dummy byte slice
      return [0x1B, 0x40, 0x1B, 0x64, 0x02];
    }

    final generator = esc.Generator(paperSize, profile);
    List<int> bytes = [];

    final is80mm = paperSize == esc.PaperSize.mm80;
    final dividerChar = is80mm ? '------------------------------------------------' : '--------------------------------';
    final doubleDivider = is80mm ? '================================================' : '================================';

    // Store Header
    bytes += generator.text(
      storeName,
      styles: const esc.PosStyles(
        align: esc.PosAlign.center,
        bold: true,
        height: esc.PosTextSize.size2,
        width: esc.PosTextSize.size2,
      ),
    );

    if (gstin.isNotEmpty) {
      bytes += generator.text('GSTIN: $gstin', styles: const esc.PosStyles(align: esc.PosAlign.center));
    }

    bytes += generator.text(
      layout == 'Detailed Tax' ? 'TAX INVOICE / GST POS' : 'TAX INVOICE',
      styles: const esc.PosStyles(align: esc.PosAlign.center, bold: true),
    );
    bytes += generator.text(dividerChar, styles: const esc.PosStyles(align: esc.PosAlign.center));

    // Invoice Meta
    bytes += generator.row([
      esc.PosColumn(text: 'Inv: $invoiceNo', width: 6),
      esc.PosColumn(text: date, width: 6, styles: const esc.PosStyles(align: esc.PosAlign.right)),
    ]);
    if (customerName.isNotEmpty) {
      bytes += generator.text('To: $customerName');
    }
    bytes += generator.text(dividerChar, styles: const esc.PosStyles(align: esc.PosAlign.center));

    // Table Header
    bytes += generator.row([
      esc.PosColumn(text: 'Item', width: 6, styles: const esc.PosStyles(bold: true)),
      esc.PosColumn(text: 'Qty', width: 2, styles: const esc.PosStyles(bold: true, align: esc.PosAlign.center)),
      esc.PosColumn(text: 'Total', width: 4, styles: const esc.PosStyles(bold: true, align: esc.PosAlign.right)),
    ]);
    bytes += generator.text(dividerChar, styles: const esc.PosStyles(align: esc.PosAlign.center));

    // Item Rows
    for (final item in items) {
      bytes += generator.row([
        esc.PosColumn(text: item.name, width: 6),
        esc.PosColumn(text: '${item.quantity}', width: 2, styles: const esc.PosStyles(align: esc.PosAlign.center)),
        esc.PosColumn(text: '₹${item.total.toStringAsFixed(2)}', width: 4, styles: const esc.PosStyles(align: esc.PosAlign.right)),
      ]);
    }
    bytes += generator.text(dividerChar, styles: const esc.PosStyles(align: esc.PosAlign.center));

    // Totals
    bytes += generator.row([
      esc.PosColumn(text: 'Subtotal:', width: 6),
      esc.PosColumn(text: '₹${subtotal.toStringAsFixed(2)}', width: 6, styles: const esc.PosStyles(align: esc.PosAlign.right)),
    ]);

    if (printGstBreakdown && taxAmount > 0) {
      bytes += generator.row([
        esc.PosColumn(text: 'GST Tax:', width: 6),
        esc.PosColumn(text: '₹${taxAmount.toStringAsFixed(2)}', width: 6, styles: const esc.PosStyles(align: esc.PosAlign.right)),
      ]);
    }

    bytes += generator.text(doubleDivider, styles: const esc.PosStyles(align: esc.PosAlign.center));
    bytes += generator.row([
      esc.PosColumn(
        text: 'GRAND TOTAL:',
        width: 6,
        styles: const esc.PosStyles(bold: true, height: esc.PosTextSize.size2),
      ),
      esc.PosColumn(
        text: '₹${grandTotal.toStringAsFixed(2)}',
        width: 6,
        styles: const esc.PosStyles(bold: true, align: esc.PosAlign.right, height: esc.PosTextSize.size2),
      ),
    ]);
    bytes += generator.text(doubleDivider, styles: const esc.PosStyles(align: esc.PosAlign.center));

    // Payment / UPI Info
    if (upiId != null && upiId.isNotEmpty) {
      bytes += generator.text('UPI ID: $upiId', styles: const esc.PosStyles(align: esc.PosAlign.center));
      bytes += generator.text('Scan & Pay via GPay / PhonePe / Paytm', styles: const esc.PosStyles(align: esc.PosAlign.center));
    }

    // Custom Footer
    final footerText = (receiptFooter != null && receiptFooter.isNotEmpty)
        ? receiptFooter
        : 'Thank You! Visit Again.';
    bytes += generator.text(footerText, styles: const esc.PosStyles(align: esc.PosAlign.center, bold: true));

    // Feed and Cut
    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }
}
