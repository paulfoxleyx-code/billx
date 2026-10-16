import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';

class CustomizeDesignPage extends StatefulWidget {
  const CustomizeDesignPage({super.key});

  @override
  State<CustomizeDesignPage> createState() => _CustomizeDesignPageState();
}

class _CustomizeDesignPageState extends State<CustomizeDesignPage> {
  late final TextEditingController _templateController;
  late final TextEditingController _termsController;
  late final TextEditingController _upiController;

  late String _initialTemplate;
  late String _initialTerms;
  late String _initialUpi;
  late bool _initialShowLogo;
  late bool _initialShowSignature;
  late bool _initialShowGstin;
  late bool _initialShowAddress;
  late bool _initialShowBankDetails;
  late bool _initialShowQrCode;
  late bool _initialShowTerms;
  late String _initialPlacement;
  late Color _initialBrandColor;
  late String _initialFontSize;
  bool _isSaving = false;

  // Toggles
  bool _showLogo = true;
  bool _showSignature = true;
  bool _showGstin = true;
  bool _showAddress = true;
  bool _showBankDetails = false;
  bool _showQrCode = false;
  bool _showTerms = true;

  // Placement
  String _placement = 'Left Aligned';

  // Colour theme
  Color _brandColor = const Color(0xFF0F3E99);

  // Font size
  String _fontSize = 'Medium';

  // Uploaded images
  File? _logoFile;
  File? _signatureFile;

  final ImagePicker _picker = ImagePicker();

  // ── colour palette options ──────────────────────────────────────────────────
  static const _colorOptions = [
    Color(0xFF0F3E99), // BillX Blue
    Color(0xFF1B7A4B), // Forest Green
    Color(0xFFB85C00), // Burnt Orange
    Color(0xFF6B21A8), // Purple
    Color(0xFFC0392B), // Red
    Color(0xFF1A1A2E), // Dark Navy
  ];

  @override
  void initState() {
    super.initState();
    _initialTemplate = '';
    _initialTerms = '';
    _initialUpi = '';
    _initialShowLogo = true;
    _initialShowSignature = true;
    _initialShowGstin = true;
    _initialShowAddress = true;
    _initialShowBankDetails = false;
    _initialShowQrCode = false;
    _initialShowTerms = true;
    _initialPlacement = 'Left Aligned';
    _initialBrandColor = const Color(0xFF0F3E99);
    _initialFontSize = 'Medium';

    _templateController = TextEditingController(text: _initialTemplate);
    _termsController = TextEditingController(text: _initialTerms);
    _upiController = TextEditingController(text: _initialUpi);

    _showLogo = _initialShowLogo;
    _showSignature = _initialShowSignature;
    _showGstin = _initialShowGstin;
    _showAddress = _initialShowAddress;
    _showBankDetails = _initialShowBankDetails;
    _showQrCode = _initialShowQrCode;
    _showTerms = _initialShowTerms;
    _placement = _initialPlacement;
    _brandColor = _initialBrandColor;
    _fontSize = _initialFontSize;

    _templateController.addListener(_onFieldChanged);
    _termsController.addListener(_onFieldChanged);
    _upiController.addListener(_onFieldChanged);
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    return _templateController.text != _initialTemplate ||
        _termsController.text != _initialTerms ||
        _upiController.text != _initialUpi ||
        _showLogo != _initialShowLogo ||
        _showSignature != _initialShowSignature ||
        _showGstin != _initialShowGstin ||
        _showAddress != _initialShowAddress ||
        _showBankDetails != _initialShowBankDetails ||
        _showQrCode != _initialShowQrCode ||
        _showTerms != _initialShowTerms ||
        _placement != _initialPlacement ||
        _brandColor != _initialBrandColor ||
        _fontSize != _initialFontSize ||
        _logoFile != null ||
        _signatureFile != null;
  }

  @override
  void dispose() {
    _templateController.dispose();
    _termsController.dispose();
    _upiController.dispose();
    super.dispose();
  }

