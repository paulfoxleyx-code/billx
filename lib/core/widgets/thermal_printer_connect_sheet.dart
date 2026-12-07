import 'package:flutter/material.dart';
import 'package:print_bluetooth_thermal/print_bluetooth_thermal.dart';

import '../constants/app_colors.dart';
import '../services/app_permission_service.dart';
import '../services/thermal_printer_service.dart';

/// Outcome returned when [showThermalPrinterConnectSheet] closes.
enum ThermalConnectSheetResult {
  /// Sheet dismissed without completing a print job or new connection change.
  dismissed,

  /// Printer was connected (or confirmed connected) without running a print job.
  connected,

  /// A print or test-print job succeeded from within the sheet.
  printed,

  /// User opted to view the digital receipt preview instead of printing now.
  previewRequested,

  /// User opted to open full Thermal Printer Settings.
  settingsRequested,
}

/// Animated pulsing halo beacon that highlights Bluetooth/printer readiness
/// states using bounded multi-wave ripples so tests settle cleanly.
class ThermalPulseBeacon extends StatefulWidget {
  final IconData icon;
  final Color color;
  final Color backgroundColor;
  final double size;
  final bool animate;
  final Object? pulseKey;

  const ThermalPulseBeacon({
    super.key,
    required this.icon,
    required this.color,
    required this.backgroundColor,
    this.size = 64,
    this.animate = true,
    this.pulseKey,
  });

  @override
  State<ThermalPulseBeacon> createState() => _ThermalPulseBeaconState();
}

class _ThermalPulseBeaconState extends State<ThermalPulseBeacon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  int _completedWaves = 0;

  static const int _maxWaves = 2;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    )..addStatusListener(_handleStatusChanged);

    if (widget.animate) {
      _startPulse();
    }
  }

  @override
  void didUpdateWidget(covariant ThermalPulseBeacon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.animate &&
        (oldWidget.pulseKey != widget.pulseKey ||
            (!oldWidget.animate && widget.animate))) {
      _startPulse();
    } else if (!widget.animate && _controller.isAnimating) {
      _controller.stop();
    }
  }

  void _startPulse() {
    _completedWaves = 0;
    _controller.forward(from: 0);
  }

  void _handleStatusChanged(AnimationStatus status) {
    if (!mounted) return;
    if (status == AnimationStatus.completed) {
      _completedWaves++;
      if (_completedWaves < _maxWaves && widget.animate) {
        _controller.forward(from: 0);
      } else {
        _controller.value = 0;
      }
    }
  }

  @override
  void dispose() {
    _controller.removeStatusListener(_handleStatusChanged);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final outerSize = widget.size + 28;
    return SizedBox(
      width: outerSize,
      height: outerSize,
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, child) {
          final progress = _controller.value;
          final showRipple = _controller.isAnimating || progress > 0;
          final ringScale = 1.0 + (0.38 * progress);
          final ringOpacity = showRipple ? (0.36 * (1.0 - progress)) : 0.0;

          return Stack(
            alignment: Alignment.center,
            children: [
              if (ringOpacity > 0.005)
                Transform.scale(
                  scale: ringScale,
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: widget.color.withValues(alpha: ringOpacity),
                    ),
                  ),
                ),
              child!,
            ],
          );
        },
        child: Container(
          width: widget.size,
          height: widget.size,
          decoration: BoxDecoration(
            color: widget.backgroundColor,
            shape: BoxShape.circle,
            border: Border.all(
              color: widget.color.withValues(alpha: 0.25),
              width: 1.5,
            ),
          ),
          child: Icon(
            widget.icon,
            color: widget.color,
            size: widget.size * 0.48,
          ),
        ),
      ),
    );
  }
}

/// Platform compatibility strip explaining supported thermal printer protocols
/// inside the app.
class ThermalPrinterAppSupportBanner extends StatelessWidget {
  final bool compact;

