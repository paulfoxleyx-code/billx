import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import 'choose_image_page.dart';
import 'logo_preview_page.dart';

class MyLogoPage extends StatefulWidget {
  const MyLogoPage({super.key});

  @override
  State<MyLogoPage> createState() => _MyLogoPageState();
}

class _MyLogoPageState extends State<MyLogoPage> {
  late bool _showOnInvoices;
  late bool _showOnThermal;
  late bool _initialShowOnInvoices;
  late bool _initialShowOnThermal;
  File? _logoFile;
  File? _initialLogoFile;
  bool _hasLogo = true;
  bool _initialHasLogo = true;

  late BillingType _billingType;
  late String _activePreviewFormat; // 'invoice' or 'thermal'

  @override
  void initState() {
    super.initState();
    _showOnInvoices = true;
    _showOnThermal = true;
    _initialShowOnInvoices = true;
    _initialShowOnThermal = true;
    _billingType = BillingType.both;
    _activePreviewFormat = 'invoice';

    // Safely load active preferences from AccountBloc if available
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      try {
        final state = context.read<AccountBloc>().state;
        if (state is AccountLoadedState) {
          final prefs = state.preferences;
          setState(() {
            _billingType = prefs.billingType;
            _showOnInvoices = prefs.logoShowOnInvoice;
            _showOnThermal = prefs.logoShowOnThermal;
            _initialShowOnInvoices = _showOnInvoices;
            _initialShowOnThermal = _showOnThermal;

            if (prefs.logoPath != null && prefs.logoPath!.isNotEmpty) {
              final f = File(prefs.logoPath!);
              if (f.existsSync()) {
                _logoFile = f;
                _initialLogoFile = f;
                _hasLogo = true;
              }
            }

            if (_billingType == BillingType.thermal) {
              _activePreviewFormat = 'thermal';
            } else {
              _activePreviewFormat = 'invoice';
            }
          });
        }
      } catch (_) {}
    });
  }

  bool get _hasChanges {
    return _showOnInvoices != _initialShowOnInvoices ||
        _showOnThermal != _initialShowOnThermal ||
        _logoFile?.path != _initialLogoFile?.path ||
        _hasLogo != _initialHasLogo;
  }

  UserProfile _getProfile() {
    try {
      final state = context.read<AccountBloc>().state;
      if (state is AccountLoadedState) {
        return state.profile;
      }
    } catch (_) {}
    return const UserProfile(
      id: '1',
      name: 'Ananya Sharma',
      storeName: 'Ananya Stores',
      initials: 'AS',
      phoneNumber: '9876543210',
      email: 'ananya@example.com',
      gstin: '32ABCDE1234F1Z5',
      address: 'Market Road, Irinjalakuda',
      upiId: 'ananya@upi',
    );
  }

  OnboardingPreferences _getPreferences() {
    try {
      final state = context.read<AccountBloc>().state;
      if (state is AccountLoadedState) {
        return state.preferences;
      }
    } catch (_) {}
    return const OnboardingPreferences();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop) return;
        final shouldDiscard = await UnsavedChangesDialog.show(context);
        if (shouldDiscard && context.mounted) {
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.background,
        appBar: const CommonAppBar(
          title: 'My Logo',
          subtitle: 'Your brand on every bill',
          showBackButton: true,
          backgroundColor: AppColors.background,
        ),
        body: SafeArea(
          top: false,
          child: ResponsiveLayout(
            mobile: (context) => _buildMobile(),
            tablet: (context) => _buildTabletDesktopView(isDesktop: false),
            desktop: (context) => _buildTabletDesktopView(isDesktop: true),
          ),
        ),
        bottomNavigationBar: _buildBottomBar(context),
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
          _buildBillingModeBanner(),
          const SizedBox(height: 14),
          if (_billingType == BillingType.both) ...[
            _buildFormatSelectorPills(),
            const SizedBox(height: 16),
          ],
          _buildLogoPreviewCard(isWide: false),
          const SizedBox(height: 18),
          _buildActionsGroup(),
          const SizedBox(height: 20),
          _buildGuidelinesAndToggle(),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildTabletDesktopView({required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 1040 : 820,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Logo Preview Card & Actions
              Expanded(
                flex: isDesktop ? 5 : 5,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppDimensions.borderRadiusLarge,
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildBillingModeBanner(),
                      const SizedBox(height: 16),
                      if (_billingType == BillingType.both) ...[
                        _buildFormatSelectorPills(),
                        const SizedBox(height: 16),
                      ],
                      _buildLogoPreviewCard(isWide: true),
                      const SizedBox(height: 20),
                      _buildActionsGroup(),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),

              // Right Column: Guidelines, Display Preferences & Toggles
              Expanded(
                flex: isDesktop ? 5 : 5,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppDimensions.borderRadiusLarge,
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildGuidelinesAndToggle(),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Active Billing Mode Banner ─────────────────────────────────────────────
  Widget _buildBillingModeBanner() {
    IconData icon;
    String title;
    String subtitle;
    Color badgeColor;

    switch (_billingType) {
      case BillingType.both:
        icon = Icons.auto_awesome;
        title = 'Hybrid Billing Active';
        subtitle = 'App supports Standard Invoices (A4) & Thermal Receipts (POS)';
        badgeColor = AppColors.primaryBlue;
        break;
      case BillingType.invoice:
        icon = Icons.description_outlined;
        title = 'Standard Invoice Mode';
        subtitle = 'Formal A4 / PDF / Eco invoices for GST & tax billing';
        badgeColor = const Color(0xFF0284C7);
        break;
      case BillingType.thermal:
        icon = Icons.receipt_long_outlined;
        title = 'Thermal POS Printing Mode';
        subtitle = '58mm / 80mm fast thermal receipts via Bluetooth / USB';
        badgeColor = const Color(0xFF15803D);
        break;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: badgeColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: badgeColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.15),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, size: 18, color: badgeColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 11.5,
                    color: Color(0xFF475569),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ── Format Selector Pills (Invoice vs Thermal) ─────────────────────────────
  Widget _buildFormatSelectorPills() {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      padding: const EdgeInsets.all(4),
      child: Row(
        children: [
          Expanded(
            child: _formatPill(
              title: 'Standard Invoice (A4)',
              icon: Icons.description_outlined,
              isSelected: _activePreviewFormat == 'invoice',
              onTap: () => setState(() => _activePreviewFormat = 'invoice'),
            ),
          ),
          Expanded(
            child: _formatPill(
              title: 'Thermal POS (Receipt)',
              icon: Icons.receipt_long_outlined,
              isSelected: _activePreviewFormat == 'thermal',
              onTap: () => setState(() => _activePreviewFormat = 'thermal'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formatPill({
    required String title,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.white : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.05),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 15,
              color: isSelected ? AppColors.primaryBlue : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected ? AppColors.primaryBlue : AppColors.textSecondary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Preview Card (Invoice Header or Thermal Receipt Header) ─────────────────
  Widget _buildLogoPreviewCard({required bool isWide}) {
    if (_activePreviewFormat == 'thermal') {
      return _buildThermalLogoPreviewCard(isWide: isWide);
    }
    return _buildInvoiceLogoPreviewCard(isWide: isWide);
  }

  // Standard A4 / PDF Invoice Preview Card
  Widget _buildInvoiceLogoPreviewCard({required bool isWide}) {
    final bool fileExists = _logoFile != null && _logoFile!.existsSync();
    final profile = _getProfile();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: isWide ? 34 : 26,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueLight,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: const Color(0xFFDCE7FE)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0F3E99).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'A4 INVOICE',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F3E99),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _showOnInvoices
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showOnInvoices
                          ? Icons.check_circle_outline
                          : Icons.visibility_off_outlined,
                      size: 13,
                      color: _showOnInvoices
                          ? const Color(0xFF15803D)
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _showOnInvoices ? 'Logo Enabled' : 'Logo Hidden',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _showOnInvoices
                            ? const Color(0xFF15803D)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          if (_showOnInvoices) ...[
            if (fileExists)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.file(
                  _logoFile!,
                  width: isWide ? 100 : 80,
                  height: isWide ? 100 : 80,
                  fit: BoxFit.cover,
                  errorBuilder: (_, _, _) => Text(
                    'AS',
                    style: AppTextStyles.storeTitle.copyWith(
                      fontSize: isWide ? 44 : 38,
                      letterSpacing: 0,
                    ),
                  ),
                ),
              )
            else if (_hasLogo)
              Text(
                'AS',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: isWide ? 44 : 38,
                  letterSpacing: 0,
                ),
              )
            else
              Container(
                width: isWide ? 100 : 80,
                height: isWide ? 100 : 80,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFFCBD5E1)),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.business_outlined,
                  size: 36,
                  color: Color(0xFF94A3B8),
                ),
              ),
          ] else ...[
            Container(
              width: isWide ? 100 : 80,
              height: isWide ? 100 : 80,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFCBD5E1)),
              ),
              alignment: Alignment.center,
              child: const Icon(
                Icons.business_outlined,
                size: 36,
                color: Color(0xFF94A3B8),
              ),
            ),
          ],
          const SizedBox(height: 12),
          Text(
            profile.storeName.isNotEmpty ? profile.storeName : 'Ananya Stores',
            style: AppTextStyles.cardTitle.copyWith(fontSize: 16),
          ),
          const SizedBox(height: 6),
          Text(
            fileExists
                ? 'Custom uploaded logo'
                : (_hasLogo ? 'Current logo' : 'No logo (Business name only)'),
            style: AppTextStyles.cardSubtitle,
          ),
        ],
      ),
    );
  }

  // Thermal POS Receipt Top Center Preview Card
  Widget _buildThermalLogoPreviewCard({required bool isWide}) {
    final bool fileExists = _logoFile != null && _logoFile!.existsSync();
    final profile = _getProfile();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.symmetric(
        vertical: isWide ? 28 : 22,
        horizontal: 20,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: const Color(0xFFCBD5E1)),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF15803D).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: const Text(
                    'THERMAL POS',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF15803D),
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: _showOnThermal
                      ? const Color(0xFFDCFCE7)
                      : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      _showOnThermal
                          ? Icons.check_circle_outline
                          : Icons.visibility_off_outlined,
                      size: 13,
                      color: _showOnThermal
                          ? const Color(0xFF15803D)
                          : const Color(0xFF64748B),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      _showOnThermal ? 'Logo Enabled' : 'Logo Hidden',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: _showOnThermal
                            ? const Color(0xFF15803D)
                            : const Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Thermal Receipt Top Center Box Simulation
          Container(
            width: 240,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFE2E8F0)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                if (_showOnThermal && _hasLogo) ...[
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      border: Border.all(
                          color: const Color(0xFF0F172A), width: 1.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    clipBehavior: Clip.antiAlias,
                    alignment: Alignment.center,
                    child: fileExists
                        ? Image.file(
                            _logoFile!,
                            width: 54,
                            height: 54,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const Text(
                              'AS',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          )
                        : const Text(
                            'AS',
                            style: TextStyle(
                              fontFamily: 'monospace',
                              fontSize: 20,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    '▲ TOP CENTER LOGO ▲',
                    style: TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 8.5,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF64748B),
                    ),
                  ),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      '[No logo on receipt]',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 10,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  profile.storeName.isNotEmpty
                      ? profile.storeName.toUpperCase()
                      : 'ANANYA STORES',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 2),
                Text(
                  profile.address.isNotEmpty
                      ? profile.address
                      : 'Market Road, Irinjalakuda',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                    color: Color(0xFF64748B),
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 6),
                const Text(
                  '--------------------------------',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10,
                    color: Color(0xFFCBD5E1),
                  ),
                ),
                const SizedBox(height: 4),
                const Text(
                  'Item               Qty     Price',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 9.5,
                    color: Color(0xFF94A3B8),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _showOnThermal
                ? 'Printed at the top center of thermal rolls'
                : 'Receipt prints store name without logo',
            style: AppTextStyles.cardSubtitle,
          ),
        ],
      ),
    );
  }

  // ── Actions Group ──────────────────────────────────────────────────────────
  Widget _buildActionsGroup() {
    final profile = _getProfile();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _fullWidthButton(
          label: 'Upload new logo',
          filled: true,
          onPressed: () async {
            final File? picked = await Navigator.of(context).push<File?>(
              MaterialPageRoute(builder: (_) => const ChooseImagePage()),
            );
            if (picked != null) {
              setState(() {
                _logoFile = picked;
                _hasLogo = true;
              });
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Logo updated! Tap Save Logo to apply.'),
                    backgroundColor: Color(0xFF16A34A),
                    behavior: SnackBarBehavior.floating,
                  ),
                );
              }
            }
          },
        ),
        const SizedBox(height: 14),
        _fullWidthButton(
          label: 'Preview on invoice',
          filled: false,
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => LogoPreviewPage(
                logoFile: _logoFile,
                billingType: _billingType,
                showOnInvoice: _showOnInvoices,
                showOnThermal: _showOnThermal,
                storeName: profile.storeName.isNotEmpty
                    ? profile.storeName
                    : 'Ananya Stores',
                address: profile.address.isNotEmpty
                    ? profile.address
                    : 'Market Road, Irinjalakuda',
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        InkWell(
          onTap: _showRemoveLogoDialog,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14),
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
                        'Remove logo',
                        style: AppTextStyles.cardTitle.copyWith(
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _hasLogo
                            ? 'Use business name only'
                            : 'Logo removed · Business name active',
                        style: AppTextStyles.cardSubtitle,
                      ),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  // ── Remove Logo Confirmation Dialog ────────────────────────────────────────
  Future<void> _showRemoveLogoDialog() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (dialogCtx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.borderRadiusLarge,
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 12),
        contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.statusOverdueBg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.delete_outline,
                color: AppColors.statusOverdueText,
                size: 22,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                'Remove your current logo?',
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'New invoices and quotations will show your business name without a logo. Documents already shared will stay the same.',
              style: AppTextStyles.cardSubtitle.copyWith(
                fontSize: 14,
                height: 1.45,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.searchBarBg,
                borderRadius: AppDimensions.borderRadiusMedium,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.info_outline,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'You can upload another logo at any time.',
                      style: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 12.5,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(false),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(
                      color: AppColors.primaryBlue,
                      width: 1.5,
                    ),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                    ),
                  ),
                  child: Text(
                    'Keep Logo',
                    style: AppTextStyles.actionButtonText.copyWith(
                      color: AppColors.primaryBlue,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(dialogCtx).pop(true),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.statusOverdueText,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                    ),
                  ),
                  child: Text(
                    'Remove Logo',
                    style: AppTextStyles.actionButtonText.copyWith(
                      color: Colors.white,
                      fontSize: 14,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );

    if (confirmed == true && mounted) {
      setState(() {
        _logoFile = null;
        _hasLogo = false;
        _initialLogoFile = null;
        _initialHasLogo = false;
      });

      try {
        final currentPrefs = _getPreferences();
        final updatedPrefs = currentPrefs.copyWith(
          logoPath: '',
        );
        context.read<AccountBloc>().add(SavePreferencesEvent(updatedPrefs));
      } catch (_) {}

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Logo removed. Business name will be used on bills.'),
          backgroundColor: Color(0xFF15803D),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  // ── Guidelines & Format Target Toggles ─────────────────────────────────────
  Widget _buildGuidelinesAndToggle() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Logo guidelines',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 14),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          decoration: BoxDecoration(
            color: AppColors.primaryBlueLight,
            borderRadius: AppDimensions.borderRadiusLarge,
          ),
          child: Text(
            'PNG or JPG · Up to 5 MB\nA square image with a clear background works best.\nKeep important details away from the edges.',
            style: AppTextStyles.cardSubtitle,
          ),
        ),
        const SizedBox(height: 22),

        // Destination Selection Title
        Text(
          'Where should your logo appear?',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 6),
        Text(
          'Choose which bill formats display your store brand logo.',
          style: AppTextStyles.cardSubtitle,
        ),
        const SizedBox(height: 14),

        // Quick destination selector if Hybrid mode
        if (_billingType == BillingType.both) ...[
          _buildQuickDestinationSelector(),
          const SizedBox(height: 14),
        ],

        // Toggle: Standard Invoice
        _buildInvoiceToggle(),

        // Toggle: Thermal POS Receipts
        _buildThermalToggle(),

        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF8FAFC),
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: const Color(0xFFE2E8F0)),
          ),
          child: Row(
            children: [
              const Icon(Icons.print_outlined,
                  size: 20, color: AppColors.primaryBlue),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Printed at the top of 58mm/80mm thermal receipts and PDF invoices.',
                  style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // Quick preset chips (Both | Invoices | Thermal)
  Widget _buildQuickDestinationSelector() {
    final isBoth = _showOnInvoices && _showOnThermal;
    final isInvoiceOnly = _showOnInvoices && !_showOnThermal;
    final isThermalOnly = !_showOnInvoices && _showOnThermal;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ChoiceChip(
          label: const Text('Both Formats'),
          selected: isBoth,
          onSelected: (val) {
            if (val) {
              setState(() {
                _showOnInvoices = true;
                _showOnThermal = true;
              });
            }
          },
          selectedColor: AppColors.primaryBlueLight,
          labelStyle: TextStyle(
            color: isBoth ? AppColors.primaryBlue : AppColors.textSecondary,
            fontWeight: isBoth ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12,
          ),
        ),
        ChoiceChip(
          label: const Text('Invoices Only'),
          selected: isInvoiceOnly,
          onSelected: (val) {
            if (val) {
              setState(() {
                _showOnInvoices = true;
                _showOnThermal = false;
                _activePreviewFormat = 'invoice';
              });
            }
          },
          selectedColor: AppColors.primaryBlueLight,
          labelStyle: TextStyle(
            color: isInvoiceOnly
                ? AppColors.primaryBlue
                : AppColors.textSecondary,
            fontWeight: isInvoiceOnly ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12,
          ),
        ),
        ChoiceChip(
          label: const Text('Thermal Only'),
          selected: isThermalOnly,
          onSelected: (val) {
            if (val) {
              setState(() {
                _showOnInvoices = false;
                _showOnThermal = true;
                _activePreviewFormat = 'thermal';
              });
            }
          },
          selectedColor: AppColors.primaryBlueLight,
          labelStyle: TextStyle(
            color: isThermalOnly
                ? AppColors.primaryBlue
                : AppColors.textSecondary,
            fontWeight: isThermalOnly ? FontWeight.w700 : FontWeight.w500,
            fontSize: 12,
          ),
        ),
      ],
    );
  }

  Widget _buildInvoiceToggle() {
    return Container(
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
                  'Show on invoices',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Include your logo on shared bills',
                  style: AppTextStyles.cardSubtitle,
                ),
              ],
            ),
          ),
          Switch(
            value: _showOnInvoices,
            onChanged: (value) => setState(() => _showOnInvoices = value),
            activeThumbColor: AppColors.textWhite,
            activeTrackColor: AppColors.primaryBlue,
            inactiveThumbColor: AppColors.background,
            inactiveTrackColor: AppColors.cardBorder,
          ),
        ],
      ),
    );
  }

  Widget _buildThermalToggle() {
    return Container(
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
                  'Show on thermal receipts',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Print logo at the top center of POS receipts',
                  style: AppTextStyles.cardSubtitle,
                ),
              ],
            ),
          ),
          Switch(
            value: _showOnThermal,
            onChanged: (value) => setState(() => _showOnThermal = value),
            activeThumbColor: AppColors.textWhite,
            activeTrackColor: AppColors.primaryBlue,
            inactiveThumbColor: AppColors.background,
            inactiveTrackColor: AppColors.cardBorder,
          ),
        ],
      ),
    );
  }

  Widget _fullWidthButton({
    required String label,
    required bool filled,
    required VoidCallback onPressed,
  }) {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: filled
          ? ElevatedButton(
              onPressed: onPressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlueLight,
                foregroundColor: AppColors.primaryBlue,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                ),
              ),
              child: Text(
                label,
                style: AppTextStyles.actionButtonText.copyWith(
                  color: AppColors.primaryBlue,
                ),
              ),
            )
          : OutlinedButton(
              onPressed: onPressed,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: const BorderSide(
                  color: AppColors.primaryBlue,
                  width: 1.5,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                ),
              ),
              child: Text(
                label,
                style: AppTextStyles.actionButtonText.copyWith(
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _hasChanges ? _savePreferences : null,
            style: ElevatedButton.styleFrom(
              backgroundColor:
                  _hasChanges ? AppColors.actionAmber : const Color(0xFFE2E8F0),
              foregroundColor:
                  _hasChanges ? Colors.white : const Color(0xFF94A3B8),
              disabledBackgroundColor: const Color(0xFFE2E8F0),
              disabledForegroundColor: const Color(0xFF94A3B8),
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
            ),
            child: Text(
              'Save Logo',
              style: AppTextStyles.actionButtonText.copyWith(fontSize: 16),
            ),
          ),
        ),
      ),
    );
  }

  void _savePreferences() {
    try {
      final currentPrefs = _getPreferences();
      final updatedPrefs = currentPrefs.copyWith(
        logoShowOnInvoice: _showOnInvoices,
        logoShowOnThermal: _showOnThermal,
        logoPath: _logoFile?.path,
      );
      context
          .read<AccountBloc>()
          .add(SavePreferencesEvent(updatedPrefs));
    } catch (_) {}

    setState(() {
      _initialShowOnInvoices = _showOnInvoices;
      _initialShowOnThermal = _showOnThermal;
      _initialLogoFile = _logoFile;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Logo preferences saved'),
        behavior: SnackBarBehavior.floating,
        backgroundColor: Color(0xFF15803D),
      ),
    );
  }
}
