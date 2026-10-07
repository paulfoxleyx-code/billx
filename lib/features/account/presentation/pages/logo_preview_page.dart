import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';

class LogoPreviewPage extends StatelessWidget {
  const LogoPreviewPage({super.key});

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
              Text('Logo Preview', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Invoice branding preview', style: AppTextStyles.greetingSubtitle),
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
        Row(
          children: [
            Container(
              width: 56,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.primaryBlueLight,
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
              alignment: Alignment.center,
              child: Text('AS', style: AppTextStyles.storeTitle.copyWith(fontSize: 25)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Ananya Stores', style: AppTextStyles.cardTitle.copyWith(fontSize: 16)),
                  const SizedBox(height: 5),
                  Text('Market Road, Irinjalakuda', style: AppTextStyles.cardSubtitle),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),
        const Divider(color: AppColors.cardBorder),
        const SizedBox(height: 20),
        Text('TAX INVOICE', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        Text('INV-2026-048 · 17 Sep 2026', style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary)),
        const SizedBox(height: 20),
        Text('Bill to · Kavya Traders', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        _item('A4 Copier Paper', '5 packs × ₹400', '₹2,000'),
        _item('Ballpoint Pens', '10 boxes × ₹100', '₹1,000'),
        _totalRow('GST · 18%', '₹540', bottomBorder: true),
        const SizedBox(height: 18),
        Text('₹3,540', style: AppTextStyles.storeTitle.copyWith(fontSize: 32, letterSpacing: -0.8)),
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
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                  ),
                  child: Text('Back to Logo', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Logo preferences saved'), behavior: SnackBarBehavior.floating),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.actionAmber,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                  ),
                  child: Text('Save Logo', style: AppTextStyles.actionButtonText),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