  const ThermalPrinterAppSupportBanner({
    super.key,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final service = ThermalPrinterService.instance;
    final isIos = service.isIosBleOnly;
    final isSupported = service.isPlatformSupported;

    final Color bg = isIos
        ? const Color(0xFFFFFBEB)
        : (isSupported ? const Color(0xFFEFF6FF) : const Color(0xFFF1F5F9));
    final Color border = isIos
        ? const Color(0xFFFDE68A)
        : (isSupported ? const Color(0xFFBFDBFE) : const Color(0xFFE2E8F0));
    final Color accent = isIos
        ? const Color(0xFFB45309)
        : (isSupported ? AppColors.primaryBlue : const Color(0xFF475569));

    return Container(
      key: const ValueKey('bt_sheet_support_banner'),
      width: double.infinity,
      padding: EdgeInsets.all(compact ? 10 : 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Icon(
              isIos ? Icons.bluetooth_searching_rounded : Icons.verified_rounded,
              color: accent,
              size: 16,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'App Support',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                        color: accent,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.78),
                          borderRadius: BorderRadius.circular(5),
                        ),
                        child: Text(
                          service.platformSupportBadge,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: accent,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  service.discoveryHelpMessage,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF475569),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive collapsible 4-step walkthrough showing first-time merchants how
/// pairing and thermal printing work inside BillX and system Bluetooth settings.
class FirstTimePrinterGuideCard extends StatelessWidget {
  final bool isExpanded;
  final bool isFirstTimeHighlight;
  final VoidCallback onToggleExpanded;
  final VoidCallback? onOpenBluetoothSettings;
  final VoidCallback? onMarkDone;

  const FirstTimePrinterGuideCard({
    super.key,
    required this.isExpanded,
    this.isFirstTimeHighlight = false,
    required this.onToggleExpanded,
    this.onOpenBluetoothSettings,
    this.onMarkDone,
  });

  @override
  Widget build(BuildContext context) {
    final isIos = ThermalPrinterService.instance.isIosBleOnly;

    return AnimatedContainer(
      key: const ValueKey('bt_first_time_guide_card'),
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: double.infinity,
      decoration: BoxDecoration(
        color: isExpanded ? const Color(0xFFF8FAFC) : Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isFirstTimeHighlight && isExpanded
              ? const Color(0xFF93C5FD)
              : const Color(0xFFE2E8F0),
          width: isFirstTimeHighlight && isExpanded ? 1.3 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            key: const ValueKey('bt_guide_toggle_btn'),
            onTap: onToggleExpanded,
            borderRadius: BorderRadius.circular(14),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: const Icon(
                      Icons.menu_book_rounded,
                      color: AppColors.primaryBlue,
                      size: 18,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            const Flexible(
                              child: Text(
                                'First-Time Printer Pairing Guide',
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: Color(0xFF0F172A),
                                ),
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            if (isFirstTimeHighlight) ...[
                              const SizedBox(width: 6),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDBEAFE),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: const Text(
                                  'START HERE',
                                  style: TextStyle(
                                    fontSize: 9,
                                    fontWeight: FontWeight.w800,
                                    color: AppColors.primaryBlue,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 2),
                        Text(
                          isExpanded
                              ? 'Follow these steps to pair & start printing receipts'
                              : 'Tap to see how Bluetooth pairing & printing works',
                          style: const TextStyle(
                            fontSize: 11.5,
                            color: Color(0xFF64748B),
                          ),
                        ),
                      ],
                    ),
                  ),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0.0,
                    duration: const Duration(milliseconds: 220),
                    child: const Icon(
                      Icons.keyboard_arrow_down_rounded,
                      color: Color(0xFF475569),
                    ),
                  ),
                ],
              ),
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 240),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: !isExpanded
                ? const SizedBox.shrink()
                : Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Divider(height: 1, color: Color(0xFFE2E8F0)),
                        const SizedBox(height: 12),
                        _GuideStepTile(
                          number: '1',
                          title: 'Turn on thermal printer',
                          description:
                              'Power ON printer and ensure a 58mm or 80mm thermal paper roll is inserted.',
                        ),
                        const SizedBox(height: 10),
                        _GuideStepTile(
                          number: '2',
                          title: isIos
                              ? 'Enable Bluetooth on iPhone/iPad'
                              : 'Open device Bluetooth settings',
                          description: isIos
                              ? 'Keep your BLE thermal printer nearby and powered ON for discovery.'
                              : 'Open phone Settings → Bluetooth / Connected devices to pair first.',
                        ),
                        const SizedBox(height: 10),
                        _GuideStepTile(
                          number: '3',
                          title: 'Pair printer (PIN: 0000 or 1234)',
                          description: isIos
                              ? 'Verify your printer supports Bluetooth Low Energy (BLE).'
                              : 'Select printer (POS-58, POS-80, MPT-II) and enter PIN if prompted.',
                        ),
                        const SizedBox(height: 10),
                        _GuideStepTile(
                          number: '4',
                          title: 'Return to BillX & Connect / Print',
                          description:
                              'Tap Scan or Connect on your printer in BillX to print right away.',
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            if (onOpenBluetoothSettings != null)
                              OutlinedButton.icon(
                                key: const ValueKey('bt_guide_open_settings_btn'),
                                onPressed: onOpenBluetoothSettings,
                                icon: const Icon(
                                  Icons.settings_bluetooth_rounded,
                                  size: 16,
                                ),
                                label: const Text(
                                  'Open Bluetooth Settings',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.primaryBlue,
                                  side: const BorderSide(
                                    color: AppColors.primaryBlueBorder,
                                  ),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 12,
                                    vertical: 8,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                ),
                              ),
                            if (onMarkDone != null && isFirstTimeHighlight)
                              TextButton.icon(
                                key: const ValueKey('bt_guide_got_it_btn'),
                                onPressed: onMarkDone,
                                icon: const Icon(Icons.check_rounded, size: 16),
                                label: const Text(
                                  'Got It',
                                  style: TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                style: TextButton.styleFrom(
                                  foregroundColor: const Color(0xFF16A34A),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 8,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}

class _GuideStepTile extends StatelessWidget {
  final String number;
  final String title;
  final String description;

  const _GuideStepTile({
    required this.number,
    required this.title,
    required this.description,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: const BoxDecoration(
            color: Color(0xFFDBEAFE),
            shape: BoxShape.circle,
          ),
          child: Text(
            number,
            style: const TextStyle(
              fontSize: 11,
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
                  height: 1.32,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Opens the unified interactive Bluetooth & thermal printer setup bottom
/// sheet for turning Bluetooth on, reviewing app support and the first-time
/// pairing guide, searching/connecting a device, and printing immediately.
Future<ThermalConnectSheetResult> showThermalPrinterConnectSheet(
  BuildContext context, {
  String title = 'Connect Thermal Printer',
  String? contextNotice,
  String primaryPrintLabel = 'Print Now',
  Future<bool> Function()? onPrintNow,
  VoidCallback? onPreviewReceipt,
  VoidCallback? onOpenSettings,
  VoidCallback? onConnectionChanged,
  bool? initialGuideExpanded,
}) async {
  final result = await showModalBottomSheet<ThermalConnectSheetResult>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (ctx) => _ThermalPrinterConnectSheetBody(
      title: title,
      contextNotice: contextNotice,
      primaryPrintLabel: primaryPrintLabel,
      onPrintNow: onPrintNow,
      hasPreviewFallback: onPreviewReceipt != null,
      hasSettingsShortcut: onOpenSettings != null,
      onConnectionChanged: onConnectionChanged,
      initialGuideExpanded: initialGuideExpanded,
    ),
  );
  final resolved = result ?? ThermalConnectSheetResult.dismissed;
  if (resolved == ThermalConnectSheetResult.previewRequested) {
    onPreviewReceipt?.call();
  } else if (resolved == ThermalConnectSheetResult.settingsRequested) {
    onOpenSettings?.call();
  }
  return resolved;
}

class _ThermalPrinterConnectSheetBody extends StatefulWidget {
  final String title;
  final String? contextNotice;
  final String primaryPrintLabel;
  final Future<bool> Function()? onPrintNow;
  final bool hasPreviewFallback;
  final bool hasSettingsShortcut;
  final VoidCallback? onConnectionChanged;
  final bool? initialGuideExpanded;

  const _ThermalPrinterConnectSheetBody({
    required this.title,
    this.contextNotice,
    required this.primaryPrintLabel,
    this.onPrintNow,
    this.hasPreviewFallback = false,
    this.hasSettingsShortcut = false,
    this.onConnectionChanged,
    this.initialGuideExpanded,
  });

  @override
  State<_ThermalPrinterConnectSheetBody> createState() =>
      _ThermalPrinterConnectSheetBodyState();
}

class _ThermalPrinterConnectSheetBodyState
    extends State<_ThermalPrinterConnectSheetBody>
    with WidgetsBindingObserver {
  final ThermalPrinterService _printerService = ThermalPrinterService.instance;
  final TextEditingController _searchController = TextEditingController();

  bool _isLoading = true;
  bool _hasPermission = true;
  bool _isPermissionPermanentlyDenied = false;
  bool _isBluetoothOn = true;
  bool _isConnected = false;
  bool _isEnablingBluetooth = false;
  bool _isPrintingNow = false;
  String? _connectingMac;
  String? _savedMac;
  String? _savedName;
  String? _connectedMac;
  String? _connectedName;
  List<BluetoothInfo> _devices = const [];
  String _searchQuery = '';
  String? _inlineFeedback;
  bool _inlineFeedbackIsError = false;
  bool _hasSeenGuide = true;
  bool _isGuideExpanded = false;
  int _scanSequence = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeSheet();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _searchController.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refreshState(clearFeedback: false);
    }
  }

  Future<void> _initializeSheet() async {
    final seenGuide = await _printerService.hasSeenFirstTimeGuide();
    if (!mounted) return;
    setState(() {
      _hasSeenGuide = seenGuide;
      _isGuideExpanded = widget.initialGuideExpanded ?? !seenGuide;
    });
    await _refreshState(clearFeedback: true);
  }

  Future<void> _refreshState({bool clearFeedback = true}) async {
    if (!mounted) return;
    setState(() {
      _isLoading = true;
      _scanSequence++;
      if (clearFeedback) {
        _inlineFeedback = null;
      }
    });

    if (!_printerService.isPlatformSupported) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasPermission = true;
        _isBluetoothOn = false;
        _isConnected = false;
        _devices = const [];
      });
      return;
    }

    var hasPerm = await _printerService.isPermissionGranted();
    var permDeniedForever = false;
    if (!hasPerm) {
      permDeniedForever = await _printerService.isPermissionPermanentlyDenied();
    }

    final savedMac = await _printerService.getSavedPrinterMac();
    final savedName = await _printerService.getSavedPrinterName();

    if (!hasPerm) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasPermission = false;
        _isPermissionPermanentlyDenied = permDeniedForever;
        _isBluetoothOn = false;
        _isConnected = false;
        _savedMac = savedMac;
        _savedName = savedName;
        _devices = const [];
      });
      return;
    }

    final btOn = await _printerService.isBluetoothEnabled();
    if (!btOn) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _hasPermission = true;
        _isPermissionPermanentlyDenied = false;
        _isBluetoothOn = false;
        _isConnected = false;
        _savedMac = savedMac;
        _savedName = savedName;
        _devices = const [];
      });
      return;
    }

    final connected = await _printerService.isConnected();
    final devices = await _printerService.getPairedPrinters();

    if (!mounted) return;
    setState(() {
      _isLoading = false;
      _hasPermission = true;
      _isPermissionPermanentlyDenied = false;
      _isBluetoothOn = true;
      _isConnected = connected;
      _savedMac = savedMac;
      _savedName = savedName;
      _connectedMac =
          connected ? (_printerService.connectedPrinterMac ?? savedMac) : null;
      _connectedName = connected
          ? (_printerService.connectedPrinterName ??
              savedName ??
              'Bluetooth Thermal Printer')
          : null;
      _devices = devices;
      if (devices.isEmpty && !_hasSeenGuide && widget.initialGuideExpanded == null) {
        _isGuideExpanded = true;
      }
    });
  }

