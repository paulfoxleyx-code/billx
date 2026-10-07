import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import 'bank_account_page.dart';
import 'upi_details_page.dart';

class PaymentDetailsPage extends StatelessWidget {
  const PaymentDetailsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CommonAppBar(
        title: 'Payment Details',
        subtitle: 'Let clients pay you easily',
        showBackButton: true,
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        top: false,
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
        children: [const SizedBox(height: 12), _buildContent(context)],
      ),
    );
  }

  Widget _buildConstrained(BuildContext context, {required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 680 : 560),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [const SizedBox(height: 12), _buildContent(context)],
          ),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Payment methods', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        _paymentMethod(
          title: 'Bank account',
          subtitle: 'HDFC Bank · ending 4821',
          status: 'Default',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BankAccountPage()),
          ),
        ),
        _paymentMethod(
          title: 'UPI details',
          subtitle: 'ananyastores@upi',
          status: 'Enabled',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const UpiDetailsPage()),
          ),
        ),
        const SizedBox(height: 20),
        Text('Accepted payments', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        const _PaymentToggle(
          title: 'UPI',
          subtitle: 'Accept payments to your UPI ID',
          initialValue: true,
        ),
        const _PaymentToggle(
          title: 'Bank transfer',
          subtitle: 'Show bank details on invoices',
          initialValue: true,
        ),
        const _PaymentToggle(
          title: 'Cash',
          subtitle: 'Record cash received at the counter',
          initialValue: true,
        ),
        const _PaymentToggle(
          title: 'Card',
          subtitle: 'Record card payments',
          initialValue: false,
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _paymentMethod({
    required String title,
    required String subtitle,
    required String status,
    VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Container(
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
                  Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTextStyles.cardSubtitle),
                ],
              ),
            ),
            Text(status, style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary)),
            const SizedBox(width: 10),
            const Icon(Icons.chevron_right, size: 20, color: AppColors.textSecondary),
          ],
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
            onPressed: () {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('Payment preferences saved'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: AppColors.textPrimary,
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Save Preferences', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16)),
          ),
        ),
      ),
    );
  }
}

class _PaymentToggle extends StatefulWidget {
  final String title;
  final String subtitle;
  final bool initialValue;

  const _PaymentToggle({
    required this.title,
    required this.subtitle,
    required this.initialValue,
  });

  @override
  State<_PaymentToggle> createState() => _PaymentToggleState();
}

class _PaymentToggleState extends State<_PaymentToggle> {
  late bool _value = widget.initialValue;

  @override
  Widget build(BuildContext context) {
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
                Text(widget.title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
                Text(widget.subtitle, style: AppTextStyles.cardSubtitle),
              ],
            ),
          ),
          Switch(
            value: _value,
            onChanged: (value) => setState(() => _value = value),
            activeThumbColor: AppColors.textWhite,
            activeTrackColor: AppColors.primaryBlue,
            inactiveThumbColor: AppColors.background,
            inactiveTrackColor: AppColors.cardBorder,
          ),
        ],
      ),
    );
  }
}
