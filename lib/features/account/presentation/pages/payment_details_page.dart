import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import 'bank_account_page.dart';
import 'upi_details_page.dart';

class PaymentDetailsPage extends StatefulWidget {
  const PaymentDetailsPage({super.key});

  @override
  State<PaymentDetailsPage> createState() => _PaymentDetailsPageState();
}

class _PaymentDetailsPageState extends State<PaymentDetailsPage> {
  bool _upi = true;
  bool _bank = true;
  bool _cash = true;
  bool _card = false;

  @override
  void initState() {
    super.initState();
    _loadAcceptedPayments();
  }

  Future<void> _loadAcceptedPayments() async {
    try {
      final saved = await InjectionContainer.preferencesLocalDataSource
          .getAcceptedPayments();
      if (!mounted) return;
      setState(() {
        _upi = saved['upi'] ?? true;
        _bank = saved['bank'] ?? true;
        _cash = saved['cash'] ?? true;
        _card = saved['card'] ?? false;
      });
    } catch (_) {}
  }

  void _persistAcceptedPayments() {
    try {
      InjectionContainer.preferencesLocalDataSource.saveAcceptedPayments({
        'upi': _upi,
        'bank': _bank,
        'cash': _cash,
        'card': _card,
      });
    } catch (_) {}
  }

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
    return TabletConstrainedBody.form(
      isDesktop: isDesktop,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [const SizedBox(height: 12), _buildContent(context)],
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
          subtitle: 'Bank account preferences',
          status: 'Default',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const BankAccountPage()),
          ),
        ),
        _paymentMethod(
          title: 'UPI details',
          subtitle: 'UPI ID and QR preferences',
          status: 'Enabled',
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const UpiDetailsPage()),
          ),
        ),
        const SizedBox(height: 20),
        Text('Accepted payments', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 20),
        _paymentToggle(
          title: 'UPI',
          subtitle: 'Accept payments to your UPI ID',
          value: _upi,
          onChanged: (val) {
            setState(() => _upi = val);
            _persistAcceptedPayments();
          },
        ),
        _paymentToggle(
          title: 'Bank transfer',
          subtitle: 'Show bank details on invoices',
          value: _bank,
          onChanged: (val) {
            setState(() => _bank = val);
            _persistAcceptedPayments();
          },
        ),
        _paymentToggle(
          title: 'Cash',
          subtitle: 'Record cash received at the counter',
          value: _cash,
          onChanged: (val) {
            setState(() => _cash = val);
            _persistAcceptedPayments();
          },
        ),
        _paymentToggle(
          title: 'Card',
          subtitle: 'Record card payments',
          value: _card,
          onChanged: (val) {
            setState(() => _card = val);
            _persistAcceptedPayments();
          },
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

  Widget _paymentToggle({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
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
                Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
                const SizedBox(height: 4),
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
  }
}