  Future<void> _handleGrantPermission() async {
    final granted = await AppPermissionService.requestBluetoothPermissions(
      context,
    );
    if (!mounted) return;
    if (granted) {
      widget.onConnectionChanged?.call();
      await _refreshState();
    } else {
      final permanentlyDenied =
          await _printerService.isPermissionPermanentlyDenied();
      if (!mounted) return;
      setState(() {
        _isPermissionPermanentlyDenied = permanentlyDenied;
        _inlineFeedback =
            'Allow Nearby devices / Bluetooth access to search and connect to your thermal printer.';
        _inlineFeedbackIsError = true;
      });
    }
  }

  Future<void> _handleTurnOnBluetooth() async {
    if (_isEnablingBluetooth) return;
    setState(() {
      _isEnablingBluetooth = true;
      _inlineFeedback = null;
    });

    final enabled = await _printerService.requestEnableBluetooth();
    if (!mounted) return;

    setState(() {
      _isEnablingBluetooth = false;
    });

    if (enabled) {
      widget.onConnectionChanged?.call();
      await _refreshState();
    } else {
      final hasPerm = await _printerService.isPermissionGranted();
      if (!mounted) return;
      if (!hasPerm) {
        await _refreshState(clearFeedback: false);
        return;
      }
      setState(() {
        _inlineFeedback = _printerService.isIosBleOnly
            ? 'Open iPhone Settings or Control Center to switch Bluetooth ON, then tap Check Again.'
            : 'Bluetooth was not enabled. Tap Turn On Bluetooth again or enable it in Bluetooth Settings.';
        _inlineFeedbackIsError = true;
      });
    }
  }

