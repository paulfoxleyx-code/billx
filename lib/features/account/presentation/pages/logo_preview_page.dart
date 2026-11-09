import 'dart:io';

import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../domain/entities/onboarding_preferences.dart';

class LogoPreviewPage extends StatefulWidget {
  final File? logoFile;
  final BillingType billingType;
  final bool showOnInvoice;
  final bool showOnThermal;
  final String storeName;
  final String address;
  final String gstin;

  const LogoPreviewPage({
    super.key,
    this.logoFile,
    this.billingType = BillingType.both,
    this.showOnInvoice = true,
    this.showOnThermal = true,
    this.storeName = 'Your Store',
    this.address = 'Business Address',
    this.gstin = '',
  });

  @override
  State<LogoPreviewPage> createState() => _LogoPreviewPageState();
}

class _LogoPreviewPageState extends State<LogoPreviewPage> {
  late String _currentFormat; // 'invoice' or 'thermal'

  @override
  void initState() {
    super.initState();
    _currentFormat =
        widget.billingType == BillingType.thermal ? 'thermal' : 'invoice';
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;
    final isThermal = _currentFormat == 'thermal';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Logo Preview',
              subtitle: isThermal
                  ? 'Thermal POS receipt branding preview'
                  : 'Invoice branding preview',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(context),
          tablet: (context) => _buildConstrained(context, isDesktop: false),
          desktop: (context) => _buildConstrained(context, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildMobile(BuildContext context) {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SizedBox(height: 20),
          if (widget.billingType == BillingType.both) ...[
            _buildFormatSwitcher(),
            const SizedBox(height: 20),
          ],
          _buildActiveFormatContent(),
        ],
      ),
    );
  }

  Widget _buildConstrained(BuildContext context, {required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (widget.billingType == BillingType.both) ...[
                _buildFormatSwitcher(),
                const SizedBox(height: 20),
              ],
              _buildActiveFormatContent(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final isThermal = _currentFormat == 'thermal';
    return Row(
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
                'Logo Preview',
                style: AppTextStyles.storeTitle.copyWith(fontSize: 26),
              ),
              const SizedBox(height: 2),
              Text(
                isThermal
                    ? 'Thermal POS receipt branding preview'
                    : 'Invoice branding preview',
                style: AppTextStyles.greetingSubtitle,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormatSwitcher() {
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
            child: _formatTabItem(
              title: 'Standard Invoice (A4)',
              icon: Icons.description_outlined,
              isSelected: _currentFormat == 'invoice',
              onTap: () => setState(() => _currentFormat = 'invoice'),
            ),
          ),
          Expanded(
            child: _formatTabItem(
              title: 'Thermal POS (Receipt)',
              icon: Icons.receipt_long_outlined,
              isSelected: _currentFormat == 'thermal',
              onTap: () => setState(() => _currentFormat = 'thermal'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formatTabItem({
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
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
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
              size: 16,
              color: isSelected ? AppColors.primaryBlue : AppColors.textSecondary,
            ),
            const SizedBox(width: 6),
            Flexible(
              child: Text(
                title,
                style: TextStyle(
                  fontSize: 12.5,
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

  Widget _buildActiveFormatContent() {
    if (_currentFormat == 'thermal') {
      return _buildThermalContent();
    }
    return _buildInvoiceContent();
  }

  // ── Standard Invoice (A4 / PDF) Preview ─────────────────────────────────────
  Widget _buildInvoiceContent() {
    final bool fileExists =
        widget.logoFile != null && widget.logoFile!.existsSync();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!widget.showOnInvoice)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Row(
              children: [
                Icon(Icons.visibility_off_outlined,
                    size: 18, color: Color(0xFFB45309)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Logo is currently turned off for standard invoices.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Row(
          children: [
            if (widget.showOnInvoice)
              Container(
                width: 56,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueLight,
                  borderRadius: AppDimensions.borderRadiusLarge,
                ),
                alignment: Alignment.center,
                clipBehavior: Clip.antiAlias,
                child: fileExists
                    ? Image.file(
                        widget.logoFile!,
                        width: 56,
                        height: 52,
                        fit: BoxFit.cover,
                        errorBuilder: (_, _, _) => Text(
                          'AS',
                          style: AppTextStyles.storeTitle.copyWith(fontSize: 25),
                        ),
                      )
                    : Text(
                        'AS',
                        style: AppTextStyles.storeTitle.copyWith(fontSize: 25),
                      ),
              )
            else
              Container(
                width: 56,
                height: 52,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: AppDimensions.borderRadiusLarge,
                  border: Border.all(color: AppColors.cardBorder),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.business_outlined,
                  color: AppColors.textSecondary,
                  size: 24,
                ),
              ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.storeName,
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 16),
                  ),
                  const SizedBox(height: 5),
                  Text(widget.address, style: AppTextStyles.cardSubtitle),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Divider(color: AppColors.cardBorder),
        const SizedBox(height: 20),
        Text('TAX INVOICE',
            style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        Text('INV-PREVIEW · Sample Bill',
            style: AppTextStyles.cardSubtitle
                .copyWith(color: AppColors.textPrimary)),
        const SizedBox(height: 20),
        Text('Bill to · Customer Name',
            style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        _item('Product / Service Item 1', '5 units × ₹400', '₹2,000'),
        _item('Product / Service Item 2', '10 units × ₹100', '₹1,000'),
        _totalRow('GST · 18%', '₹540', bottomBorder: true),
        const SizedBox(height: 18),
        Text('₹3,540',
            style: AppTextStyles.storeTitle
                .copyWith(fontSize: 32, letterSpacing: -0.8)),
        const SizedBox(height: 2),
        Text('Invoice total', style: AppTextStyles.cardSubtitle),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: AppColors.primaryBlueLight,
            borderRadius: AppDimensions.borderRadiusLarge,
          ),
          child: Text(
            'This preview shows how your logo and business name\nappear on a shared document.',
            style: AppTextStyles.cardSubtitle,
          ),
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  // ── Thermal POS Receipt (58mm / 80mm) Preview ──────────────────────────────
  Widget _buildThermalContent() {
    final bool fileExists =
        widget.logoFile != null && widget.logoFile!.existsSync();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!widget.showOnThermal)
          Container(
            width: double.infinity,
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: const Color(0xFFFEF3C7),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFFFDE68A)),
            ),
            child: const Row(
              children: [
                Icon(Icons.visibility_off_outlined,
                    size: 18, color: Color(0xFFB45309)),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Logo is currently turned off for thermal POS receipts.',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ),
          ),
        // Realistic Thermal Receipt Paper Container
        Center(
          child: Container(
            width: 300,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
            decoration: BoxDecoration(
              color: const Color(0xFFFCFCFD),
              borderRadius: BorderRadius.circular(12),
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
                // ── THERMAL LOGO: Centered at Top of Receipt ──
                if (widget.showOnThermal) ...[
                  SizedBox(
                    width: 58,
                    height: 58,
                    child: Center(
                      child: fileExists
                          ? Image.file(
                              widget.logoFile!,
                              width: 58,
                              height: 58,
                              fit: BoxFit.contain,
                              errorBuilder: (_, _, _) => const Text(
                                'AS',
                                style: TextStyle(
                                  fontFamily: 'monospace',
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  color: Color(0xFF0F172A),
                                ),
                              ),
                            )
                          : const Text(
                              'AS',
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 24,
                                fontWeight: FontWeight.w900,
                                color: Color(0xFF0F172A),
                              ),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ] else ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      '[No logo on receipt]',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 11,
                        color: Color(0xFF94A3B8),
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                // Store Name & Contact Centered
                Text(
                  widget.storeName.isNotEmpty
                      ? widget.storeName.toUpperCase()
                      : 'YOUR STORE',
                  style: const TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                if (widget.address.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.address,
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11.5,
                      color: Color(0xFF475569),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                if (widget.gstin.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    'GSTIN: ${widget.gstin}',
                    style: const TextStyle(
                      fontFamily: 'monospace',
                      fontSize: 11,
                      color: Color(0xFF64748B),
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
                const SizedBox(height: 10),
                const Text(
                  '--------------------------------',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 6),
                // Items
                _thermalItem('Item 1', '5x', '₹2,000'),
                _thermalItem('Item 2', '10x', '₹1,000'),
                const SizedBox(height: 6),
                const Text(
                  '--------------------------------',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: const [
                    Text(
                      'TOTAL DUE',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      '₹3,540',
                      style: TextStyle(
                        fontFamily: 'monospace',
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                const Text(
                  '--------------------------------',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    color: Color(0xFF94A3B8),
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  '||| | |||| | ||| || |||| ||',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 14,
                    letterSpacing: 2,
                    color: Color(0xFF334155),
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Thank you for your business! Visit again.',
                  style: TextStyle(
                    fontFamily: 'monospace',
                    fontSize: 10.5,
                    color: Color(0xFF64748B),
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 24),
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
                  'Thermal receipts print in monochrome (black/white) at the top center of 58mm & 80mm roll paper.',
                  style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _thermalItem(String name, String qty, String amount) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Text(
              '$name $qty',
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 11.5,
                color: Color(0xFF1E293B),
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          Text(
            amount,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _item(String name, String detail, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name,
                    style: AppTextStyles.cardTitle
                        .copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 5),
                Text(detail, style: AppTextStyles.cardSubtitle),
              ],
            ),
          ),
          Text(amount, style: AppTextStyles.billAmount.copyWith(fontSize: 19)),
        ],
      ),
    );
  }

  Widget _totalRow(String label, String value, {bool bottomBorder = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: bottomBorder
          ? const BoxDecoration(
              border: Border(bottom: BorderSide(color: AppColors.cardBorder)))
          : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style:
                  AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
          Text(value,
              style:
                  AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        ],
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
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(
                        color: AppColors.primaryBlue, width: 1.5),
                    shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusLarge),
                  ),
                  child: Text('Back to Logo',
                      style: AppTextStyles.actionButtonText
                          .copyWith(color: AppColors.primaryBlue)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                        content: Text('Logo preferences saved'),
                        behavior: SnackBarBehavior.floating),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.actionAmber,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                        borderRadius: AppDimensions.borderRadiusLarge),
                  ),
                  child:
                      Text('Save Logo', style: AppTextStyles.actionButtonText),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
