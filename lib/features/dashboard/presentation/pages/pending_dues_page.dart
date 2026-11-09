import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../billing/presentation/pages/filtered_billing_page.dart';

class PendingDueInvoiceItem {
  final String clientName;
  final String subtitle;
  final String amount;

  const PendingDueInvoiceItem({
    required this.clientName,
    required this.subtitle,
    required this.amount,
  });
}

class PendingDuesPage extends StatelessWidget {
  final double totalPendingAmount;
  final int totalCount;
  final int pendingCount;
  final int overdueCount;
  final List<PendingDueInvoiceItem>? overdueInvoices;
  final List<PendingDueInvoiceItem>? dueSoonInvoices;

  const PendingDuesPage({
    super.key,
    this.totalPendingAmount = 0.0,
    this.totalCount = 0,
    this.pendingCount = 0,
    this.overdueCount = 0,
    this.overdueInvoices,
    this.dueSoonInvoices,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Pending Dues',
              subtitle: 'Unpaid & overdue balances',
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
            totalPendingAmount > 0 ? '₹${_formatAmount(totalPendingAmount)}' : '₹0',
            style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0),
          ),
          const SizedBox(height: 2),
          Text(
            totalCount > 0 ? '$totalCount invoices awaiting payment' : 'No invoices awaiting payment',
            style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 16),
          _summaryRow('Pending', '$pendingCount invoices'),
          _summaryRow('Overdue', '$overdueCount invoices'),
          const SizedBox(height: 8),
          if ((overdueInvoices ?? []).isNotEmpty) ...[
            Text('Overdue', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
            const SizedBox(height: 16),
            ...overdueInvoices!.map((i) => _invoiceRow(i.clientName, i.subtitle, i.amount)),
            const SizedBox(height: 18),
            _statusChip('Overdue'),
            const SizedBox(height: 20),
          ],
          if ((dueSoonInvoices ?? []).isNotEmpty) ...[
            Text('Due soon', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
            const SizedBox(height: 16),
            ...dueSoonInvoices!.map((i) => _invoiceRow(i.clientName, i.subtitle, i.amount)),
            const SizedBox(height: 18),
          ],
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => const FilteredBillingPage(),
                  ),
                );
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 15),
                shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
              ),
              child: Text(
                'View all unpaid bills',
                style: AppTextStyles.actionButtonText.copyWith(color: Colors.white),
              ),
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
              Text('Pending Dues', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Unpaid & overdue balances', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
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

  Widget _invoiceRow(String name, String subtitle, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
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

  Widget _statusChip(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.searchBarBg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: const BoxDecoration(color: Colors.black, shape: BoxShape.circle)),
          const SizedBox(width: 7),
          Text(text, style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary, fontSize: 13)),
        ],
      ),
    );
  }

  String _formatAmount(double amount) {
    if (amount == 0) return '0';
    return NumberFormat.currency(locale: 'en_IN', symbol: '', decimalDigits: 0).format(amount).trim();
  }
}