  Future<void> _handleOpenBluetoothSettings() async {
    final opened = await _printerService.openBluetoothSettings();
    if (!mounted) return;
    if (!opened) {
      setState(() {
        _inlineFeedback =
            'Could not open Bluetooth settings automatically. Please open your device Settings → Bluetooth.';
        _inlineFeedbackIsError = true;
      });
    }
  }

  Future<void> _handleConnectDevice(
    String mac,
    String name, {
    bool printAfterConnect = false,
  }) async {
    if (_connectingMac != null || _isPrintingNow) return;
    setState(() {
      _connectingMac = mac;
      _inlineFeedback = 'Connecting to $name...';
      _inlineFeedbackIsError = false;
    });

    final ok = await _printerService.connect(mac, name: name);
    if (!mounted) return;

    if (!ok) {
      setState(() {
        _connectingMac = null;
        _inlineFeedback = _printerService.isIosBleOnly
            ? 'Could not connect to "$name". Ensure it is a supported BLE printer and powered ON.'
            : 'Could not connect to "$name". Check that the printer is powered ON and within range.';
        _inlineFeedbackIsError = true;
      });
      return;
    }

    await _printerService.markFirstTimeGuideSeen();
    widget.onConnectionChanged?.call();
    if (!mounted) return;
    setState(() {
      _connectingMac = null;
      _isConnected = true;
      _connectedMac = mac;
      _connectedName = name;
      _savedMac = mac;
      _savedName = name;
      _hasSeenGuide = true;
      _scanSequence++;
      _inlineFeedback = 'Connected to $name!';
      _inlineFeedbackIsError = false;
    });

    if (printAfterConnect && widget.onPrintNow != null) {
      await _handleRunPrintNow();
    }
  }

