import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart' hide BarcodeType;

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/services/app_permission_service.dart';
import '../../../../core/services/barcode_scanner_service.dart';
import '../../../../core/services/image_picker_service.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/barcode_lookup_result.dart';
import '../../domain/services/barcode_validator.dart';

/// Full-screen barcode & QR scanner with:
/// - Live CameraX / AVFoundation viewfinder (`mobile_scanner`) on mobile
/// - Flashlight toggle, camera flip, and gallery image barcode decoding
/// - Built-in USB / Bluetooth HID scanner & manual barcode entry sheet
class BarcodeScannerPage extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool hasCameraPermission;

  const BarcodeScannerPage({
    super.key,
    this.title = 'Scan Barcode',
    this.subtitle = 'Align barcode or QR code inside the frame',
    this.hasCameraPermission = true,
  });

  @override
  State<BarcodeScannerPage> createState() => _BarcodeScannerPageState();
}

class _BarcodeScannerPageState extends State<BarcodeScannerPage> {
  MobileScannerController? _scannerController;
  final TextEditingController _manualController = TextEditingController();
  bool _hasPopped = false;
  bool _showManualSheet = false;
  bool _isAnalyzingImage = false;
  String? _manualError;

  bool get _useLiveCamera =>
      BarcodeScannerService.isCameraScanningSupported &&
      widget.hasCameraPermission;

  @override
  void initState() {
    super.initState();
    if (_useLiveCamera) {
      _scannerController = MobileScannerController(
        detectionSpeed: DetectionSpeed.normal,
        detectionTimeoutMs: 350,
        returnImage: false,
      );
    } else {
      _showManualSheet = true;
    }
  }

  @override
  void dispose() {
    _manualController.dispose();
    _scannerController?.dispose();
    super.dispose();
  }

  BarcodeType _mapFormatToBillxType(BarcodeFormat format, String code) {
    switch (format) {
      case BarcodeFormat.ean13:
        return BarcodeType.ean13;
      case BarcodeFormat.ean8:
        return BarcodeType.ean8;
      case BarcodeFormat.upcA:
        return BarcodeType.upca;
      case BarcodeFormat.qrCode:
      case BarcodeFormat.microQrCode:
        return BarcodeType.qr;
      default:
        return BarcodeValidator.detectType(code);
    }
  }

  void _completeWithBarcode(ScannedBarcodeData data) {
    if (_hasPopped || !mounted) return;
    _hasPopped = true;
    Navigator.of(context).pop(data);
  }

  void _onBarcodeDetected(BarcodeCapture capture) {
    if (_hasPopped) return;
    for (final barcode in capture.barcodes) {
      final raw = (barcode.rawValue ?? barcode.displayValue ?? '').trim();
      if (raw.isEmpty) continue;
      final type = _mapFormatToBillxType(barcode.format, raw);
      _completeWithBarcode(
        ScannedBarcodeData(
          code: raw,
          type: type,
          rawDisplayValue: barcode.displayValue,
        ),
      );
      return;
    }
  }

