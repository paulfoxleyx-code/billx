import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../invoice_preview/presentation/pages/invoice_details_page.dart';
import '../../../invoice_preview/presentation/pages/overdue_invoice_details_page.dart';

/// Data model representing a filtered invoice row.
class FilteredInvoiceModel {
  final String id;
  final String clientName;
  final String invoiceNumber;
  final String subtitle;
  final double amount;
  final bool isOverdue;

  const FilteredInvoiceModel({
    required this.id,
    required this.clientName,
    required this.invoiceNumber,
    required this.subtitle,
    required this.amount,
    this.isOverdue = false,
  });
}

/// Screen displaying the filtered results of unpaid and overdue invoices for September.
class FilteredBillingPage extends StatelessWidget {
  const FilteredBillingPage({super.key});

  static const List<FilteredInvoiceModel> defaultInvoices = [
    FilteredInvoiceModel(
      id: 'inv_047',
      clientName: 'Rahul Menon',
      invoiceNumber: 'INV-047',
      subtitle: 'INV-047 · Due 24 Sep',
      amount: 2150.0,
    ),
    FilteredInvoiceModel(
      id: 'inv_043',
      clientName: 'City Mart',
      invoiceNumber: 'INV-043',
      subtitle: 'INV-043 · Overdue',
      amount: 8400.0,
      isOverdue: true,
    ),
    FilteredInvoiceModel(
      id: 'inv_044',
      clientName: 'Arun Kumar',
      invoiceNumber: 'INV-044',
      subtitle: 'INV-044 · Due 22 Sep',
      amount: 6900.0,
    ),
    FilteredInvoiceModel(
      id: 'inv_042',
      clientName: 'Apex Logistics',
      invoiceNumber: 'INV-042',
      subtitle: 'INV-042 · Overdue',
      amount: 12500.0,
      isOverdue: true,
    ),
    FilteredInvoiceModel(
      id: 'inv_041',
      clientName: 'Greenline Traders',
      invoiceNumber: 'INV-041',
      subtitle: 'INV-041 · Due 28 Sep',
      amount: 5500.0,
    ),
    FilteredInvoiceModel(
      id: 'inv_039',
      clientName: 'Sunrise Bakers',
      invoiceNumber: 'INV-039',
      subtitle: 'INV-039 · Due 29 Sep',
      amount: 2800.0,
    ),
    FilteredInvoiceModel(
      id: 'inv_038',
      clientName: 'National Stationery',
      invoiceNumber: 'INV-038',
      subtitle: 'INV-038 · Overdue',
      amount: 1800.0,
      isOverdue: true,
    ),
    FilteredInvoiceModel(
      id: 'inv_037',
      clientName: 'Metro General Store',
      invoiceNumber: 'INV-037',
      subtitle: 'INV-037 · Due 30 Sep',
      amount: 1400.0,
    ),
  ];

  static String _formatAmount(double amount) {
    final intAmount = amount.toInt();
    final str = intAmount.toString();
    if (str.length <= 3) return str;

    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '$formattedRest,$lastThree';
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
        maxWidth: 640,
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
        maxWidth: 780,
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
        _buildHeroSection(),
        const SizedBox(height: 16),
        _buildStatusChip(),
        const SizedBox(height: 24),
        _buildInvoiceList(context),
        const SizedBox(height: 24),
        _buildNoticeBanner(),
        const SizedBox(height: 20),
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
              Text(
                'Filtered Billing',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Pending & overdue · September',
                style: AppTextStyles.greetingSubtitle.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: AppColors.avatarBg,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text('AV', style: AppTextStyles.avatarText),
        ),
      ],
    );
  }

  Widget _buildHeroSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '₹41,450',
          style: AppTextStyles.salesHeroAmount.copyWith(
            color: AppColors.textPrimary,
            fontSize: 38,
            fontWeight: FontWeight.w800,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          '8 matching unpaid invoices',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.filterChipActiveBg,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: AppColors.primaryBlueDark,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 7),
          Text(
            'Pending + Overdue',
            style: AppTextStyles.cardSubtitle.copyWith(
              color: AppColors.textPrimary,
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInvoiceList(BuildContext context) {
    return Column(
      children: defaultInvoices.map((item) {
        return Column(
          children: [
            _buildInvoiceRow(context, item),
            const Divider(
              height: 1,
              thickness: 1,
              color: Color(0xFFF1F5F9),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildInvoiceRow(BuildContext context, FilteredInvoiceModel item) {
    return InkWell(
      onTap: () {
        if (item.clientName == 'City Mart') {
          Navigator.of(context).push(
            MaterialPageRoute(
              builder: (_) => OverdueInvoiceDetailsPage(
                invoiceNumber: item.invoiceNumber.startsWith('INV-')
                    ? item.invoiceNumber
                    : 'INV-2026-043',
                clientName: item.clientName,
                amount: item.amount,
              ),
            ),
          );
          return;
        }
        final formatted = item.invoiceNumber.startsWith('INV-')
            ? item.invoiceNumber
            : 'INV-2026-${item.invoiceNumber.replaceAll('#', '')}';
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => InvoiceDetailsPage(invoiceNumber: formatted),
          ),
        );
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 18),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    item.clientName,
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    item.subtitle,
                    style: AppTextStyles.cardSubtitle.copyWith(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            Text(
              '₹${_formatAmount(item.amount)}',
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 17,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(width: 8),
            const Icon(
              Icons.chevron_right,
              size: 20,
              color: AppColors.textSecondary,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNoticeBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.searchBarBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'Showing unpaid invoices dated 01–30 Sep 2026, sorted newest first.',
        style: AppTextStyles.cardSubtitle.copyWith(
          fontSize: 13,
          color: AppColors.textSecondary,
          height: 1.4,
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder, width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 50,
                child: OutlinedButton(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F3E99),
                    side: const BorderSide(color: Color(0xFF0F3E99), width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Text(
                    'Edit Filters',
                    style: AppTextStyles.actionButtonText.copyWith(
                      color: const Color(0xFF0F3E99),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    Navigator.of(context).popUntil((route) => route.isFirst);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFEFF6FF),
                    foregroundColor: const Color(0xFF0F3E99),
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
                    ),
                  ),
                  child: Text(
                    'Clear Filters',
                    style: AppTextStyles.actionButtonText.copyWith(
                      color: const Color(0xFF0F3E99),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
