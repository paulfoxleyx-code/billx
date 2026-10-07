import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';

class QuotePreviewPage extends StatelessWidget {
  const QuotePreviewPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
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
        children: [_buildHeader(context), const SizedBox(height: 24), _buildContent()],
      ),
    );
  }

  Widget _buildConstrained(BuildContext context, {required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 680 : 560),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_buildHeader(context), const SizedBox(height: 24), _buildContent()],
          ),
        ),
      ),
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
              Text('Quote Preview', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('QT-2026-014', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: AppColors.avatarBg, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text('AV', style: AppTextStyles.avatarText),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ananya Stores', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        Text('GSTIN: 32ABCDE1234F1Z5', style: AppTextStyles.cardSubtitle),
        const SizedBox(height: 18),
        _statusChip(),
        const SizedBox(height: 20),
        Text('QUOTATION', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        Text('Prepared for Kavya Traders', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        Text('17 Sep 2026 · Valid until 24 Sep 2026', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 20),
        _item('A4 Copier Paper', '5 packs × ₹400', '₹2,000'),
        _item('Ballpoint Pens', '10 boxes × ₹100', '₹1,000'),
        const SizedBox(height: 14),
        _totalRow('Subtotal', '₹3,000.00'),
        _totalRow('GST (18%)', '₹540.00', bottomBorder: true),
        const SizedBox(height: 18),
        Text('₹3,540', style: AppTextStyles.storeTitle.copyWith(fontSize: 32, letterSpacing: -0.8)),
        const SizedBox(height: 2),
        Text('Quoted total', style: AppTextStyles.cardSubtitle),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryBlueLight,
            borderRadius: AppDimensions.borderRadiusLarge,
          ),
          child: Text('Quote valid until 24 Sep 2026', style: AppTextStyles.cardSubtitle),
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _statusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryBlueLight,
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text('Sent', style: AppTextStyles.pillBadgeText.copyWith(color: AppColors.textPrimary)),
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
                Text(name, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w600)),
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
          ? const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.cardBorder)))
          : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
          Text(value, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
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
                  onPressed: () => _showMessage(context, 'Quote shared successfully'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                  ),
                  child: Text('Share Quote', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: () => _showMessage(context, 'Create bill coming soon'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.actionAmber,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                  ),
                  child: Text('Create Bill', style: AppTextStyles.actionButtonText),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showMessage(BuildContext context, String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }
}
