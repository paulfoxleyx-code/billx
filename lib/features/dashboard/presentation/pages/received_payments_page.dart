import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';

class ReceivedPaymentsPage extends StatelessWidget {
  const ReceivedPaymentsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false),
          tablet: (context) => _buildContent(context, isDesktop: false),
          desktop: (context) => _buildContent(context, isDesktop: true),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SizedBox(height: 28),
          Text('₹1,42,800', style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Received across 34 invoices', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 22),
          Text('Payment method', style: AppTextStyles.cardTitle.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          _field(),
          const SizedBox(height: 18),
          _paymentRow('Kavya Traders', 'INV-048 · UPI · 17 Sep', '₹3,540'),
          _paymentRow('Meera Stores', 'INV-046 · Cash · 16 Sep', '₹6,800'),
          _paymentRow('Rahul Menon', 'INV-031 · UPI · 10 Sep', '₹4,800'),
          const SizedBox(height: 8),
          Text('By payment method', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 14),
          _summaryRow('UPI', '₹98,500'),
          _summaryRow('Cash', '₹31,300'),
          _summaryRow('Bank transfer', '₹13,000'),
        ],
      ),
    );

    if (isDesktop) {
      return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: content));
    }
    return content;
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
              Text('Received Payments', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('September 2026', style: AppTextStyles.greetingSubtitle),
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

  Widget _field() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
      decoration: BoxDecoration(color: AppColors.searchBarBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text('All methods', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15)),
    );
  }

  Widget _paymentRow(String name, String subtitle, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.cardBorder))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 5),
                Text(subtitle, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
              ],
            ),
          ),
          Text(amount, style: AppTextStyles.cardTitle.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
          const SizedBox(width: 10),
          const Icon(Icons.chevron_right, size: 22),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400))),
          Text(value, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
