import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../billing/presentation/pages/payment_history_page.dart';

class ReceivedPaymentItem {
  final String clientName;
  final String subtitle;
  final String amount;

  const ReceivedPaymentItem({
    required this.clientName,
    required this.subtitle,
    required this.amount,
  });
}

class ReceivedPaymentsPage extends StatelessWidget {
  final double totalAmount;
  final int totalInvoices;
  final String? periodLabel;
  final List<ReceivedPaymentItem>? payments;
  final Map<String, String>? byMethod;

  const ReceivedPaymentsPage({
    super.key,
    this.totalAmount = 0.0,
    this.totalInvoices = 0,
    this.periodLabel,
    this.payments,
    this.byMethod,
  });

  String get _resolvedPeriodLabel =>
      (periodLabel != null && periodLabel!.trim().isNotEmpty)
          ? periodLabel!
          : DateFormat('MMMM yyyy').format(DateTime.now());

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Received Payments',
              subtitle: _resolvedPeriodLabel,
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false, isMobile: true),
          tablet: (context) => _buildContent(context, isDesktop: false, isMobile: false),
          desktop: (context) => _buildContent(context, isDesktop: true, isMobile: false),
        ),
      ),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop, required bool isMobile}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 32 : 20,
        isMobile ? 18 : 24,
        isDesktop ? 32 : 20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            _buildHeader(context),
            const SizedBox(height: 28),
          ],
          Text(
            totalAmount > 0 ? '₹${_formatAmount(totalAmount)}' : '₹0',
            style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0),
          ),
          const SizedBox(height: 2),
          Text(
            totalInvoices > 0 ? 'Received across $totalInvoices invoices' : 'No payments received',
            style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 22),
          Text('Payment method', style: AppTextStyles.cardTitle.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
          const SizedBox(height: 8),
          _field(),
          const SizedBox(height: 18),
          if ((payments ?? []).isNotEmpty) ...[
            ...payments!.map((p) => _paymentRow(p.clientName, p.subtitle, p.amount)),
            const SizedBox(height: 8),
          ],
          if ((byMethod ?? {}).isNotEmpty) ...[
            Text('By payment method', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
            const SizedBox(height: 14),
            ...byMethod!.entries.map((e) => _summaryRow(e.key, e.value)),
          ],
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const ValueKey('received_payments_tracker_btn'),
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const PaymentHistoryPage()),
                );
              },
              icon: const Icon(Icons.track_changes_rounded, size: 18),
              label: const Text('Track Payments by Reference ID'),
            ),
          ),
        ],
      ),
    );

    if (!isMobile) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
          child: content,
        ),
      );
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
              Text(_resolvedPeriodLabel, style: AppTextStyles.greetingSubtitle),
            ],
          ),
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

  String _formatAmount(double amount) {
    if (amount == 0) return '0';
    return NumberFormat.currency(locale: 'en_IN', symbol: '', decimalDigits: 0).format(amount).trim();
  }
}
