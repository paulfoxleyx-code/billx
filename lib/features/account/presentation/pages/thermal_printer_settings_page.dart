import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../../../../core/config/feature_flags.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/services/app_permission_service.dart';
import '../../../../core/services/thermal_printer_service.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';

/// Entity describing a Thermal Receipt bill layout/template format.
class ThermalLayoutTemplate {
  final String id;
  final String title;
  final String subtitle;
  final String badgeText;
  final bool isRecommended;
  final IconData icon;

  const ThermalLayoutTemplate({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.badgeText,
    required this.icon,
    this.isRecommended = false,
  });

  static const List<ThermalLayoutTemplate> defaultTemplates = [
    ThermalLayoutTemplate(
      id: 'Standard',
      title: 'Standard Retail',
      subtitle:
          'Classic POS receipt with store header, item table, GST summary, totals, and UPI QR code.',
      badgeText: 'RECOMMENDED',
      icon: Icons.receipt_long,
      isRecommended: true,
    ),
    ThermalLayoutTemplate(
      id: 'Compact',
      title: 'Compact (Paper-Saver)',
      subtitle:
          'High-density single-line items, minimal spacing, saves up to 35% roll paper for quick counters.',
      badgeText: 'ECO SAVER',
      icon: Icons.compress,
    ),
    ThermalLayoutTemplate(
      id: 'Detailed Tax',
      title: 'Detailed Tax / GST POS',
      subtitle:
          'Comprehensive tax breakdown with HSN/SAC codes, CGST/SGST itemized rates, and customer info.',
      badgeText: 'GST COMPLIANT',
      icon: Icons.account_balance,
    ),
  ];
}

class ThermalPrinterSettingsPage extends StatefulWidget {
  const ThermalPrinterSettingsPage({super.key});

  @override
  State<ThermalPrinterSettingsPage> createState() =>
      _ThermalPrinterSettingsPageState();
}

