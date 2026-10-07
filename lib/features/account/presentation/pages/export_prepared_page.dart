import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import 'account_page.dart';

/// Screen displaying the Export Prepared download ready view (Screen 29)
/// with full responsive support for Mobile, Tablet, and Desktop.
class ExportPreparedPage extends StatelessWidget {
  final String fileName;
  final String fileDetails;
  final int invoicesCount;
  final int productsCount;
  final int partiesCount;
  final VoidCallback? onDone;
  final VoidCallback? onBack;
  final VoidCallback? onAvatarTap;

  const ExportPreparedPage({
    super.key,
    this.fileName = 'SM-BillX-Export-2026.csv',
    this.fileDetails = '01 Apr–17 Sep 2026 · 284 KB',
    this.invoicesCount = 42,
    this.productsCount = 24,
    this.partiesCount = 18,
    this.onDone,
    this.onBack,
    this.onAvatarTap,
  });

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
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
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
        const SizedBox(height: 28),
        _buildContentSection(context),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        InkWell(
          onTap: onBack ?? () => Navigator.of(context).maybePop(),
          borderRadius: BorderRadius.circular(20),
          child: const Padding(
            padding: EdgeInsets.only(right: 12, top: 4, bottom: 4),
            child: Icon(
              Icons.chevron_left,
              size: 28,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Export Data',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Your records are ready',
                style: AppTextStyles.greetingSubtitle.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
        InkWell(
          onTap: onAvatarTap ??
              () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AccountPage()),
                );
              },
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.avatarBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text('AV', style: AppTextStyles.avatarText),
          ),
        ),
      ],
    );
  }

  Widget _buildContentSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Export prepared',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'Your selected records are available as a CSV download.',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            height: 1.45,
            color: const Color(0xFF1E293B),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          fileName,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          fileDetails,
          style: const TextStyle(
            fontSize: 13,
            color: Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 16),
        const Divider(
          color: Color(0xFFF1F5F9),
          height: 1,
          thickness: 1,
        ),
        const SizedBox(height: 16),
        _buildMetricRow('Invoices', invoicesCount),
        const SizedBox(height: 14),
        _buildMetricRow('Products', productsCount),
        const SizedBox(height: 14),
        _buildMetricRow('Parties', partiesCount),
        const SizedBox(height: 24),
        _buildHintBox(),
      ],
    );
  }

  Widget _buildMetricRow(String label, int count) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w400,
            color: Color(0xFF1E293B),
          ),
        ),
        Text(
          '$count',
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  Widget _buildHintBox() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Text(
        'Open the CSV in a spreadsheet app to review or analyse your records.',
        style: TextStyle(
          fontSize: 13.5,
          color: Color(0xFF64748B),
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: Color(0xFFF1F5F9), width: 1)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: SafeArea(
        top: false,
        child: ResponsiveScaler.centeredContainer(
          context: context,
          maxWidth: context.isDesktop ? 700 : 580,
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: onDone ?? () => Navigator.of(context).maybePop(),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE2EBF8),
                foregroundColor: const Color(0xFF0F3E99),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                'Done',
                style: AppTextStyles.actionButtonText.copyWith(
                  color: const Color(0xFF0F3E99),
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