  void _saveLayout() {
    _initialTemplate = _templateController.text;
    _initialTerms = _termsController.text;
    _initialUpi = _upiController.text;
    _initialShowLogo = _showLogo;
    _initialShowSignature = _showSignature;
    _initialShowGstin = _showGstin;
    _initialShowAddress = _showAddress;
    _initialShowBankDetails = _showBankDetails;
    _initialShowQrCode = _showQrCode;
    _initialShowTerms = _showTerms;
    _initialPlacement = _placement;
    _initialBrandColor = _brandColor;
    _initialFontSize = _fontSize;
    setState(() {});
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ Invoice design saved successfully'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  // ── image picker helpers ───────────────────────────────────────────────────
  Future<void> _pickLogo() async {
    final source = await _showSourceDialog('Business Logo');
    if (source == null) return;
    final picked = await _picker.pickImage(source: source, imageQuality: 80);
    if (picked != null) setState(() => _logoFile = File(picked.path));
  }

  Future<void> _pickSignature() async {
    final source = await _showSourceDialog('Signature');
    if (source == null) return;
    final picked = await _picker.pickImage(source: source, imageQuality: 90);
    if (picked != null) setState(() => _signatureFile = File(picked.path));
  }

  Future<ImageSource?> _showSourceDialog(String label) async {
    return showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 36,
                height: 4,
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: AppColors.cardBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              Text(
                'Upload $label',
                style: AppTextStyles.cardTitle.copyWith(fontSize: 16),
              ),
              const SizedBox(height: 16),
              Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: const Icon(
                    Icons.photo_library_outlined,
                    color: AppColors.primaryBlue,
                  ),
                  title: const Text('Choose from Gallery'),
                  onTap: () => Navigator.of(context).pop(ImageSource.gallery),
                ),
              ),
              Material(
                color: Colors.transparent,
                child: ListTile(
                  leading: const Icon(
                    Icons.camera_alt_outlined,
                    color: AppColors.primaryBlue,
                  ),
                  title: const Text('Take a Photo'),
                  onTap: () => Navigator.of(context).pop(ImageSource.camera),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _isSaving) return;
        final discard = await UnsavedChangesDialog.show(context);
        if (discard && context.mounted) {
          _isSaving = true;
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: ResponsiveLayout(
            mobile: (context) => _buildMobile(),
            tablet: (context) => _buildConstrained(isDesktop: false),
            desktop: (context) => _buildConstrained(isDesktop: true),
          ),
        ),
        bottomNavigationBar: _bottomBar(context),
      ),
    );
  }

  Widget _buildMobile() => SingleChildScrollView(
    padding: AppDimensions.screenPaddingMobile,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _header(),
        const SizedBox(height: 20),
        _livePreviewCard(),
        const SizedBox(height: 24),
        _content(),
      ],
    ),
  );

  Widget _buildConstrained({required bool isDesktop}) => Center(
    child: ConstrainedBox(
      constraints: BoxConstraints(maxWidth: isDesktop ? 680 : 560),
      child: SingleChildScrollView(
        padding: EdgeInsets.symmetric(
          horizontal: isDesktop ? 32 : 24,
          vertical: 24,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _header(),
            const SizedBox(height: 20),
            _livePreviewCard(),
            const SizedBox(height: 24),
            _content(),
          ],
        ),
      ),
    ),
  );

  // ── Header ─────────────────────────────────────────────────────────────────
  Widget _header() => Row(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      IconButton(
        icon: const Icon(Icons.chevron_left, size: 28),
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
        onPressed: () => Navigator.of(context).maybePop(),
        tooltip: 'Back',
      ),
      const SizedBox(width: 8),
      Expanded(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Customize Design',
              style: AppTextStyles.storeTitle.copyWith(fontSize: 26),
            ),
            const SizedBox(height: 2),
            Text(
              'Set preferences for INV-2026',
              style: AppTextStyles.greetingSubtitle,
            ),
          ],
        ),
      ),
      Container(
        width: 44,
        height: 44,
        decoration: const BoxDecoration(
          color: AppColors.avatarBg,
          shape: BoxShape.circle,
        ),
        alignment: Alignment.center,
        child: Text('AV', style: AppTextStyles.avatarText),
      ),
    ],
  );

  // ── Live Invoice Mini Preview ───────────────────────────────────────────────
  Widget _livePreviewCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(
          color: _brandColor.withValues(alpha: 0.35),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: _brandColor.withValues(alpha: 0.08),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header row: logo + brand colour bar
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_showLogo)
                Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _brandColor.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: _logoFile != null
                      ? Image.file(_logoFile!, fit: BoxFit.cover)
                      : Center(
                          child: Text(
                            'AS',
                            style: TextStyle(
                              color: _brandColor,
                              fontWeight: FontWeight.w700,
                              fontSize: 13,
                            ),
                          ),
                        ),
                ),
              if (_showLogo) const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: _placement == 'Left Aligned'
                      ? CrossAxisAlignment.start
                      : CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Ananya Stores',
                      style: TextStyle(
                        color: _brandColor,
                        fontWeight: FontWeight.w700,
                        fontSize: _previewFontSize(),
                      ),
                    ),
                    if (_showGstin)
                      Text(
                        'GSTIN: 32ABCDE1234F1Z5',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: _previewFontSize() - 3,
                        ),
                      ),
                    if (_showAddress)
                      Text(
                        'Kerala 680121',
                        style: TextStyle(
                          color: Colors.grey[600],
                          fontSize: _previewFontSize() - 3,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Container(height: 2, color: _brandColor),
          const SizedBox(height: 8),
          // Items placeholder
          Row(
            children: [
              Expanded(
                child: Text(
                  'INVOICE · INV-2026-049',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: _previewFontSize() - 1,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: Colors.grey[50],
              borderRadius: BorderRadius.circular(4),
            ),
            child: Column(
              children: [
                _previewRow('Product A', '₹1,200'),
                _previewRow('Product B', '₹800'),
                _previewRow('GST 18%', '₹360'),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Total: ₹2,360',
              style: TextStyle(
                fontWeight: FontWeight.w700,
                color: _brandColor,
                fontSize: _previewFontSize(),
              ),
            ),
          ),
          if (_showTerms) ...[
            const SizedBox(height: 6),
            Text(
              'Terms: ${_termsController.text}',
              style: TextStyle(
                color: Colors.grey[600],
                fontSize: _previewFontSize() - 4,
              ),
            ),
          ],
          if (_showQrCode) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Container(
                  width: 36,
                  height: 36,
                  color: Colors.grey[200],
                  child: const Icon(
                    Icons.qr_code,
                    size: 28,
                    color: Colors.black54,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  _upiController.text.isNotEmpty
                      ? 'UPI: ${_upiController.text}'
                      : 'Scan to Pay',
                  style: TextStyle(
                    fontSize: _previewFontSize() - 3,
                    color: Colors.black54,
                  ),
                ),
              ],
            ),
          ],
          if (_showSignature) ...[
            const SizedBox(height: 8),
            Align(
              alignment: _placement == 'Right Aligned'
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Column(
                crossAxisAlignment: _placement == 'Right Aligned'
                    ? CrossAxisAlignment.end
                    : CrossAxisAlignment.start,
                children: [
                  if (_signatureFile != null)
                    Image.file(_signatureFile!, height: 32, fit: BoxFit.contain)
                  else
                    Container(
                      width: 72,
                      height: 28,
                      decoration: BoxDecoration(
                        border: Border(
                          bottom: BorderSide(color: Colors.grey[400]!),
                        ),
                      ),
                    ),
                  Text(
                    'Authorised Signature',
                    style: TextStyle(
                      fontSize: _previewFontSize() - 4,
                      color: Colors.grey[500],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _previewRow(String label, String value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 1.5),
    child: Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              color: Colors.black87,
              fontSize: _previewFontSize() - 4,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: Colors.black87,
            fontSize: _previewFontSize() - 4,
          ),
        ),
      ],
    ),
  );

  double _previewFontSize() {
    switch (_fontSize) {
      case 'Small':
        return 10;
      case 'Large':
        return 14;
      default:
        return 12;
    }
  }

  // ── Main content form ──────────────────────────────────────────────────────
  Widget _content() => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      // Template name
      _sectionTitle('Template Name'),
      const SizedBox(height: 8),
      TextField(
        controller: _templateController,
        textInputAction: TextInputAction.next,
        onSubmitted: (_) => FocusScope.of(context).nextFocus(),
        onChanged: (_) => setState(() {}),
        decoration: InputDecoration(
          hintText: 'e.g. Standard Layout',
          hintStyle: AppTextStyles.cardSubtitle,
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(
            borderRadius: AppDimensions.borderRadiusLarge,
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 15,
          ),
        ),
      ),
      const SizedBox(height: 22),

      // Brand colour
      _sectionTitle('Brand Colour'),
      const SizedBox(height: 10),
      _colourPicker(),
      const SizedBox(height: 22),

      // Font size
      _sectionTitle('Font Size'),
      const SizedBox(height: 8),
      _fontSizePicker(),
      const SizedBox(height: 22),

      // Logo
      _sectionTitle('Business Logo'),
      _toggleRow(
        'Show Business Logo',
        'Display brand logo in the invoice header',
        _showLogo,
        (v) => setState(() => _showLogo = v),
      ),
      if (_showLogo) _logoUploadRow(),

      // Signature
      _sectionTitle('Signature'),
      _toggleRow(
        'Show Signature Line',
        'Reserve a space for the authorised signature',
        _showSignature,
        (v) => setState(() => _showSignature = v),
      ),
      if (_showSignature) _signatureUploadRow(),

      // Branding Placement
      const SizedBox(height: 14),
      _sectionTitle('Branding Placement'),
      const SizedBox(height: 8),
      _segmentedPlacement(),
      const SizedBox(height: 22),

      // Business Details
      _sectionTitle('Business Details to Include'),
      const SizedBox(height: 10),
      _checkRow(
        'Show GSTIN (32ABCDE1234F1Z5)',
        _showGstin,
        (v) => setState(() => _showGstin = v),
      ),
      _checkRow(
        'Show Local Address (Kerala 680121)',
        _showAddress,
        (v) => setState(() => _showAddress = v),
      ),
      _checkRow(
        'Show Bank Details',
        _showBankDetails,
        (v) => setState(() => _showBankDetails = v),
      ),

      // QR / UPI
      const SizedBox(height: 22),
      _sectionTitle('UPI / QR Code'),
      _toggleRow(
        'Show UPI QR Code',
        'Lets customers scan to pay instantly',
        _showQrCode,
        (v) => setState(() => _showQrCode = v),
      ),
      if (_showQrCode) ...[
        const SizedBox(height: 10),
        _field(
          'UPI ID',
          _upiController,
          hintText: 'e.g. yourbusiness@upi',
          textInputAction: _showTerms ? TextInputAction.next : TextInputAction.done,
          onSubmitted: _showTerms ? null : (_) => _saveLayout(),
        ),
      ],

      // Terms & Notes
      const SizedBox(height: 22),
      _sectionTitle('Terms & Notes'),
      _toggleRow(
        'Show Terms & Notes',
        'Printed at the bottom of every invoice',
        _showTerms,
        (v) => setState(() => _showTerms = v),
      ),
      if (_showTerms) ...[
        const SizedBox(height: 10),
        _field(
          'Terms & Notes text',
          _termsController,
          hintText: 'e.g. Payment due within 7 days.',
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _saveLayout(),
        ),
      ],

      const SizedBox(height: 32),
    ],
  );

  // ── Reusable widgets ───────────────────────────────────────────────────────
  Widget _sectionTitle(String label) => Padding(
    padding: const EdgeInsets.only(bottom: 2),
    child: Text(
      label,
      style: AppTextStyles.sectionHeaderTitle.copyWith(
        fontSize: 16,
        fontWeight: FontWeight.w600,
      ),
    ),
  );

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hintText,
    TextInputAction textInputAction = TextInputAction.next,
    void Function(String)? onSubmitted,
  }) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text(
        label,
        style: AppTextStyles.cardSubtitle.copyWith(
          color: AppColors.textPrimary,
        ),
      ),
      const SizedBox(height: 6),
      TextField(
        controller: controller,
        textInputAction: textInputAction,
        onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
        onChanged: (_) => setState(() {}), // refresh preview
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.cardSubtitle,
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(
            borderRadius: AppDimensions.borderRadiusLarge,
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 15,
          ),
        ),
      ),
    ],
  );

  Widget _toggleRow(
    String title,
    String subtitle,
    bool value,
    ValueChanged<bool> onChanged,
  ) => Container(
    padding: const EdgeInsets.symmetric(vertical: 12),
    decoration: const BoxDecoration(
      border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
    ),
    child: Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: AppTextStyles.cardTitle.copyWith(
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 3),
              Text(subtitle, style: AppTextStyles.cardSubtitle),
            ],
          ),
        ),
        Switch(
          value: value,
          onChanged: onChanged,
          activeThumbColor: AppColors.textWhite,
          activeTrackColor: AppColors.primaryBlue,
          inactiveThumbColor: AppColors.background,
          inactiveTrackColor: AppColors.cardBorder,
        ),
      ],
    ),
  );

  Widget _logoUploadRow() => InkWell(
    onTap: _pickLogo,
    borderRadius: AppDimensions.borderRadiusMedium,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          // Preview or placeholder
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              color: AppColors.primaryBlueLight,
              borderRadius: AppDimensions.borderRadiusMedium,
            ),
            clipBehavior: Clip.antiAlias,
            child: _logoFile != null
                ? Image.file(_logoFile!, fit: BoxFit.cover)
                : Center(
                    child: Text(
                      'AS',
                      style: AppTextStyles.storeTitle.copyWith(
                        fontSize: 20,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _logoFile == null ? 'Upload Logo' : 'Change Logo',
                  style: AppTextStyles.cardTitle.copyWith(
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Square PNG/JPG · Max 5 MB',
                  style: AppTextStyles.cardSubtitle,
                ),
              ],
            ),
          ),
          Icon(
            _logoFile == null
                ? Icons.upload_outlined
                : Icons.check_circle_outline,
            color: _logoFile == null ? AppColors.primaryBlue : Colors.green,
            size: 22,
          ),
        ],
      ),
    ),
  );

  Widget _signatureUploadRow() => InkWell(
    onTap: _pickSignature,
    borderRadius: AppDimensions.borderRadiusMedium,
    child: Container(
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          // Signature preview box
          Container(
            width: 100,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.searchBarBg,
              borderRadius: AppDimensions.borderRadiusMedium,
              border: Border.all(
                color: _signatureFile == null
                    ? AppColors.cardBorder
                    : AppColors.primaryBlue,
              ),
            ),
            clipBehavior: Clip.antiAlias,
            alignment: Alignment.center,
            child: _signatureFile != null
                ? Image.file(_signatureFile!, fit: BoxFit.contain)
                : Text(
                    'Upload Sign',
                    style: AppTextStyles.navLabel.copyWith(fontSize: 12),
                  ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _signatureFile == null
                      ? 'Upload Signature'
                      : 'Change Signature',
                  style: AppTextStyles.cardTitle.copyWith(
                    color: AppColors.primaryBlue,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  'Optional · PNG with transparency preferred',
                  style: AppTextStyles.cardSubtitle,
                ),
              ],
            ),
          ),
          Icon(
            _signatureFile == null
                ? Icons.draw_outlined
                : Icons.check_circle_outline,
            color: _signatureFile == null
                ? AppColors.primaryBlue
                : Colors.green,
            size: 22,
          ),
        ],
      ),
    ),
  );

  // Track if the custom colour (not from presets) is selected
  bool get _isCustomColor => !_colorOptions.contains(_brandColor);

  Widget _colourPicker() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        // ── 6 preset swatches ──────────────────────────────────────────────
        ..._colorOptions.map((color) {
          final selected = _brandColor == color;
          return GestureDetector(
            onTap: () => setState(() => _brandColor = color),
            child: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: color,
                shape: BoxShape.circle,
                border: Border.all(
                  color: selected ? Colors.black45 : Colors.transparent,
                  width: 2.5,
                ),
                boxShadow: selected
                    ? [
                        BoxShadow(
                          color: color.withValues(alpha: 0.5),
                          blurRadius: 6,
                          spreadRadius: 1,
                        ),
                      ]
                    : [],
              ),
              child: selected
                  ? const Icon(Icons.check, color: Colors.white, size: 18)
                  : null,
            ),
          );
        }),

        // ── Custom colour swatch (shows picked colour or "+") ─────────────
        GestureDetector(
          onTap: _openCustomColorPicker,
          child: Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: _isCustomColor ? _brandColor : AppColors.searchBarBg,
              shape: BoxShape.circle,
              border: Border.all(
                color: _isCustomColor ? Colors.black45 : AppColors.cardBorder,
                width: 2.5,
              ),
              boxShadow: _isCustomColor
                  ? [
                      BoxShadow(
                        color: _brandColor.withValues(alpha: 0.45),
                        blurRadius: 6,
                        spreadRadius: 1,
                      ),
                    ]
                  : [],
            ),
            child: _isCustomColor
                ? const Icon(Icons.check, color: Colors.white, size: 18)
                : const Icon(Icons.add, color: AppColors.primaryBlue, size: 20),
          ),
        ),
      ],
    );
  }

  Future<void> _openCustomColorPicker() async {
    // Start from current brand colour so user sees their current pick
    Color tempColor = _brandColor;

    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        title: Row(
          children: [
            const Icon(Icons.palette_outlined, color: AppColors.primaryBlue),
            const SizedBox(width: 8),
            Text(
              'Pick Brand Colour',
              style: AppTextStyles.cardTitle.copyWith(fontSize: 17),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: ColorPicker(
            pickerColor: tempColor,
            onColorChanged: (c) => tempColor = c,
            enableAlpha: false,
            labelTypes: const [],
            pickerAreaHeightPercent: 0.75,
            displayThumbColor: true,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(
              'Cancel',
              style: AppTextStyles.cardSubtitle.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() => _brandColor = tempColor);
              Navigator.of(ctx).pop();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusMedium,
              ),
            ),
            child: const Text('Apply'),
          ),
        ],
      ),
    );
  }

  Widget _fontSizePicker() {
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.searchBarBg,
        borderRadius: AppDimensions.borderRadiusMedium,
      ),
      child: Row(
        children: ['Small', 'Medium', 'Large'].map((item) {
          final selected = _fontSize == item;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _fontSize = item),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.background : Colors.transparent,
                  borderRadius: AppDimensions.borderRadiusMedium,
                ),
                child: Text(
                  item,
                  style: AppTextStyles.navLabel.copyWith(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _segmentedPlacement() {
    return Container(
      height: 38,
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: AppColors.searchBarBg,
        borderRadius: AppDimensions.borderRadiusMedium,
      ),
      child: Row(
        children: ['Left Aligned', 'Right Aligned'].map((item) {
          final selected = _placement == item;
          return Expanded(
            child: GestureDetector(
              onTap: () => setState(() => _placement = item),
              child: Container(
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: selected ? AppColors.background : Colors.transparent,
                  borderRadius: AppDimensions.borderRadiusMedium,
                ),
                child: Text(
                  item,
                  style: AppTextStyles.navLabel.copyWith(
                    color: selected
                        ? AppColors.textPrimary
                        : AppColors.textSecondary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _checkRow(String label, bool value, ValueChanged<bool> onChanged) =>
      Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Row(
          children: [
            Checkbox(
              value: value,
              onChanged: (next) => onChanged(next ?? false),
              activeColor: AppColors.primaryBlue,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            Expanded(
              child: Text(
                label,
                style: AppTextStyles.cardSubtitle.copyWith(
                  color: AppColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _bottomBar(BuildContext context) => Container(
    decoration: const BoxDecoration(
      color: AppColors.background,
      border: Border(top: BorderSide(color: AppColors.cardBorder)),
    ),
    padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
    child: SafeArea(
      top: false,
      child: SizedBox(
        height: 52,
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _hasChanges ? _saveLayout : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.actionAmber,
            foregroundColor: AppColors.textPrimary,
            disabledBackgroundColor: AppColors.cardBorder.withValues(alpha: 0.5),
            disabledForegroundColor: AppColors.textSecondary.withValues(alpha: 0.6),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
            ),
          ),
          child: Text('Save Layout', style: AppTextStyles.actionButtonText),
        ),
      ),
    ),
  );
}