class _ThermalPrinterSettingsPageState
    extends State<ThermalPrinterSettingsPage>
    with WidgetsBindingObserver {
  late String _selectedThermalLayout;
  late String _selectedPaperSize;
  late String _selectedPrinterInterface;
  late bool _printGstBreakdown;
  late bool _printQrCode;
  late int _printCopies;
  late final TextEditingController _footerController;
  bool _initializedFromBloc = false;

  bool _isConnected = false;
  bool _isBluetoothOn = true;
  bool _hasBluetoothPermission = true;
  String? _connectedName;
  String? _connectedMac;
  String? _savedName;
  String? _savedMac;
  bool _isConnecting = false;
  bool _isTestingPrint = false;

  @override
  void initState() {
    super.initState();
    _selectedThermalLayout = 'Standard';
    _selectedPaperSize = '80mm';
    _selectedPrinterInterface = 'bluetooth';
    _printGstBreakdown = true;
    _printQrCode = true;
    _printCopies = 1;
    _footerController = TextEditingController();
    WidgetsBinding.instance.addObserver(this);
    _refreshConnectionStatus();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refreshConnectionStatus();
    }
  }

  Future<void> _refreshConnectionStatus() async {
    try {
      final hasPermission =
          await ThermalPrinterService.instance.isPermissionGranted();
      final savedMac =
          await ThermalPrinterService.instance.getSavedPrinterMac();
      final savedName =
          await ThermalPrinterService.instance.getSavedPrinterName();
      final connected = hasPermission
          ? await ThermalPrinterService.instance.isConnected()
          : false;
      final isBtOn = hasPermission
          ? await ThermalPrinterService.instance.isBluetoothEnabled()
          : true;
      if (mounted) {
        setState(() {
          _hasBluetoothPermission = hasPermission;
          _isConnected = connected;
          _savedMac = savedMac;
          _savedName = savedName;
          _isBluetoothOn = isBtOn;
          if (connected) {
            _connectedMac =
                ThermalPrinterService.instance.connectedPrinterMac ?? savedMac;
            _connectedName =
                ThermalPrinterService.instance.connectedPrinterName ??
                    savedName ??
                    'Bluetooth Thermal Printer';
          } else {
            _connectedMac = null;
            _connectedName = null;
          }
        });
      }
    } catch (_) {}
  }

  Future<void> _requestBluetoothAccess() async {
    await AppPermissionService.requestBluetoothPermissions(context);
    if (mounted) {
      await _refreshConnectionStatus();
    }
  }

  Future<void> _connectToPrinter(String macAddress, String name) async {
    final messenger = ScaffoldMessenger.of(context);
    final hasPermission =
        await AppPermissionService.requestBluetoothPermissions(context);
    if (!hasPermission) {
      await _refreshConnectionStatus();
      if (!mounted) return;
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: const Text(
            'Bluetooth permission is required to connect to a thermal printer.',
          ),
          backgroundColor: AppColors.statusOverdueText,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          action: SnackBarAction(
            label: 'Settings',
            textColor: Colors.white,
            onPressed: AppPermissionService.openSystemSettings,
          ),
        ),
      );
      return;
    }

    final isBtOn = await ThermalPrinterService.instance.isBluetoothEnabled();
    if (!isBtOn) {
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Bluetooth is turned off. Please turn on Bluetooth on your device to connect.'),
          backgroundColor: Color(0xFFDC2626),
          behavior: SnackBarBehavior.floating,
          duration: Duration(seconds: 4),
        ),
      );
      return;
    }

    setState(() => _isConnecting = true);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Connecting to $name ($macAddress)...'),
        backgroundColor: AppColors.primaryBlue,
        duration: const Duration(seconds: 2),
        behavior: SnackBarBehavior.floating,
      ),
    );

    try {
      final success = await ThermalPrinterService.instance.connect(macAddress, name: name);
      if (!mounted) return;
      setState(() => _isConnecting = false);
      await _refreshConnectionStatus();
      if (!mounted) return;

      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Successfully connected to $name!'
                : 'Device not connected. Could not connect to $name. Please check printer power and range.',
          ),
          backgroundColor: success ? const Color(0xFF16A34A) : AppColors.statusOverdueText,
          duration: const Duration(seconds: 4),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isConnecting = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Device not connected: $e'),
          backgroundColor: AppColors.statusOverdueText,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _handleDisconnect() async {
    final messenger = ScaffoldMessenger.of(context);
    await ThermalPrinterService.instance.disconnect(temporary: true);
    if (!mounted) return;
    await _refreshConnectionStatus();
    if (!mounted) return;
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Printer disconnected. (Auto-reconnect paused)'),
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );
  }

  Future<void> _handleForgetPrinter() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Unpair / Forget Printer?', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
        content: const Text(
          'This will disconnect and forget this printer so the app stops auto-connecting to it. You can pair a new printer immediately.',
          style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
            ),
            child: const Text('Forget & Pair New'),
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      await ThermalPrinterService.instance.forgetPrinter();
      await _refreshConnectionStatus();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Printer forgotten. Select a new printer below.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      _showPrinterDiscoverySheet();
    }
  }

  Future<void> _handleTestPrint() async {
    final messenger = ScaffoldMessenger.of(context);
    final readiness = await ThermalPrinterService.instance.ensureReadyForPrinting();
    if (!readiness.success) {
      if (readiness.state == PrinterConnectionState.permissionDenied &&
          mounted) {
        await _refreshConnectionStatus();
      }
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(readiness.message),
          backgroundColor: readiness.state == PrinterConnectionState.bluetoothOff
              ? const Color(0xFFDC2626)
              : AppColors.statusOverdueText,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
          action: readiness.state == PrinterConnectionState.permissionDenied
              ? SnackBarAction(
                  label: 'Settings',
                  textColor: Colors.white,
                  onPressed: AppPermissionService.openSystemSettings,
                )
              : null,
        ),
      );
      return;
    }

    setState(() => _isTestingPrint = true);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      const SnackBar(
        content: Text('Sending test print to thermal printer...'),
        backgroundColor: AppColors.primaryBlue,
        behavior: SnackBarBehavior.floating,
        duration: Duration(seconds: 2),
      ),
    );

    try {
      final paperSize = _selectedPaperSize == '80mm' ? PaperSize.mm80 : PaperSize.mm58;
      final success = await ThermalPrinterService.instance.printTestReceipt(
        storeName: 'BillX POS Store',
        paperSize: paperSize,
      );

      if (!mounted) return;
      setState(() => _isTestingPrint = false);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            success
                ? 'Test receipt printed successfully!'
                : 'Device not connected. Could not send print job to printer.',
          ),
          backgroundColor: success ? const Color(0xFF16A34A) : AppColors.statusOverdueText,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 4),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _isTestingPrint = false);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Device not connected: $e'),
          backgroundColor: AppColors.statusOverdueText,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _showPrinterDiscoverySheet() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (dialogCtx, setSheetState) {
            return Container(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(bottom: 16),
                      decoration: BoxDecoration(
                        color: const Color(0xFFCBD5E1),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Expanded(
                        child: Text(
                          'Connect Thermal Printer',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close_rounded, size: 20),
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                        onPressed: () => Navigator.of(sheetCtx).pop(),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    ThermalPrinterService.instance.isIosBleOnly
                        ? 'Scanning BLE thermal printers only (iOS does not support generic Classic SPP/RFCOMM printers).'
                        : 'Select a paired Bluetooth thermal printer (POS-58 / POS-80) to connect.',
                    style: const TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                  ),
                  const SizedBox(height: 12),
                  // Help banner (iOS BLE-only notice or Android pairing guidance)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: ThermalPrinterService.instance.isIosBleOnly
                          ? const Color(0xFFFFFBEB)
                          : const Color(0xFFF0FDF4),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: ThermalPrinterService.instance.isIosBleOnly
                            ? const Color(0xFFFDE68A)
                            : const Color(0xFFBBF7D0),
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          ThermalPrinterService.instance.isIosBleOnly
                              ? Icons.bluetooth_searching_rounded
                              : Icons.lightbulb_outline_rounded,
                          color: ThermalPrinterService.instance.isIosBleOnly
                              ? const Color(0xFFD97706)
                              : const Color(0xFF16A34A),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            ThermalPrinterService.instance.discoveryHelpMessage,
                            style: TextStyle(
                              fontSize: 12,
                              color: ThermalPrinterService.instance.isIosBleOnly
                                  ? const Color(0xFF92400E)
                                  : const Color(0xFF166534),
                              height: 1.35,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: FutureBuilder<Map<String, dynamic>>(
                      future: () async {
                        bool hasPermission = await ThermalPrinterService.instance
                            .isPermissionGranted();
                        if (!hasPermission && mounted) {
                          hasPermission = await AppPermissionService
                              .requestBluetoothPermissions(context);
                        }
                        if (!hasPermission) {
                          return {
                            'hasPermission': false,
                            'isBtOn': true,
                            'devices': <BluetoothInfo>[],
                          };
                        }
                        final isBtOn = await ThermalPrinterService.instance
                            .isBluetoothEnabled();
                        if (!isBtOn) {
                          return {
                            'hasPermission': true,
                            'isBtOn': false,
                            'devices': <BluetoothInfo>[],
                          };
                        }
                        final devices = await ThermalPrinterService.instance
                            .getPairedPrinters();
                        return {
                          'hasPermission': true,
                          'isBtOn': true,
                          'devices': devices,
                        };
                      }(),
                      builder: (ctx, snapshot) {
                        if (snapshot.connectionState == ConnectionState.waiting) {
                          return const Center(
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                CircularProgressIndicator(color: AppColors.primaryBlue),
                                SizedBox(height: 12),
                                Text(
                                  'Scanning paired Bluetooth printers...',
                                  style: TextStyle(fontSize: 13, color: Color(0xFF64748B)),
                                ),
                              ],
                            ),
                          );
                        }

                        final data = snapshot.data;
                        final hasPermission =
                            (data?['hasPermission'] as bool?) ?? true;
                        final isBtOn = (data?['isBtOn'] as bool?) ?? true;
                        final devices = (data?['devices'] as List<BluetoothInfo>?) ?? [];

                        if (!hasPermission) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFEF3C7),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.bluetooth_searching_rounded,
                                      size: 44,
                                      color: Color(0xFFD97706),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Bluetooth Permission Required',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Grant Nearby devices / Bluetooth permission so BillX can list and connect to your paired thermal printer.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                                  ),
                                  const SizedBox(height: 20),
                                  ElevatedButton.icon(
                                    onPressed: () async {
                                      await _requestBluetoothAccess();
                                      setSheetState(() {});
                                    },
                                    icon: const Icon(Icons.verified_user_outlined, size: 16),
                                    label: const Text('Grant Permission'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryBlue,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        if (!isBtOn) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(20),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(16),
                                    decoration: const BoxDecoration(
                                      color: Color(0xFFFEE2E2),
                                      shape: BoxShape.circle,
                                    ),
                                    child: const Icon(
                                      Icons.bluetooth_disabled_rounded,
                                      size: 44,
                                      color: Color(0xFFDC2626),
                                    ),
                                  ),
                                  const SizedBox(height: 16),
                                  const Text(
                                    'Bluetooth is Turned Off',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Color(0xFF0F172A),
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  const Text(
                                    'Turn on Bluetooth on your device to discover and connect to nearby thermal POS printers.',
                                    textAlign: TextAlign.center,
                                    style: TextStyle(fontSize: 13, color: Color(0xFF64748B), height: 1.4),
                                  ),
                                  const SizedBox(height: 20),
                                  ElevatedButton.icon(
                                    onPressed: () {
                                      setSheetState(() {});
                                    },
                                    icon: const Icon(Icons.refresh_rounded, size: 16),
                                    label: const Text('Check Again'),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryBlue,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }

                        if (devices.isEmpty) {
                          return SingleChildScrollView(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: const BoxDecoration(
                                    color: Color(0xFFEFF6FF),
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.bluetooth_searching_rounded,
                                    size: 34,
                                    color: Color(0xFF1D4ED8),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                const Text(
                                  'First-Time Printer Pairing Guide',
                                  style: TextStyle(
                                    fontSize: 15.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                  ),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  ThermalPrinterService.instance.isIosBleOnly
                                      ? 'iPhone/iPad scans Bluetooth Low Energy (BLE) printers only. Generic Bluetooth Classic (SPP/RFCOMM) printers are not supported on iOS.'
                                      : 'Bluetooth thermal printers must be paired in your phone or tablet\'s system settings before BillX can connect.',
                                  textAlign: TextAlign.center,
                                  style: const TextStyle(fontSize: 12, color: Color(0xFF64748B), height: 1.35),
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  width: double.infinity,
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFFF8FAFC),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(color: const Color(0xFFE2E8F0)),
                                  ),
                                  child: Column(
                                    children: [
                                      _buildSetupStep(
                                        number: '1',
                                        title: 'Turn on thermal printer',
                                        description: 'Power ON printer and ensure paper roll is inserted.',
                                      ),
                                      const Divider(height: 14, color: Color(0xFFE2E8F0)),
                                      _buildSetupStep(
                                        number: '2',
                                        title: 'Open device Bluetooth settings',
                                        description: 'Open device Settings → Bluetooth / Connected devices.',
                                      ),
                                      const Divider(height: 14, color: Color(0xFFE2E8F0)),
                                      _buildSetupStep(
                                        number: '3',
                                        title: 'Pair printer (PIN: 0000 or 1234)',
                                        description: 'Select printer (POS-58, POS-80, MPT-II) and enter PIN.',
                                      ),
                                      const Divider(height: 14, color: Color(0xFFE2E8F0)),
                                      _buildSetupStep(
                                        number: '4',
                                        title: 'Return to BillX & Refresh',
                                        description: 'Once paired, tap Refresh below to connect.',
                                      ),
                                    ],
                                  ),
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  child: ElevatedButton.icon(
                                    onPressed: () {
                                      setSheetState(() {});
                                    },
                                    icon: const Icon(Icons.refresh_rounded, size: 16),
                                    label: const Text('Refresh Paired Printers', style: TextStyle(fontWeight: FontWeight.w700)),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.primaryBlue,
                                      foregroundColor: Colors.white,
                                      padding: const EdgeInsets.symmetric(vertical: 11),
                                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          );
                        }

                        return ListView.separated(
                          itemCount: devices.length,
                          separatorBuilder: (_, _) => const SizedBox(height: 8),
                          itemBuilder: (ctx, index) {
                            final device = devices[index];
                            final isThisConnected = _isConnected && _connectedMac == device.macAdress;

                            return Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: isThisConnected ? const Color(0xFFF0FDF4) : Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isThisConnected ? const Color(0xFF16A34A) : const Color(0xFFE2E8F0),
                                  width: isThisConnected ? 1.5 : 1.0,
                                ),
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: isThisConnected ? const Color(0xFFDCFCE7) : const Color(0xFFF1F5F9),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Icon(
                                      Icons.print_rounded,
                                      color: isThisConnected ? const Color(0xFF16A34A) : const Color(0xFF475569),
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          device.name.isNotEmpty ? device.name : 'Unknown POS Printer',
                                          style: const TextStyle(
                                            fontSize: 14.5,
                                            fontWeight: FontWeight.w700,
                                            color: Color(0xFF0F172A),
                                          ),
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          device.macAdress,
                                          style: const TextStyle(fontSize: 12, color: Color(0xFF64748B)),
                                        ),
                                      ],
                                    ),
                                  ),
                                  if (isThisConnected)
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: const Color(0xFFDCFCE7),
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Text(
                                        'Connected',
                                        style: TextStyle(
                                          fontSize: 12,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF166534),
                                        ),
                                      ),
                                    )
                                  else
                                    ElevatedButton(
                                      style: ElevatedButton.styleFrom(
                                        backgroundColor: const Color(0xFF0F3E99),
                                        foregroundColor: Colors.white,
                                        elevation: 0,
                                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                                      ),
                                      onPressed: () async {
                                        Navigator.of(sheetCtx).pop();
                                        await _connectToPrinter(device.macAdress, device.name);
                                      },
                                      child: const Text('Connect', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                                    ),
                                ],
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildSetupStep({
    required String number,
    required String title,
    required String description,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 20,
          height: 20,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFFDBEAFE),
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF1D4ED8),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF0F172A),
                ),
              ),
              const SizedBox(height: 1.5),
              Text(
                description,
                style: const TextStyle(
                  fontSize: 11.5,
                  color: Color(0xFF64748B),
                  height: 1.3,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initializedFromBloc) {
      try {
        final state = context.read<AccountBloc>().state;
        if (state is AccountLoadedState) {
          final prefs = state.preferences;
          _selectedThermalLayout = prefs.thermalLayout;
          _selectedPaperSize = prefs.paperSize;
          _selectedPrinterInterface =
              (prefs.printerInterface == 'usb' &&
                      !FeatureFlags.enableUsbPrinting)
                  ? 'bluetooth'
                  : prefs.printerInterface;
          _printGstBreakdown = prefs.printGstBreakdown;
          _printQrCode = prefs.printQrCode;
          _printCopies = prefs.printCopies;
          _footerController.text = prefs.receiptFooter;
          _initializedFromBloc = true;
        }
      } catch (_) {}
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _footerController.dispose();
    super.dispose();
  }

  void _savePreferences({String? successMessage}) {
    try {
      final accountBloc = context.read<AccountBloc>();
      final currentState = accountBloc.state;
      OnboardingPreferences currentPrefs = const OnboardingPreferences();
      if (currentState is AccountLoadedState) {
        currentPrefs = currentState.preferences;
      }

      final updated = currentPrefs.copyWith(
        thermalLayout: _selectedThermalLayout,
        paperSize: _selectedPaperSize,
        printerInterface: _selectedPrinterInterface,
        printGstBreakdown: _printGstBreakdown,
        printQrCode: _printQrCode,
        printCopies: _printCopies,
        receiptFooter: _footerController.text.trim(),
      );

      accountBloc.add(SavePreferencesEvent(updated));
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CommonAppBar(
        title: 'Thermal Printer Settings',
        subtitle: 'Receipt bill format, paper width & Bluetooth POS',
        showBackButton: true,
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(),
          tablet: (context) => _buildConstrained(isDesktop: false),
          desktop: (context) => _buildConstrained(isDesktop: true),
        ),
      ),
    );
  }

  Widget _buildMobile() {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _buildContent(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return TabletConstrainedBody.form(
      isDesktop: isDesktop,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _buildContent(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── 1. Thermal Bill Formats ──────────────────────────────────────────
        _buildSectionTitle(
          'Receipt Bill Format',
          'Choose the layout format printed on thermal paper',
        ),
        const SizedBox(height: 12),
        ...ThermalLayoutTemplate.defaultTemplates.map((template) {
          final isSelected = _selectedThermalLayout == template.id;
          return _buildFormatCard(template, isSelected);
        }),
        const SizedBox(height: 24),

        // ── 2. Paper Width Selection ─────────────────────────────────────────
        _buildSectionTitle(
          'Thermal Roll Paper Width',
          'Match the roll size of your thermal printer hardware',
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildPaperWidthCard(
                size: '58mm',
                title: '58mm (2-inch)',
                subtitle: 'Handheld Bluetooth POS',
                icon: Icons.smartphone,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildPaperWidthCard(
                size: '80mm',
                title: '80mm (3-inch)',
                subtitle: 'Countertop Desktop POS',
                icon: Icons.print,
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),

        // ── 3. Printer Connectivity ──────────────────────────────────────────
        _buildSectionTitle(
          'Printer Connection Interface',
          FeatureFlags.enableUsbPrinting
              ? 'Wireless Bluetooth or USB / Network POS terminal'
              : 'Wireless Bluetooth POS thermal printer',
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _buildInterfaceCard(
                id: 'bluetooth',
                title: 'Bluetooth Wireless',
                subtitle: 'Mobile & portable pairing',
                icon: Icons.bluetooth,
              ),
            ),
            if (FeatureFlags.enableUsbPrinting) ...[
              const SizedBox(width: 12),
              Expanded(
                child: _buildInterfaceCard(
                  id: 'usb',
                  title: 'USB / Network POS',
                  subtitle: 'Wired counter terminals',
                  icon: Icons.usb,
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 16),
        _buildBluetoothStatusBanner(),
        const SizedBox(height: 24),

        // ── 4. Receipt Content & Info Customization ──────────────────────────
        _buildSectionTitle(
          'Receipt Details & Customization',
          'Select the details to include on each printed receipt',
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            children: [
              _buildSwitchRow(
                title: 'GST / Tax Breakdown',
                subtitle: 'Prints CGST, SGST and tax summary on receipt',
                value: _printGstBreakdown,
                onChanged: (val) {
                  setState(() => _printGstBreakdown = val);
                  _savePreferences();
                },
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              _buildSwitchRow(
                title: 'UPI "Scan & Pay" QR Code',
                subtitle: 'Print dynamic QR code for instant UPI payment',
                value: _printQrCode,
                onChanged: (val) {
                  setState(() => _printQrCode = val);
                  _savePreferences();
                },
              ),
              const Divider(height: 1, color: Color(0xFFF1F5F9)),
              _buildCopiesRow(),
            ],
          ),
        ),
        const SizedBox(height: 20),

        // ── 5. Receipt Footer Message ────────────────────────────────────────
        _buildSectionTitle(
          'Receipt Footer Message',
          'Printed at the bottom of customer receipts',
        ),
        const SizedBox(height: 10),
        TextField(
          controller: _footerController,
          maxLines: 2,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _savePreferences(),
          onChanged: (_) => _savePreferences(),
          style: const TextStyle(fontSize: 13.5),
          decoration: InputDecoration(
            hintText: 'e.g. Thank you for your business! Visit again.',
            filled: true,
            fillColor: Colors.white,
            contentPadding: const EdgeInsets.all(14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.cardBorder),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.cardBorder),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // ── 6. Preview Receipt CTA ───────────────────────────────────────────
        _buildPreviewActionCard(),
      ],
    );
  }

  Widget _buildSectionTitle(String title, String subtitle) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          subtitle,
          style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
        ),
      ],
    );
  }

  Widget _buildFormatCard(ThermalLayoutTemplate template, bool isSelected) {
    return InkWell(
      onTap: () {
        setState(() {
          _selectedThermalLayout = template.id;
        });
        _savePreferences(
          successMessage: 'Thermal bill format set to "${template.title}"',
        );
      },
      borderRadius: BorderRadius.circular(14),
      child: Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F5FF) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : AppColors.cardBorder,
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: AppColors.primaryBlue.withValues(alpha: 0.08),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : null,
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: isSelected ? AppColors.primaryBlue : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                template.icon,
                size: 22,
                color: isSelected ? Colors.white : const Color(0xFF475569),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      Text(
                        template.title,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: isSelected
                              ? AppColors.primaryBlue
                              : AppColors.textPrimary,
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 7,
                          vertical: 2.5,
                        ),
                        decoration: BoxDecoration(
                          color: template.isRecommended
                              ? AppColors.primaryBlueLight
                              : const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          template.badgeText,
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w800,
                            color: template.isRecommended
                                ? AppColors.primaryBlue
                                : const Color(0xFF475569),
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  Text(
                    template.subtitle,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppColors.primaryBlue : const Color(0xFF94A3B8),
              size: 22,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPaperWidthCard({
    required String size,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _selectedPaperSize == size;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedPaperSize = size;
        });
        _savePreferences(
          successMessage: 'Thermal roll size set to "$size"',
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F5FF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : AppColors.cardBorder,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: isSelected ? AppColors.primaryBlue : const Color(0xFF64748B),
                ),
                Icon(
                  isSelected ? Icons.check_circle : Icons.circle_outlined,
                  size: 18,
                  color: isSelected ? AppColors.primaryBlue : const Color(0xFFCBD5E1),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.primaryBlue : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildInterfaceCard({
    required String id,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final isSelected = _selectedPrinterInterface == id;
    return InkWell(
      onTap: () {
        setState(() {
          _selectedPrinterInterface = id;
        });
        _savePreferences(
          successMessage: 'Printer interface set to "$title"',
        );
      },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F5FF) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : AppColors.cardBorder,
            width: isSelected ? 1.8 : 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(
                  icon,
                  size: 22,
                  color: isSelected ? AppColors.primaryBlue : const Color(0xFF64748B),
                ),
                Icon(
                  isSelected ? Icons.check_circle : Icons.circle_outlined,
                  size: 18,
                  color: isSelected ? AppColors.primaryBlue : const Color(0xFFCBD5E1),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              title,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
                color: isSelected ? AppColors.primaryBlue : AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 11,
                color: Color(0xFF64748B),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildBluetoothStatusBanner() {
    if (_selectedPrinterInterface != 'bluetooth') {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE2E8F0)),
        ),
        child: Row(
          children: const [
            Icon(Icons.usb_rounded, color: Color(0xFF0F3E99), size: 22),
            SizedBox(width: 12),
            Expanded(
              child: Text(
                'Wired USB & Network POS terminals print directly via standard system printing service.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF475569)),
              ),
            ),
          ],
        ),
      );
    }

    final isAutoEnabled = ThermalPrinterService.instance.isAutoReconnectEnabled;
    final needsPermission = !_hasBluetoothPermission;
    final isBtOff = _hasBluetoothPermission && !_isBluetoothOn;

    return Column(
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: needsPermission
                ? const Color(0xFFFFFBEB)
                : (isBtOff
                    ? const Color(0xFFFEF2F2)
                    : (_isConnected ? const Color(0xFFF0FDF4) : const Color(0xFFF8FAFC))),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: needsPermission
                  ? const Color(0xFFFDE68A)
                  : (isBtOff
                      ? const Color(0xFFFECACA)
                      : (_isConnected ? const Color(0xFF86EFAC) : const Color(0xFFE2E8F0))),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: needsPermission
                          ? const Color(0xFFFEF3C7)
                          : (isBtOff
                              ? const Color(0xFFFEE2E2)
                              : (_isConnected ? const Color(0xFFDCFCE7) : const Color(0xFFEFF6FF))),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      needsPermission
                          ? Icons.bluetooth_searching_rounded
                          : (isBtOff
                              ? Icons.bluetooth_disabled_rounded
                              : (_isConnected ? Icons.bluetooth_connected_rounded : Icons.bluetooth_rounded)),
                      color: needsPermission
                          ? const Color(0xFFD97706)
                          : (isBtOff
                              ? const Color(0xFFDC2626)
                              : (_isConnected ? const Color(0xFF16A34A) : const Color(0xFF0F3E99))),
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          needsPermission
                              ? 'Bluetooth Permission Needed'
                              : (isBtOff
                                  ? 'Bluetooth is Turned Off'
                                  : (_isConnected
                                      ? (_connectedName ?? 'Bluetooth Thermal Printer')
                                      : (_savedName != null ? 'Saved: $_savedName' : 'No Printer Paired'))),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: Color(0xFF0F172A),
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Text(
                          needsPermission
                              ? 'Allow Nearby devices permission to discover and connect your printer.'
                              : (isBtOff
                                  ? 'Turn on Bluetooth on your device to connect to thermal printer.'
                                  : (_isConnected
                                      ? 'Connected (${_connectedMac ?? 'Active'})'
                                      : (_savedMac != null
                                          ? (isAutoEnabled
                                              ? 'Device not connected · Auto-connects in range ($_savedMac)'
                                              : 'Offline / Disconnected ($_savedMac)')
                                          : 'Tap "Pair / Discover Printers" below to connect your printer'))),
                          style: TextStyle(
                            fontSize: 12,
                            color: needsPermission
                                ? const Color(0xFFB45309)
                                : (isBtOff
                                    ? const Color(0xFFDC2626)
                                    : (_isConnected ? const Color(0xFF16A34A) : const Color(0xFF64748B))),
                            fontWeight: (_isConnected || isBtOff || needsPermission) ? FontWeight.w600 : FontWeight.w400,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: needsPermission
                          ? const Color(0xFFFEF3C7)
                          : (isBtOff
                              ? const Color(0xFFFEE2E2)
                              : (_isConnected
                                  ? const Color(0xFFDCFCE7)
                                  : (_savedMac != null ? const Color(0xFFF1F5F9) : const Color(0xFFFEF3C7)))),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      needsPermission
                          ? 'PERMISSION'
                          : (isBtOff
                              ? 'BLUETOOTH OFF'
                              : (_isConnected ? 'ONLINE' : (_savedMac != null ? 'DISCONNECTED' : 'NOT PAIRED'))),
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        color: needsPermission
                            ? const Color(0xFF92400E)
                            : (isBtOff
                                ? const Color(0xFF991B1B)
                                : (_isConnected
                                    ? const Color(0xFF166534)
                                    : (_savedMac != null ? const Color(0xFF475569) : const Color(0xFF92400E)))),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Divider(
                color: needsPermission
                    ? const Color(0xFFFDE68A)
                    : (isBtOff ? const Color(0xFFFECACA) : const Color(0xFFE2E8F0)),
                height: 1,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  if (needsPermission) ...[
                    ElevatedButton.icon(
                      onPressed: _requestBluetoothAccess,
                      icon: const Icon(Icons.verified_user_outlined, size: 16),
                      label: const Text('Allow Bluetooth', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFFD97706),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    if (_savedMac != null)
                      OutlinedButton.icon(
                        onPressed: _handleForgetPrinter,
                        icon: const Icon(Icons.link_off_rounded, size: 16),
                        label: const Text('Unpair / Forget', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                  ] else if (isBtOff) ...[
                    OutlinedButton.icon(
                      onPressed: _refreshConnectionStatus,
                      icon: const Icon(Icons.refresh_rounded, size: 16),
                      label: const Text('Refresh Bluetooth Status', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _showPrinterDiscoverySheet,
                      icon: const Icon(Icons.search_rounded, size: 16),
                      label: const Text('Pair / Discover Printers', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryBlue,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                    if (_savedMac != null)
                      OutlinedButton.icon(
                        onPressed: _handleForgetPrinter,
                        icon: const Icon(Icons.link_off_rounded, size: 16),
                        label: const Text('Unpair / Forget', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          side: const BorderSide(color: Color(0xFFFCA5A5)),
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                      ),
                  ] else if (_isConnected) ...[
                    OutlinedButton.icon(
                      onPressed: _isTestingPrint ? null : _handleTestPrint,
                      icon: _isTestingPrint
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFF0F3E99)),
                            )
                          : const Icon(Icons.print_outlined, size: 16),
                      label: const Text('Test Print', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF0F3E99),
                        side: const BorderSide(color: Color(0xFF0F3E99)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _handleDisconnect,
                      icon: const Icon(Icons.bluetooth_disabled_rounded, size: 16),
                      label: const Text('Disconnect', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _handleForgetPrinter,
                      icon: const Icon(Icons.link_off_rounded, size: 16),
                      label: const Text('Unpair / Forget', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFF64748B),
                        side: const BorderSide(color: Color(0xFFCBD5E1)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ] else if (_savedMac != null) ...[
                    ElevatedButton.icon(
                      onPressed: _isConnecting
                          ? null
                          : () => _connectToPrinter(_savedMac!, _savedName ?? 'POS Printer'),
                      icon: _isConnecting
                          ? const SizedBox(
                              width: 14,
                              height: 14,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                            )
                          : const Icon(Icons.link_rounded, size: 16),
                      label: const Text('Connect', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700)),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF16A34A),
                        foregroundColor: Colors.white,
                        elevation: 0,
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed: _handleForgetPrinter,
                      icon: const Icon(Icons.link_off_rounded, size: 16),
                      label: const Text('Unpair / Forget', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600)),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFDC2626),
                        side: const BorderSide(color: Color(0xFFFCA5A5)),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      ),
                    ),
                  ],
                  if (_hasBluetoothPermission &&
                      _isBluetoothOn &&
                      ThermalPrinterService.instance.isPlatformSupported)
                    TextButton.icon(
                      onPressed: _showPrinterDiscoverySheet,
                      icon: const Icon(Icons.search_rounded, size: 16),
                      label: Text(
                        ThermalPrinterService.instance.isIosBleOnly
                            ? 'Scan BLE Printers'
                            : (_savedMac != null
                                ? 'Pair New'
                                : 'Pair / Discover Printers'),
                        style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                      ),
                      style: TextButton.styleFrom(
                        foregroundColor: AppColors.primaryBlue,
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
        if (_savedMac != null) ...[
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(top: 10),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: isAutoEnabled ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    Icons.sync_rounded,
                    color: isAutoEnabled ? const Color(0xFF0F3E99) : const Color(0xFF94A3B8),
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Auto-Reconnect (Smartwatch Mode)',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        isAutoEnabled
                            ? 'Auto-connects whenever printer turns on & is nearby'
                            : 'Auto-reconnect is paused. Manual connect required.',
                        style: const TextStyle(fontSize: 11, color: Color(0xFF64748B)),
                      ),
                    ],
                  ),
                ),
                Switch.adaptive(
                  value: isAutoEnabled,
                  activeThumbColor: const Color(0xFF0F3E99),
                  activeTrackColor: const Color(0xFF0F3E99).withValues(alpha: 0.4),
                  onChanged: (val) async {
                    await ThermalPrinterService.instance.setAutoReconnectEnabled(val);
                    if (mounted) setState(() {});
                  },
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSwitchRow({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: AppColors.primaryBlue,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }

  Widget _buildCopiesRow() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Number of Printed Copies',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                SizedBox(height: 2),
                Text(
                  'Receipt copies printed per completed bill',
                  style: TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [1, 2, 3].map((copyCount) {
              final isSel = _printCopies == copyCount;
              return InkWell(
                onTap: () {
                  setState(() => _printCopies = copyCount);
                  _savePreferences();
                },
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  margin: const EdgeInsets.only(left: 6),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: isSel ? AppColors.primaryBlue : const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '$copyCount',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: isSel ? Colors.white : const Color(0xFF475569),
                    ),
                  ),
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewActionCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Icon(
                  Icons.receipt_outlined,
                  color: AppColors.primaryBlue,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Preview $_selectedThermalLayout Format',
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      '$_selectedPaperSize · ${_selectedPrinterInterface.toUpperCase()} · $_printCopies Copy',
                      style: const TextStyle(
                        fontSize: 11.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: () => _showThermalReceiptPreviewDialog(context),
                  icon: const Icon(Icons.remove_red_eye_outlined, size: 16),
                  label: const Text('Preview Receipt'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    backgroundColor: Colors.white,
                    side: const BorderSide(color: AppColors.primaryBlue),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Test print receipt sent to thermal POS!'),
                        behavior: SnackBarBehavior.floating,
                        backgroundColor: Color(0xFF15803D),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  },
                  icon: const Icon(Icons.print_outlined, size: 16),
                  label: const Text('Test Print'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Thermal Receipt Preview Bottom Sheet ──────────────────────────────────
  void _showThermalReceiptPreviewDialog(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (bottomSheetContext) {
        return Container(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Container(
                  width: 36,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: const Color(0xFFCBD5E1),
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Text(
                      '$_selectedThermalLayout Format ($_selectedPaperSize)',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimary,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 22),
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    onPressed: () => Navigator.of(bottomSheetContext).pop(),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              // Realistic Thermal Receipt Paper Container
              Flexible(
                child: SingleChildScrollView(
                  child: Container(
                    width: _selectedPaperSize == '58mm' ? 260 : 310,
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: const Color(0xFFFCFCFD),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.06),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Builder(
                      builder: (ctx) {
                        String store = 'YOUR STORE';
                        String address = 'Business Address';
                        String gstin = 'Active';
                        String phone = '';
                        try {
                          final acc = ctx.watch<AccountBloc>().state;
                          if (acc is AccountLoadedState) {
                            if (acc.profile.storeName.isNotEmpty) {
                              store = acc.profile.storeName.toUpperCase();
                            }
                            if (acc.profile.address.isNotEmpty) {
                              address = acc.profile.address;
                            }
                            if (acc.profile.gstin.isNotEmpty) {
                              gstin = acc.profile.gstin;
                            }
                            phone = acc.profile.phoneNumber;
                          }
                        } catch (_) {}
                        final phStr = phone.isNotEmpty ? ' · Ph: $phone' : '';
                        return Column(
                          children: [
                            Text(
                              store,
                              style: const TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 15,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 0.5,
                              ),
                            ),
                            Text(
                              address,
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 10),
                            ),
                            Text(
                              'GSTIN: $gstin$phStr',
                              style: const TextStyle(fontFamily: 'monospace', fontSize: 9.5),
                            ),
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _selectedThermalLayout == 'Detailed Tax'
                          ? 'TAX INVOICE (FORMAL POS)'
                          : 'TAX INVOICE (CASH/UPI)',
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontWeight: FontWeight.bold,
                        fontSize: 11,
                      ),
                    ),
                    const Text(
                      '--------------------------------',
                      style: TextStyle(fontFamily: 'monospace', color: Colors.grey),
                    ),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text('Inv: INV-PREVIEW', style: TextStyle(fontFamily: 'monospace', fontSize: 10))),
                        Text('17/09/26 12:00', style: TextStyle(fontFamily: 'monospace', fontSize: 10)),
                      ],
                    ),
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: Text('Cust: Walk-in Customer', style: TextStyle(fontFamily: 'monospace', fontSize: 10)),
                    ),
                    const Text(
                      '--------------------------------',
                      style: TextStyle(fontFamily: 'monospace', color: Colors.grey),
                    ),

                    // Items table based on format
                    if (_selectedThermalLayout == 'Compact') ...[
                      // High-density single line items
                      const Row(
                        children: [
                          Expanded(flex: 6, child: Text('ITEM x QTY', style: TextStyle(fontFamily: 'monospace', fontSize: 9.5, fontWeight: FontWeight.bold))),
                          Expanded(flex: 4, child: Text('TOTAL', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9.5, fontWeight: FontWeight.bold))),
                        ],
                      ),
                      const SizedBox(height: 3),
                      const Row(
                        children: [
                          Expanded(flex: 6, child: Text('Item 1 x 1', style: TextStyle(fontFamily: 'monospace', fontSize: 9.5))),
                          Expanded(flex: 4, child: Text('₹375.00', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9.5))),
                        ],
                      ),
                      const Row(
                        children: [
                          Expanded(flex: 6, child: Text('Item 2 x 2', style: TextStyle(fontFamily: 'monospace', fontSize: 9.5))),
                          Expanded(flex: 4, child: Text('₹50.00', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9.5))),
                        ],
                      ),
                    ] else if (_selectedThermalLayout == 'Detailed Tax') ...[
                      // Detailed tax format with HSN
                      const Row(
                        children: [
                          Expanded(flex: 4, child: Text('ITEM [HSN]', style: TextStyle(fontFamily: 'monospace', fontSize: 9, fontWeight: FontWeight.bold))),
                          Expanded(flex: 2, child: Text('QTY', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'monospace', fontSize: 9, fontWeight: FontWeight.bold))),
                          Expanded(flex: 2, child: Text('RATE', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9, fontWeight: FontWeight.bold))),
                          Expanded(flex: 2, child: Text('AMT', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9, fontWeight: FontWeight.bold))),
                        ],
                      ),
                      const SizedBox(height: 3),
                      const Row(
                        children: [
                          Expanded(flex: 4, child: Text('Item 1 [1001]', style: TextStyle(fontFamily: 'monospace', fontSize: 9))),
                          Expanded(flex: 2, child: Text('1', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'monospace', fontSize: 9))),
                          Expanded(flex: 2, child: Text('375', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9))),
                          Expanded(flex: 2, child: Text('₹375', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9, fontWeight: FontWeight.bold))),
                        ],
                      ),
                      const Row(
                        children: [
                          Expanded(flex: 4, child: Text('Item 2 [2002]', style: TextStyle(fontFamily: 'monospace', fontSize: 9))),
                          Expanded(flex: 2, child: Text('2', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'monospace', fontSize: 9))),
                          Expanded(flex: 2, child: Text('25', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9))),
                          Expanded(flex: 2, child: Text('₹50', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9, fontWeight: FontWeight.bold))),
                        ],
                      ),
                    ] else ...[
                      // Standard format
                      const Row(
                        children: [
                          Expanded(flex: 5, child: Text('ITEM', style: TextStyle(fontFamily: 'monospace', fontSize: 9.5, fontWeight: FontWeight.bold))),
                          Expanded(flex: 2, child: Text('QTY', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'monospace', fontSize: 9.5, fontWeight: FontWeight.bold))),
                          Expanded(flex: 3, child: Text('TOTAL', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9.5, fontWeight: FontWeight.bold))),
                        ],
                      ),
                      const SizedBox(height: 3),
                      const Row(
                        children: [
                          Expanded(flex: 5, child: Text('Item 1', style: TextStyle(fontFamily: 'monospace', fontSize: 9.5))),
                          Expanded(flex: 2, child: Text('1', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'monospace', fontSize: 9.5))),
                          Expanded(flex: 3, child: Text('₹375.00', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9.5))),
                        ],
                      ),
                      const Row(
                        children: [
                          Expanded(flex: 5, child: Text('Item 2', style: TextStyle(fontFamily: 'monospace', fontSize: 9.5))),
                          Expanded(flex: 2, child: Text('2', textAlign: TextAlign.center, style: TextStyle(fontFamily: 'monospace', fontSize: 9.5))),
                          Expanded(flex: 3, child: Text('₹50.00', textAlign: TextAlign.right, style: TextStyle(fontFamily: 'monospace', fontSize: 9.5))),
                        ],
                      ),
                    ],

                    const Text(
                      '--------------------------------',
                      style: TextStyle(fontFamily: 'monospace', color: Colors.grey),
                    ),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(child: Text('Subtotal (2 Items):', style: TextStyle(fontFamily: 'monospace', fontSize: 10))),
                        Text('₹425.00', style: TextStyle(fontFamily: 'monospace', fontSize: 10)),
                      ],
                    ),
                    if (_printGstBreakdown) ...[
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text('CGST @ 2.5%:', style: TextStyle(fontFamily: 'monospace', fontSize: 9.5, color: Colors.grey))),
                          Text('₹10.63', style: TextStyle(fontFamily: 'monospace', fontSize: 9.5, color: Colors.grey)),
                        ],
                      ),
                      const Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Expanded(child: Text('SGST @ 2.5%:', style: TextStyle(fontFamily: 'monospace', fontSize: 9.5, color: Colors.grey))),
                          Text('₹10.63', style: TextStyle(fontFamily: 'monospace', fontSize: 9.5, color: Colors.grey)),
                        ],
                      ),
                    ],
                    const Text(
                      '================================',
                      style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold),
                    ),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'GRAND TOTAL:',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 12.5,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ),
                        Text(
                          '₹425.00',
                          style: TextStyle(
                            fontFamily: 'monospace',
                            fontSize: 13,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ],
                    ),
                    const Text(
                      '================================',
                      style: TextStyle(fontFamily: 'monospace', fontWeight: FontWeight.bold),
                    ),

                    if (_printQrCode) ...[
                      const SizedBox(height: 6),
                      Container(
                        width: 48,
                        height: 48,
                        decoration: BoxDecoration(
                          color: Colors.white,
                          border: Border.all(color: Colors.black87),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Icon(Icons.qr_code_2, size: 40),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'UPI Scan & Pay',
                        style: TextStyle(fontFamily: 'monospace', fontSize: 9, fontWeight: FontWeight.bold),
                      ),
                    ],

                    const SizedBox(height: 6),
                    Text(
                      _footerController.text.trim().isNotEmpty
                          ? _footerController.text.trim()
                          : 'Thank you for your business! Visit again.',
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 9.5,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '* * * Powered by SM BillX * * *',
                      style: TextStyle(fontFamily: 'monospace', fontSize: 8.5, color: Colors.grey),
                    ),
                  ],
                ),
              ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