  Future<void> _scanFromGallery() async {
    if (_isAnalyzingImage || _scannerController == null) return;
    final picked = await ImagePickerService.pickImageFromGallery(context);
    if (picked == null || !mounted) return;

    setState(() => _isAnalyzingImage = true);
    try {
      final capture = await _scannerController!.analyzeImage(picked.path);
      if (!mounted) return;
      if (capture != null && capture.barcodes.isNotEmpty) {
        _onBarcodeDetected(capture);
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No barcode or QR code found in selected image'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Could not read barcode from image: $e'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isAnalyzingImage = false);
      }
    }
  }

  void _submitManualCode() {
    final raw = _manualController.text.trim();
    if (raw.isEmpty) {
      setState(() => _manualError = 'Enter or scan a barcode value');
      return;
    }

    final isJsonQr = raw.startsWith('{') && raw.endsWith('}');
    final detected =
        isJsonQr ? BarcodeType.qr : BarcodeValidator.detectType(raw);
    final validation = BarcodeValidator.validate(
      raw,
      expectedType: isJsonQr ? BarcodeType.qr : detected,
    );
    if (!validation.isValid) {
      setState(
        () => _manualError = validation.errorMessage ?? 'Invalid barcode',
      );
      return;
    }

    _completeWithBarcode(
      ScannedBarcodeData(
        code: raw,
        type: validation.detectedType ?? detected,
        rawDisplayValue: raw,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F172A),
      body: SafeArea(
        child: Column(
          children: [
            _buildTopBar(context),
            Expanded(
              child: _useLiveCamera
                  ? _buildCameraBody(context)
                  : _buildDesktopOrDeniedBody(context),
            ),
            _buildBottomControls(context),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBar(BuildContext context) {
    final controller = _scannerController;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      color: const Color(0xFF0F172A),
      child: Row(
        children: [
          IconButton(
            key: const ValueKey('scanner_close_btn'),
            onPressed: () => Navigator.of(context).pop(),
            icon: const Icon(Icons.arrow_back_ios_new, color: Colors.white),
            tooltip: 'Back',
          ),
          const SizedBox(width: 4),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  widget.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          if (controller != null) ...[
            ValueListenableBuilder<MobileScannerState>(
              valueListenable: controller,
              builder: (_, state, _) {
                final torchUnavailable =
                    state.torchState == TorchState.unavailable;
                final torchOn = state.torchState == TorchState.on;
                return IconButton(
                  key: const ValueKey('scanner_torch_btn'),
                  onPressed:
                      torchUnavailable ? null : () => controller.toggleTorch(),
                  icon: Icon(
                    torchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                    color: torchOn ? const Color(0xFFFACC15) : Colors.white,
                  ),
                  tooltip: 'Toggle flash',
                );
              },
            ),
            IconButton(
              key: const ValueKey('scanner_switch_camera_btn'),
              onPressed: () => controller.switchCamera(),
              icon: const Icon(
                Icons.cameraswitch_rounded,
                color: Colors.white,
              ),
              tooltip: 'Switch camera',
            ),
            IconButton(
              key: const ValueKey('scanner_gallery_btn'),
              onPressed: _isAnalyzingImage ? null : _scanFromGallery,
              icon: _isAnalyzingImage
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(
                      Icons.photo_library_outlined,
                      color: Colors.white,
                    ),
              tooltip: 'Scan from image',
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildCameraBody(BuildContext context) {
    final controller = _scannerController!;
    return LayoutBuilder(
      builder: (context, constraints) {
        final boxSize = (constraints.biggest.shortestSide * 0.68).clamp(
          180.0,
          290.0,
        );
        final left = (constraints.maxWidth - boxSize) / 2;
        final top = (constraints.maxHeight - boxSize) / 2;
        final scanRect = Rect.fromLTWH(left, top, boxSize, boxSize);

        return Stack(
          fit: StackFit.expand,
          children: [
            MobileScanner(
              controller: controller,
              scanWindow: scanRect,
              onDetect: _onBarcodeDetected,
              placeholderBuilder: (_) => const Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: Colors.white),
                    SizedBox(height: 12),
                    Text(
                      'Starting camera...',
                      style: TextStyle(color: Colors.white70, fontSize: 13),
                    ),
                  ],
                ),
              ),
              errorBuilder: (_, error) => Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.videocam_off_rounded,
                        color: Color(0xFFF87171),
                        size: 44,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        'Camera unavailable (${error.errorCode.name})',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'Enter the barcode manually below or use a connected USB/Bluetooth scanner.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: CustomPaint(
                painter: _ScannerReticlePainter(scanRect: scanRect),
              ),
            ),
            Positioned(
              left: 24,
              right: 24,
              top: (top + boxSize + 16).clamp(0.0, constraints.maxHeight - 36),
              child: const Text(
                'Supports EAN-13, UPC-A, EAN-8, Code 128 & QR labels',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  shadows: [Shadow(blurRadius: 6, color: Colors.black)],
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDesktopOrDeniedBody(BuildContext context) {
    final deniedOnMobile =
        BarcodeScannerService.isCameraScanningSupported &&
        !widget.hasCameraPermission;

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Container(
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: const Color(0xFF1E293B),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: const Color(0xFF334155)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  deniedOnMobile
                      ? Icons.no_photography_rounded
                      : Icons.qr_code_scanner_rounded,
                  color: AppColors.primaryBlueLight,
                  size: 46,
                ),
                const SizedBox(height: 14),
                Text(
                  deniedOnMobile
                      ? 'Camera Permission Required'
                      : 'Hardware / Manual Barcode Input',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  deniedOnMobile
                      ? 'Allow Camera permission in Settings to scan barcodes live, or type/scan with a USB scanner below.'
                      : 'Scan using a USB/Bluetooth barcode scanner or enter the barcode number directly below.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),
                if (deniedOnMobile) ...[
                  const SizedBox(height: 16),
                  OutlinedButton.icon(
                    onPressed: AppPermissionService.openSystemSettings,
                    icon: const Icon(Icons.settings_outlined, size: 18),
                    label: const Text('Open App Settings'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Colors.white,
                      side: const BorderSide(color: Color(0xFF64748B)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildBottomControls(BuildContext context) {
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_useLiveCamera)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Or enter / use USB scanner',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                TextButton.icon(
                  key: const ValueKey('scanner_toggle_manual_btn'),
                  onPressed: () =>
                      setState(() => _showManualSheet = !_showManualSheet),
                  icon: Icon(
                    _showManualSheet
                        ? Icons.keyboard_arrow_down
                        : Icons.keyboard_alt_outlined,
                    size: 18,
                  ),
                  label: Text(_showManualSheet ? 'Hide' : 'Enter Code'),
                ),
              ],
            ),
          if (_showManualSheet || !_useLiveCamera) ...[
            if (_useLiveCamera) const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: TextField(
                    key: const ValueKey('manual_barcode_scanner_input'),
                    controller: _manualController,
                    autofocus: !_useLiveCamera || _showManualSheet,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) {
                      if (_manualError != null) {
                        setState(() => _manualError = null);
                      }
                    },
                    onSubmitted: (_) => _submitManualCode(),
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 14.5),
                    decoration: InputDecoration(
                      hintText: 'Scan USB or type EAN-13 / UPC / Code 128',
                      hintStyle: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 13,
                      ),
                      errorText: _manualError,
                      filled: true,
                      fillColor: AppColors.searchBarBg,
                      isDense: true,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: AppDimensions.borderRadiusLarge,
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: AppDimensions.borderRadiusLarge,
                        borderSide: const BorderSide(
                          color: AppColors.primaryBlue,
                          width: 1.5,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                SizedBox(
                  height: 46,
                  child: ElevatedButton(
                    key: const ValueKey('manual_barcode_submit_btn'),
                    onPressed: _submitManualCode,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.primaryBlue,
                      foregroundColor: Colors.white,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusLarge,
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    child: const Text(
                      'Use Code',
                      style: TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ScannerReticlePainter extends CustomPainter {
  final Rect scanRect;

  const _ScannerReticlePainter({required this.scanRect});

  @override
  void paint(Canvas canvas, Size size) {
    final outerPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(RRect.fromRectAndRadius(scanRect, const Radius.circular(16)))
      ..fillType = PathFillType.evenOdd;

    canvas.drawPath(
      outerPath,
      Paint()..color = Colors.black.withValues(alpha: 0.52),
    );

    final cornerPaint = Paint()
      ..color = const Color(0xFF3B82F6)
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    const len = 26.0;
    const r = 14.0;
    final l = scanRect.left;
    final t = scanRect.top;
    final ri = scanRect.right;
    final b = scanRect.bottom;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(l, t + len)
        ..lineTo(l, t + r)
        ..quadraticBezierTo(l, t, l + r, t)
        ..lineTo(l + len, t),
      cornerPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(ri - len, t)
        ..lineTo(ri - r, t)
        ..quadraticBezierTo(ri, t, ri, t + r)
        ..lineTo(ri, t + len),
      cornerPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(l, b - len)
        ..lineTo(l, b - r)
        ..quadraticBezierTo(l, b, l + r, b)
        ..lineTo(l + len, b),
      cornerPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(ri - len, b)
        ..lineTo(ri - r, b)
        ..quadraticBezierTo(ri, b, ri, b - r)
        ..lineTo(ri, b - len),
      cornerPaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ScannerReticlePainter oldDelegate) {
    return oldDelegate.scanRect != scanRect;
  }
}
