import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../domain/entities/invoice_layout_template.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../widgets/invoice_layout_preview_modal.dart';

/// Dedicated Onboarding / Settings Screen for selecting the default Invoice Layout.
/// Displays the 3 available templates: Classic (Recommended), Compact, and Modern Branded.
class SelectInvoiceLayoutPage extends StatefulWidget {
  final String? initialLayout;
  final VoidCallback? onContinue;
  final bool isStandalone;

  const SelectInvoiceLayoutPage({
    super.key,
    this.initialLayout,
    this.onContinue,
    this.isStandalone = false,
  });

  @override
  State<SelectInvoiceLayoutPage> createState() => _SelectInvoiceLayoutPageState();
}

class _SelectInvoiceLayoutPageState extends State<SelectInvoiceLayoutPage> {
  late String _selectedLayout;

  @override
  void initState() {
    super.initState();
    _selectedLayout = widget.initialLayout ?? 'Classic';
    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        _selectedLayout = widget.initialLayout ?? accountState.preferences.invoiceLayout;
      }
    } catch (_) {}
  }

  void _onLayoutSelected(String layoutKey) {
    setState(() {
      _selectedLayout = layoutKey;
    });
  }

  void _saveAndContinue() {
    try {
      final accountBloc = context.read<AccountBloc>();
      final state = accountBloc.state;
      OnboardingPreferences currentPrefs = const OnboardingPreferences();
      if (state is AccountLoadedState) {
        currentPrefs = state.preferences;
      }
      final updated = currentPrefs.copyWith(invoiceLayout: _selectedLayout);
      accountBloc.add(SavePreferencesEvent(updated));
    } catch (_) {}

    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Default invoice layout set to "$_selectedLayout"'),
        backgroundColor: AppColors.primaryBlue,
        duration: const Duration(seconds: 2),
      ),
    );

    if (widget.onContinue != null) {
      widget.onContinue!();
    } else {
      Navigator.of(context).maybePop(_selectedLayout);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildMobileView(context),
          tablet: (context) => _buildTabletView(context),
          desktop: (context) => _buildDesktopView(context),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: _buildMainColumn(context),
    );
  }

  Widget _buildTabletView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingTablet,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 580,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildDesktopView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingDesktop,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 680,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildMainColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context),
        const SizedBox(height: 24),
        ...InvoiceLayoutTemplate.defaultTemplates.map((template) {
          final isSelected = _selectedLayout.toLowerCase() == template.id.toLowerCase();
          return Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: _buildLayoutCard(template, isSelected),
          );
        }),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2EBF8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'INVOICE TEMPLATES',
                  style: TextStyle(
                    color: Color(0xFF0F3E99),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Choose Invoice Layout',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Select which template to use as your default PDF invoice. You can change this anytime.',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 13.5,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildLayoutCard(InvoiceLayoutTemplate template, bool isSelected) {
    return InkWell(
      onTap: () => _onLayoutSelected(template.id),
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueLight : AppColors.background,
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : AppColors.cardBorder,
            width: isSelected ? 1.8 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isSelected
                  ? AppColors.primaryBlue.withValues(alpha: 0.08)
                  : Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    template.title,
                    style: AppTextStyles.cardTitle.copyWith(
                      color: isSelected ? AppColors.primaryBlue : AppColors.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFDCFCE7),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: const Color(0xFF86EFAC)),
                  ),
                  child: Text(
                    template.badge,
                    style: const TextStyle(
                      color: Color(0xFF15803D),
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                    ),
                  ),
                ),
                if (isSelected) ...[
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: AppColors.primaryBlue,
                      borderRadius: AppDimensions.borderRadiusMedium,
                    ),
                    child: Text(
                      'ACTIVE',
                      style: AppTextStyles.navLabel.copyWith(
                        color: AppColors.textWhite,
                        fontSize: 9,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ],
            ),
            const SizedBox(height: 8),
            Text(template.description, style: AppTextStyles.cardSubtitle),
            const SizedBox(height: 14),

            // Mini visual preview
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppColors.scaffoldBackground,
                borderRadius: AppDimensions.borderRadiusMedium,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: _buildMiniPreview(template.id),
            ),
            const SizedBox(height: 12),

            // Radio + Full Preview Action
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
                        size: 18,
                        color: isSelected ? AppColors.primaryBlue : AppColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          isSelected ? 'Selected Default' : 'Tap to Select',
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                            color: isSelected ? AppColors.primaryBlue : AppColors.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                TextButton.icon(
                  onPressed: () {
                    InvoiceLayoutPreviewModal.show(
                      context,
                      layoutKey: template.id,
                      layoutTitle: template.title,
                      isCurrentlySelected: isSelected,
                      onSelect: () => _onLayoutSelected(template.id),
                    );
                  },
                  icon: const Icon(Icons.fullscreen, size: 16, color: AppColors.primaryBlue),
                  label: const Text(
                    'Full Preview',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  style: TextButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    visualDensity: VisualDensity.compact,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniPreview(String layoutId) {
    if (layoutId == 'Compact') {
      return _buildCompactMiniPreview();
    } else if (layoutId == 'Modern Branded') {
      return _buildModernMiniPreview();
    }
    return _buildClassicMiniPreview();
  }

  Widget _buildClassicMiniPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 80,
                  height: 7,
                  decoration: BoxDecoration(
                    color: AppColors.primaryBlue,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 50,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.textTertiary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Container(
                  width: 60,
                  height: 6,
                  decoration: BoxDecoration(
                    color: AppColors.textPrimary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  width: 40,
                  height: 5,
                  decoration: BoxDecoration(
                    color: AppColors.textTertiary,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 10),
        Container(
          height: 14,
          padding: const EdgeInsets.symmetric(horizontal: 6),
          decoration: BoxDecoration(
            color: AppColors.cardBorder.withValues(alpha: 0.6),
            borderRadius: BorderRadius.circular(2),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: const [
              Text('ITEM', style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              Text('QTY', style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              Text('PRICE', style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              Text('TOTAL', style: TextStyle(fontSize: 7, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
            ],
          ),
        ),
        const SizedBox(height: 5),
        _miniRow('A4 Copier Paper', '5', '₹400', '₹2,000'),
        const SizedBox(height: 3),
        _miniRow('Ballpoint Pens (Box)', '10', '₹100', '₹1,000'),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(width: 50, height: 4, color: AppColors.cardBorder),
            const Row(
              children: [
                Text('Total: ', style: TextStyle(fontSize: 8, color: AppColors.textSecondary)),
                Text('₹3,000', style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: AppColors.primaryBlue)),
              ],
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCompactMiniPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Container(width: 70, height: 6, color: AppColors.textPrimary),
            Container(width: 45, height: 5, color: AppColors.textTertiary),
          ],
        ),
        const SizedBox(height: 6),
        Container(height: 1, color: AppColors.cardBorder),
        const SizedBox(height: 4),
        _miniRow('1. Parle-G Biscuit 250g', '2', '₹25', '₹50'),
        const SizedBox(height: 2),
        _miniRow('2. Tata Salt 1kg', '1', '₹28', '₹28'),
        const SizedBox(height: 2),
        _miniRow('3. Fortune Sunflower Oil 1L', '1', '₹145', '₹145'),
        const SizedBox(height: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(2),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('3 Items Billed', style: TextStyle(fontSize: 7, color: AppColors.textSecondary)),
              Text('Total: ₹223', style: TextStyle(fontSize: 8, fontWeight: FontWeight.bold, color: AppColors.textPrimary)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildModernMiniPreview() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: AppColors.primaryBlue,
            borderRadius: BorderRadius.circular(4),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    width: 8,
                    height: 8,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                  ),
                  const SizedBox(width: 5),
                  Container(width: 60, height: 6, color: Colors.white),
                ],
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1.5),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(3),
                ),
                child: const Text(
                  'GST INVOICE',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 6,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: AppColors.cardBorder, width: 0.7),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('BILL TO', style: TextStyle(fontSize: 6, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                    const SizedBox(height: 2),
                    Container(width: 45, height: 4, color: AppColors.textPrimary),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(3),
                  border: Border.all(color: AppColors.cardBorder, width: 0.7),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('INVOICE NO', style: TextStyle(fontSize: 6, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
                    const SizedBox(height: 2),
                    Container(width: 40, height: 4, color: AppColors.primaryBlue),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border.all(color: AppColors.cardBorder),
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: const Icon(Icons.qr_code_2, size: 12, color: AppColors.textPrimary),
                ),
                const SizedBox(width: 4),
                const Text('UPI QR', style: TextStyle(fontSize: 6, fontWeight: FontWeight.bold, color: AppColors.textSecondary)),
              ],
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: AppColors.primaryBlue.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const Text(
                '₹4,484',
                style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: AppColors.primaryBlue),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _miniRow(String name, String qty, String price, String total) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          flex: 3,
          child: Text(name, style: const TextStyle(fontSize: 7, fontWeight: FontWeight.w500)),
        ),
        Expanded(
          flex: 1,
          child: Text(qty, textAlign: TextAlign.center, style: const TextStyle(fontSize: 7, color: AppColors.textSecondary)),
        ),
        Expanded(
          flex: 1,
          child: Text(price, textAlign: TextAlign.right, style: const TextStyle(fontSize: 7, color: AppColors.textSecondary)),
        ),
        Expanded(
          flex: 1,
          child: Text(total, textAlign: TextAlign.right, style: const TextStyle(fontSize: 7, fontWeight: FontWeight.w600)),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SafeArea(
        top: false,
        child: ResponsiveScaler.centeredContainer(
          context: context,
          maxWidth: context.isDesktop ? 680 : 580,
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _saveAndContinue,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      'Set as Default & Continue',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 18, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