  Future<void> _handleDisconnectDevice() async {
    await _printerService.disconnect(temporary: true);
    widget.onConnectionChanged?.call();
    if (!mounted) return;
    setState(() {
      _isConnected = false;
      _connectedMac = null;
      _connectedName = null;
      _inlineFeedback = 'Disconnected from printer.';
      _inlineFeedbackIsError = false;
    });
  }

  Future<void> _handleRunPrintNow() async {
    if (widget.onPrintNow == null || _isPrintingNow) return;
    setState(() {
      _isPrintingNow = true;
      _inlineFeedback = 'Sending job to ${_connectedName ?? "thermal printer"}...';
      _inlineFeedbackIsError = false;
    });

    bool printed = false;
    try {
      printed = await widget.onPrintNow!();
    } catch (_) {
      printed = false;
    }

    if (!mounted) return;
    if (printed) {
      Navigator.of(context).pop(ThermalConnectSheetResult.printed);
      return;
    }

    setState(() {
      _isPrintingNow = false;
      _inlineFeedback =
          'Could not complete thermal print. Make sure the printer is powered ON, loaded with paper, and in range.';
      _inlineFeedbackIsError = true;
    });
  }

  Future<void> _handleMarkGuideSeen() async {
    await _printerService.markFirstTimeGuideSeen();
    if (!mounted) return;
    setState(() {
      _hasSeenGuide = true;
      _isGuideExpanded = false;
    });
  }

  List<BluetoothInfo> get _filteredDevices {
    final q = _searchQuery.trim().toLowerCase();
    if (q.isEmpty) return _devices;
    return _devices
        .where(
          (d) =>
              d.name.toLowerCase().contains(q) ||
              d.macAdress.toLowerCase().contains(q),
        )
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    final maxHeight = MediaQuery.of(context).size.height * 0.86;
    return Container(
      key: const ValueKey('thermal_printer_connect_sheet'),
      constraints: BoxConstraints(maxHeight: maxHeight),
      padding: EdgeInsets.fromLTRB(
        20,
        14,
        20,
        20 + MediaQuery.of(context).viewInsets.bottom,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 40,
            height: 4,
            margin: const EdgeInsets.only(bottom: 14),
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _isBluetoothOn && _hasPermission
                          ? (_isConnected
                              ? 'Ready to print thermal receipts'
                              : 'Search & connect a Bluetooth thermal printer')
                          : 'Turn on Bluetooth & check printer readiness',
                      style: const TextStyle(
                        fontSize: 12.5,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
              IconButton(
                key: const ValueKey('bt_sheet_close_btn'),
                icon: const Icon(Icons.close_rounded, size: 22),
                onPressed: () => Navigator.of(context).pop(
                  _isConnected
                      ? ThermalConnectSheetResult.connected
                      : ThermalConnectSheetResult.dismissed,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Flexible(
            child: SingleChildScrollView(
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 240),
                switchInCurve: Curves.easeOutCubic,
                child: _buildBodyContent(),
              ),
            ),
          ),
          if (widget.hasPreviewFallback || widget.hasSettingsShortcut)
            _buildBottomFooter(),
        ],
      ),
    );
  }

