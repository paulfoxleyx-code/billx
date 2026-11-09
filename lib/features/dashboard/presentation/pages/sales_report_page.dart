import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../domain/entities/sales_metrics.dart';
import 'received_payments_page.dart';
import 'pending_dues_page.dart';

class TopProductReportItem {
  final String name;
  final String subtitle;
  final String amount;

  const TopProductReportItem({
    required this.name,
    required this.subtitle,
    required this.amount,
  });
}

class SalesReportPage extends StatelessWidget {
  final SalesMetrics metrics;
  final int invoicesCreated;
  final double? averageInvoice;
  final int receivedCount;
  final double receivedAmount;
  final int pendingDueCount;
  final double pendingDueAmount;
  final List<TopProductReportItem>? topProducts;

  const SalesReportPage({
    super.key,
    required this.metrics,
    this.invoicesCreated = 0,
    this.averageInvoice,
    this.receivedCount = 0,
    this.receivedAmount = 0.0,
    this.pendingDueCount = 0,
    this.pendingDueAmount = 0.0,
    this.topProducts,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Sales Report',
              subtitle: '${metrics.fullMonthName} 2026',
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
      bottomNavigationBar: _buildBottomBar(context),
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
          Text(_formatCurrency(metrics.currentMonthTotal), style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Total sales this month', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 18),
          _buildGrowthChip(),
          const SizedBox(height: 14),
          _summaryRow('Previous month', _formatCurrency(metrics.previousMonthTotal)),
          _summaryRow('Invoices created', invoicesCreated > 0 ? '$invoicesCreated' : '0'),
          _summaryRow('Average invoice', averageInvoice != null ? _formatCurrency(averageInvoice!) : '₹0'),
          const SizedBox(height: 8),
          Text('Payment split', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 16),
          _reportRow(
            context,
            'Received',
            receivedCount > 0 ? '$receivedCount invoices' : '0 invoices',
            _formatCurrency(receivedAmount),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const ReceivedPaymentsPage()),
            ),
          ),
          _reportRow(
            context,
            'Pending due',
            pendingDueCount > 0 ? '$pendingDueCount invoices' : '0 invoices',
            _formatCurrency(pendingDueAmount),
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute(builder: (_) => const PendingDuesPage()),
            ),
          ),
          const SizedBox(height: 8),
          Text('Top products', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 16),
          if ((topProducts ?? []).isNotEmpty)
            ...topProducts!.map((p) => _reportRow(context, p.name, p.subtitle, p.amount))
          else
            Text('No product sales recorded yet', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 14)),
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
              Text('Sales Report', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('${metrics.fullMonthName} 2026', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildGrowthChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle)),
          const SizedBox(width: 7),
          Text(
            '${metrics.growthPercentage >= 0 ? '↑' : '↓'} ${metrics.growthPercentage.abs()}% vs ${metrics.previousMonthFullName}',
            style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary, fontSize: 13),
          ),
        ],
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400))),
          Text(value, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _reportRow(BuildContext context, String title, String subtitle, String amount, {VoidCallback? onTap}) {
    return InkWell(
      onTap: onTap,
      child: Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.cardBorder))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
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
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Sales report exported'), behavior: SnackBarBehavior.floating),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlueLight,
              foregroundColor: AppColors.primaryBlueDark,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Export Report', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlueDark)),
          ),
        ),
      ),
    );
  }

  String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(0);
    return '₹${formatted.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}';
  }
}
