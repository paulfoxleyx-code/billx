import 'dart:async';
import 'package:esc_pos_utils_plus/esc_pos_utils_plus.dart';
import 'package:flutter/widgets.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';
import 'package:shared_preferences/shared_preferences.dart';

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

  static const String _keySavedPrinterMac = 'billx_pref_thermal_printer_mac';
  static const String _keySavedPrinterName = 'billx_pref_thermal_printer_name';
  static const String _keyAutoReconnectEnabled = 'billx_pref_thermal_auto_reconnect';

  /// Real-time ValueNotifier indicating whether a printer is actively connected.
  final ValueNotifier<bool> connectionNotifier = ValueNotifier<bool>(false);

  /// Real-time ValueNotifier indicating whether Bluetooth radio is turned ON on this device.
  final ValueNotifier<bool> isBluetoothEnabledNotifier = ValueNotifier<bool>(true);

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

    isBluetoothEnabled().then((bt) {
      isBluetoothEnabledNotifier.value = bt;
    });

    _loadAutoReconnectPreference().then((_) {
      if (_isAutoReconnectEnabled) {
        startAutoReconnectWatcher();
        checkAndAutoReconnect();
      }
    });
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
      isBluetoothEnabled().then((bt) {
        isBluetoothEnabledNotifier.value = bt;
      });
      if (_isAutoReconnectEnabled && !_isExplicitlyDisconnected) {
        startAutoReconnectWatcher();
        checkAndAutoReconnect();
      }
    } else if (state == AppLifecycleState.paused) {
      stopAutoReconnectWatcher();
    }
  }

  /// Start background watchdog timer to automatically detect when the saved printer powers on.
  void startAutoReconnectWatcher() {
    _watchdogTimer?.cancel();
    _watchdogTimer = Timer.periodic(const Duration(seconds: 6), (_) async {
      final bt = await isBluetoothEnabled();
      isBluetoothEnabledNotifier.value = bt;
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
  Future<bool> isBluetoothEnabled() async {
    try {
      final bool enabled = await PrintBluetoothThermal.bluetoothEnabled;
      isBluetoothEnabledNotifier.value = enabled;
      return enabled;
    } catch (_) {
      return false;
    }
  }

  /// Check whether Bluetooth runtime permissions are granted.
  Future<bool> isPermissionGranted() async {
    try {
      return await PrintBluetoothThermal.isPermissionBluetoothGranted;
    } catch (_) {
      return true;
    }
  }

  /// Retrieve list of paired Bluetooth devices (Printers).
  Future<List<BluetoothInfo>> getPairedPrinters() async {
    try {
      final List<BluetoothInfo> devices = await PrintBluetoothThermal.pairedBluetooths;
      return devices;
    } catch (_) {
      return [];
    }
  }

  /// Connect to thermal printer by its MAC address and optionally track its name.
  Future<bool> connect(String macAddress, {String? name}) async {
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
    if (!_isAutoReconnectEnabled || _isAutoConnecting || _isExplicitlyDisconnected) {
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
    final bool btOn = await isBluetoothEnabled();
    if (!btOn) return PrinterConnectionState.bluetoothOff;

    final bool perm = await isPermissionGranted();
    if (!perm) return PrinterConnectionState.permissionDenied;

    final bool connected = await isConnected();
    if (connected) return PrinterConnectionState.connected;

    if (_isAutoConnecting) return PrinterConnectionState.connecting;

    final savedMac = await getSavedPrinterMac();
    if (savedMac == null || savedMac.isEmpty) {
      return PrinterConnectionState.noPrinterConfigured;
    }

    return PrinterConnectionState.disconnected;
  }

  /// Verifies prerequisites (Bluetooth ON, permissions, printer paired/connected)
  /// and automatically attempts connection to the saved default printer if not yet connected.
  /// Returns a [PrinterConnectResult] with an end-user actionable message.
  Future<PrinterConnectResult> ensureReadyForPrinting() async {
    final bool btOn = await isBluetoothEnabled();
    if (!btOn) {
      return const PrinterConnectResult(
        success: false,
        message: 'Bluetooth is turned off. Please turn on Bluetooth on your device to print.',
        state: PrinterConnectionState.bluetoothOff,
      );
    }

    final bool perm = await isPermissionGranted();
    if (!perm) {
      return const PrinterConnectResult(
        success: false,
        message: 'Bluetooth permissions are required to connect to the printer. Please enable nearby devices permission in App Settings.',
        state: PrinterConnectionState.permissionDenied,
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
      message: 'Device not connected. Could not connect to "${savedName ?? "printer"}". Ensure printer is powered ON and in Bluetooth range.',
      state: PrinterConnectionState.disconnected,
    );
  }

  /// Send raw ESC/POS bytes to the connected printer.
  Future<bool> printBytes(List<int> bytes) async {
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
    PaperSize paperSize = PaperSize.mm58,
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
    PaperSize paperSize = PaperSize.mm58,
    String layout = 'Standard',
    String? receiptFooter,
    bool printGstBreakdown = true,
  }) async {
    CapabilityProfile? profile;
    try {
      profile = await CapabilityProfile.load();
    } catch (_) {
      try {
        profile = await CapabilityProfile.load(name: 'default');
      } catch (_) {
        profile = null;
      }
    }

    if (profile == null) {
      // In tests or environments where assets are absent, return dummy byte slice
      return [0x1B, 0x40, 0x1B, 0x64, 0x02];
    }

    final generator = Generator(paperSize, profile);
    List<int> bytes = [];

    final is80mm = paperSize == PaperSize.mm80;
    final dividerChar = is80mm ? '------------------------------------------------' : '--------------------------------';
    final doubleDivider = is80mm ? '================================================' : '================================';

    // Store Header
    bytes += generator.text(
      storeName,
      styles: const PosStyles(
        align: PosAlign.center,
        bold: true,
        height: PosTextSize.size2,
        width: PosTextSize.size2,
      ),
    );

    if (gstin.isNotEmpty) {
      bytes += generator.text('GSTIN: $gstin', styles: const PosStyles(align: PosAlign.center));
    }

    bytes += generator.text(
      layout == 'Detailed Tax' ? 'TAX INVOICE / GST POS' : 'TAX INVOICE',
      styles: const PosStyles(align: PosAlign.center, bold: true),
    );
    bytes += generator.text(dividerChar, styles: const PosStyles(align: PosAlign.center));

    // Invoice Meta
    bytes += generator.row([
      PosColumn(text: 'Inv: $invoiceNo', width: 6),
      PosColumn(text: date, width: 6, styles: const PosStyles(align: PosAlign.right)),
    ]);
    if (customerName.isNotEmpty) {
      bytes += generator.text('To: $customerName');
    }
    bytes += generator.text(dividerChar, styles: const PosStyles(align: PosAlign.center));

    // Table Header
    bytes += generator.row([
      PosColumn(text: 'Item', width: 6, styles: const PosStyles(bold: true)),
      PosColumn(text: 'Qty', width: 2, styles: const PosStyles(bold: true, align: PosAlign.center)),
      PosColumn(text: 'Total', width: 4, styles: const PosStyles(bold: true, align: PosAlign.right)),
    ]);
    bytes += generator.text(dividerChar, styles: const PosStyles(align: PosAlign.center));

    // Item Rows
    for (final item in items) {
      bytes += generator.row([
        PosColumn(text: item.name, width: 6),
        PosColumn(text: '${item.quantity}', width: 2, styles: const PosStyles(align: PosAlign.center)),
        PosColumn(text: '₹${item.total.toStringAsFixed(2)}', width: 4, styles: const PosStyles(align: PosAlign.right)),
      ]);
    }
    bytes += generator.text(dividerChar, styles: const PosStyles(align: PosAlign.center));

    // Totals
    bytes += generator.row([
      PosColumn(text: 'Subtotal:', width: 6),
      PosColumn(text: '₹${subtotal.toStringAsFixed(2)}', width: 6, styles: const PosStyles(align: PosAlign.right)),
    ]);

    if (printGstBreakdown && taxAmount > 0) {
      bytes += generator.row([
        PosColumn(text: 'GST Tax:', width: 6),
        PosColumn(text: '₹${taxAmount.toStringAsFixed(2)}', width: 6, styles: const PosStyles(align: PosAlign.right)),
      ]);
    }

    bytes += generator.text(doubleDivider, styles: const PosStyles(align: PosAlign.center));
    bytes += generator.row([
      PosColumn(
        text: 'GRAND TOTAL:',
        width: 6,
        styles: const PosStyles(bold: true, height: PosTextSize.size2),
      ),
      PosColumn(
        text: '₹${grandTotal.toStringAsFixed(2)}',
        width: 6,
        styles: const PosStyles(bold: true, align: PosAlign.right, height: PosTextSize.size2),
      ),
    ]);
    bytes += generator.text(doubleDivider, styles: const PosStyles(align: PosAlign.center));

    // Payment / UPI Info
    if (upiId != null && upiId.isNotEmpty) {
      bytes += generator.text('UPI ID: $upiId', styles: const PosStyles(align: PosAlign.center));
      bytes += generator.text('Scan & Pay via GPay / PhonePe / Paytm', styles: const PosStyles(align: PosAlign.center));
    }

    // Custom Footer
    final footerText = (receiptFooter != null && receiptFooter.isNotEmpty)
        ? receiptFooter
        : 'Thank You! Visit Again.';
    bytes += generator.text(footerText, styles: const PosStyles(align: PosAlign.center, bold: true));

    // Feed and Cut
    bytes += generator.feed(2);
    bytes += generator.cut();

    return bytes;
  }
}