  Widget _buildBodyContent() {
    if (_isLoading) {
      return Padding(
        key: ValueKey('loading_$_scanSequence'),
        padding: const EdgeInsets.symmetric(vertical: 28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ThermalPulseBeacon(
              icon: Icons.bluetooth_searching_rounded,
              color: AppColors.primaryBlue,
              backgroundColor: const Color(0xFFEFF6FF),
              pulseKey: _scanSequence,
            ),
            const SizedBox(height: 16),
            const Text(
              'Searching Paired Printers...',
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: Color(0xFF0F172A),
              ),
            ),
            const SizedBox(height: 6),
            const Text(
              'Checking Bluetooth status and scanning nearby paired thermal printers.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 18),
            const ThermalPrinterAppSupportBanner(compact: true),
          ],
        ),
      );
    }

    if (!_printerService.isPlatformSupported) {
      return Column(
        key: const ValueKey('unsupported_platform_state'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 12),
          const ThermalPulseBeacon(
            icon: Icons.devices_other_rounded,
            color: Color(0xFF475569),
            backgroundColor: Color(0xFFF1F5F9),
            animate: false,
          ),
          const SizedBox(height: 14),
          const Text(
            'Mobile Device Required for Bluetooth Printing',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 15.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Bluetooth thermal printing runs on Android and iOS devices. You can still preview receipts digitally below.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          const ThermalPrinterAppSupportBanner(compact: true),
        ],
      );
    }

    if (!_hasPermission) {
      return Column(
        key: const ValueKey('permission_denied_state'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          ThermalPulseBeacon(
            icon: Icons.verified_user_outlined,
            color: const Color(0xFFD97706),
            backgroundColor: const Color(0xFFFEF3C7),
            pulseKey: _scanSequence,
          ),
          const SizedBox(height: 14),
          const Text(
            'Bluetooth Permission Required',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Allow Nearby devices / Bluetooth permission so BillX can check Bluetooth and connect to your thermal printer.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 12.5,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          if (_inlineFeedback != null) _buildInlineFeedbackBanner(),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const ValueKey('bt_sheet_allow_permission_btn'),
              onPressed: _handleGrantPermission,
              icon: const Icon(Icons.verified_user_rounded, size: 18),
              label: const Text(
                'Allow Bluetooth Permission',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFD97706),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (_isPermissionPermanentlyDenied) ...[
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: AppPermissionService.openSystemSettings,
              icon: const Icon(Icons.settings_outlined, size: 16),
              label: const Text('Open App Settings'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: const BorderSide(color: AppColors.primaryBlueBorder),
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          const ThermalPrinterAppSupportBanner(compact: true),
        ],
      );
    }

    if (!_isBluetoothOn) {
      return Column(
        key: const ValueKey('bluetooth_off_state'),
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 8),
          ThermalPulseBeacon(
            icon: Icons.bluetooth_disabled_rounded,
            color: const Color(0xFFDC2626),
            backgroundColor: const Color(0xFFFEE2E2),
            pulseKey: _scanSequence,
          ),
          const SizedBox(height: 14),
          const Text(
            'Bluetooth is Turned Off',
            style: TextStyle(
              fontSize: 16.5,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            widget.contextNotice ??
                'Please turn on Bluetooth to discover, connect, and print to your thermal printer.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
          if (_inlineFeedback != null) _buildInlineFeedbackBanner(),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              key: const ValueKey('bt_sheet_turn_on_btn'),
              onPressed: _isEnablingBluetooth ? null : _handleTurnOnBluetooth,
              icon: _isEnablingBluetooth
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.bluetooth_rounded, size: 18),
              label: Text(
                _isEnablingBluetooth
                    ? 'Turning On Bluetooth...'
                    : 'Turn On Bluetooth',
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('bt_sheet_bt_settings_btn'),
                  onPressed: _handleOpenBluetoothSettings,
                  icon: const Icon(Icons.settings_bluetooth_rounded, size: 16),
                  label: const Text(
                    'Bluetooth Settings',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F172A),
                    side: const BorderSide(color: Color(0xFFE2E8F0)),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OutlinedButton.icon(
                  key: const ValueKey('bt_sheet_check_again_btn'),
                  onPressed: _refreshState,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text(
                    'Check Again',
                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlueBorder),
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          const ThermalPrinterAppSupportBanner(compact: true),
        ],
      );
    }

    // Bluetooth is ON & permission granted
    return Column(
      key: const ValueKey('bluetooth_on_state'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildBluetoothOnStatusBanner(),
        if (_inlineFeedback != null) _buildInlineFeedbackBanner(),
        const SizedBox(height: 10),
        const ThermalPrinterAppSupportBanner(compact: true),
        const SizedBox(height: 10),
        FirstTimePrinterGuideCard(
          isExpanded: _isGuideExpanded,
          isFirstTimeHighlight: !_hasSeenGuide,
          onToggleExpanded: () {
            setState(() {
              _isGuideExpanded = !_isGuideExpanded;
            });
          },
          onOpenBluetoothSettings: _handleOpenBluetoothSettings,
          onMarkDone: _handleMarkGuideSeen,
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            const Expanded(
              child: Text(
                'Available Paired Printers',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              key: const ValueKey('bt_sheet_pair_new_btn'),
              onPressed: _handleOpenBluetoothSettings,
              icon: const Icon(Icons.settings_bluetooth_rounded, size: 15),
              label: const Text(
                'Pair New',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              style: TextButton.styleFrom(
                foregroundColor: const Color(0xFF475569),
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
            const SizedBox(width: 2),
            TextButton.icon(
              key: const ValueKey('bt_sheet_scan_btn'),
              onPressed: _refreshState,
              icon: const Icon(Icons.search_rounded, size: 15),
              label: const Text(
                'Search',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
            ),
          ],
        ),
        if (_devices.length >= 3) ...[
          const SizedBox(height: 6),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'Search printers by name or MAC...',
              hintStyle: const TextStyle(fontSize: 12.5),
              prefixIcon: const Icon(Icons.search_rounded, size: 18),
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
            ),
          ),
        ],
        const SizedBox(height: 8),
        if (_devices.isEmpty)
          _buildEmptyPrintersCard()
        else if (_filteredDevices.isEmpty)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFE2E8F0)),
            ),
            child: const Text(
              'No paired printers matched your search.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _filteredDevices.length,
            separatorBuilder: (_, _) => const SizedBox(height: 8),
            itemBuilder: (_, index) => _buildDeviceTile(_filteredDevices[index]),
          ),
      ],
    );
  }

  Widget _buildBluetoothOnStatusBanner() {
    if (_isConnected) {
      return Container(
        key: const ValueKey('bt_sheet_connected_banner'),
        width: double.infinity,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF0FDF4),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFF86EFAC)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ThermalPulseBeacon(
                  icon: Icons.bluetooth_connected_rounded,
                  color: const Color(0xFF16A34A),
                  backgroundColor: const Color(0xFFDCFCE7),
                  size: 42,
                  pulseKey: _connectedMac ?? _scanSequence,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _connectedName ?? 'Thermal POS Printer',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      Text(
                        'Connected (${_connectedMac ?? 'Ready'})',
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF166534),
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: _handleDisconnectDevice,
                  style: TextButton.styleFrom(
                    foregroundColor: const Color(0xFFDC2626),
                  ),
                  child: const Text(
                    'Disconnect',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            ),
            if (widget.onPrintNow != null) ...[
              const SizedBox(height: 10),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  key: const ValueKey('bt_sheet_print_now_btn'),
                  onPressed: _isPrintingNow ? null : _handleRunPrintNow,
                  icon: _isPrintingNow
                      ? const SizedBox(
                          width: 16,
                          height: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.print_rounded, size: 18),
                  label: Text(
                    _isPrintingNow ? 'Printing...' : widget.primaryPrintLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF16A34A),
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }

    final hasSaved = _savedMac != null && _savedMac!.isNotEmpty;
    return Container(
      key: const ValueKey('bt_sheet_not_connected_banner'),
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFFDE68A)),
      ),
      child: Row(
        children: [
          ThermalPulseBeacon(
            icon: Icons.print_disabled_rounded,
            color: const Color(0xFFD97706),
            backgroundColor: const Color(0xFFFEF3C7),
            size: 40,
            pulseKey: _scanSequence,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  hasSaved
                      ? 'Printer Not Connected'
                      : 'No Thermal Printer Connected',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF92400E),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  widget.contextNotice ??
                      (hasSaved
                          ? 'Saved printer "${_savedName ?? 'POS Printer'}" is disconnected. Tap Reconnect or choose a printer below.'
                          : 'Bluetooth is ON, but no printing machine is connected right now. Select a printer below to connect & print.'),
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF78350F),
                    height: 1.32,
                  ),
                ),
                if (hasSaved) ...[
                  const SizedBox(height: 8),
                  ElevatedButton.icon(
                    key: const ValueKey('bt_sheet_reconnect_saved_btn'),
                    onPressed: _connectingMac != null
                        ? null
                        : () => _handleConnectDevice(
                              _savedMac!,
                              _savedName ?? 'POS Printer',
                              printAfterConnect: widget.onPrintNow != null,
                            ),
                    icon: const Icon(Icons.link_rounded, size: 16),
                    label: Text(
                      widget.onPrintNow != null
                          ? 'Reconnect & Print'
                          : 'Reconnect Saved Printer',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFD97706),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyPrintersCard() {
    return Container(
      key: const ValueKey('bt_sheet_empty_devices_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        children: [
          ThermalPulseBeacon(
            icon: Icons.bluetooth_searching_rounded,
            color: AppColors.primaryBlue,
            backgroundColor: const Color(0xFFEFF6FF),
            size: 46,
            pulseKey: _scanSequence,
          ),
          const SizedBox(height: 10),
          const Text(
            'No Paired Thermal Printers Found',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            _printerService.isIosBleOnly
                ? 'Keep your BLE printer powered on nearby and tap Search again.'
                : 'Pair your printer once in phone Bluetooth Settings (PIN 0000 or 1234), then return here.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _handleOpenBluetoothSettings,
                  icon: const Icon(Icons.settings_bluetooth_rounded, size: 15),
                  label: const Text(
                    'Pair in Settings',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F172A),
                    side: const BorderSide(color: Color(0xFFCBD5E1)),
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _refreshState,
                  icon: const Icon(Icons.refresh_rounded, size: 16),
                  label: const Text(
                    'Search Again',
                    style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlue,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDeviceTile(BluetoothInfo device) {
    final isThisConnected = _isConnected && _connectedMac == device.macAdress;
    final isThisConnecting = _connectingMac == device.macAdress;
    final isSaved = _savedMac == device.macAdress;
    final displayName =
        device.name.trim().isNotEmpty ? device.name : 'Unknown POS Printer';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isThisConnected ? const Color(0xFFF0FDF4) : Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isThisConnected
              ? const Color(0xFF16A34A)
              : (isSaved ? AppColors.primaryBlueBorder : const Color(0xFFE2E8F0)),
          width: isThisConnected ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: isThisConnected
                  ? const Color(0xFFDCFCE7)
                  : const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              Icons.print_rounded,
              color: isThisConnected
                  ? const Color(0xFF16A34A)
                  : const Color(0xFF475569),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        displayName,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (isSaved && !isThisConnected) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1.5,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFEFF6FF),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: const Text(
                          'SAVED',
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: FontWeight.w800,
                            color: AppColors.primaryBlue,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  device.macAdress,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (isThisConnected)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFDCFCE7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.check_circle_rounded,
                    size: 14,
                    color: Color(0xFF166534),
                  ),
                  SizedBox(width: 4),
                  Text(
                    'Connected',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF166534),
                    ),
                  ),
                ],
              ),
            )
          else
            ElevatedButton(
              key: ValueKey('bt_connect_device_${device.macAdress}'),
              onPressed: _connectingMac != null
                  ? null
                  : () => _handleConnectDevice(
                        device.macAdress,
                        displayName,
                        printAfterConnect: widget.onPrintNow != null,
                      ),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
              child: isThisConnecting
                  ? const SizedBox(
                      width: 14,
                      height: 14,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : Text(
                      widget.onPrintNow != null ? 'Connect & Print' : 'Connect',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
        ],
      ),
    );
  }

  Widget _buildInlineFeedbackBanner() {
    final bg = _inlineFeedbackIsError
        ? const Color(0xFFFEF2F2)
        : const Color(0xFFF0FDF4);
    final border = _inlineFeedbackIsError
        ? const Color(0xFFFECACA)
        : const Color(0xFF86EFAC);
    final fg = _inlineFeedbackIsError
        ? const Color(0xFFB91C1C)
        : const Color(0xFF166534);

    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(top: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border),
      ),
      child: Text(
        _inlineFeedback!,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: fg,
        ),
      ),
    );
  }

  Widget _buildBottomFooter() {
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Row(
        children: [
          if (widget.hasSettingsShortcut)
            Expanded(
              child: TextButton.icon(
                key: const ValueKey('bt_sheet_printer_settings_btn'),
                onPressed: () {
                  Navigator.of(context).pop(
                    ThermalConnectSheetResult.settingsRequested,
                  );
                },
                icon: const Icon(Icons.tune_rounded, size: 16),
                label: const Text(
                  'Printer Settings',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600),
                ),
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFF475569),
                ),
              ),
            ),
          if (widget.hasPreviewFallback)
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('bt_sheet_preview_instead_btn'),
                onPressed: () {
                  Navigator.of(context).pop(
                    ThermalConnectSheetResult.previewRequested,
                  );
                },
                icon: const Icon(Icons.receipt_long_rounded, size: 16),
                label: const Text(
                  'Preview Receipt',
                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlueBorder),
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
