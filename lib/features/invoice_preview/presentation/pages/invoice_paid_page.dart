import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import 'share_document_page.dart';

class InvoicePaymentHistoryItem {
  final String title;
  final String subtitle;
  final double amount;

  const InvoicePaymentHistoryItem({
    required this.title,
    required this.subtitle,
    required this.amount,
  });
}

/// Screen displaying Invoice Paid settled confirmation (INV-2026-047 · Settled · Rahul Menon · ₹2,150)
/// matching the Figma reference design with full responsive support.
class InvoicePaidPage extends StatelessWidget {
  final String invoiceNumber;
  final String clientName;
  final double totalReceived;
  final double invoiceTotal;
  final double balanceDue;
  final List<InvoicePaymentHistoryItem> paymentHistory;
  final VoidCallback? onDone;
  final VoidCallback? onShareReceipt;
  final VoidCallback? onBack;

  const InvoicePaidPage({
    super.key,
    this.invoiceNumber = 'INV-2026-047',
    this.clientName = 'Rahul Menon',
    this.totalReceived = 2150.0,
    this.invoiceTotal = 2150.0,
    this.balanceDue = 0.0,
    this.paymentHistory = defaultPaymentHistory,
    this.onDone,
    this.onShareReceipt,
    this.onBack,
  });

  static const List<InvoicePaymentHistoryItem> defaultPaymentHistory = [
    InvoicePaymentHistoryItem(
      title: 'UPI payment',
      subtitle: '17 Sep · First instalment',
      amount: 1000.0,
    ),
    InvoicePaymentHistoryItem(
      title: 'Cash payment',
      subtitle: '17 Sep · Final instalment',
      amount: 1150.0,
    ),
  ];

  static String _formatWholeAmount(double value) {
    final intAmount = value.toInt();
    final str = intAmount.toString();
    if (str.length <= 3) return '₹$str';

    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '₹$formattedRest,$lastThree';
  }

  static String _formatDecimalsAmount(double value) {
    final intPart = value.floor();
    final decimalPart = (value - intPart).toStringAsFixed(2).substring(1);
    final str = intPart.toString();
    if (str.length <= 3) return '₹$str$decimalPart';

    final lastThree = str.substring(str.length - 3);
    final rest = str.substring(0, str.length - 3);
    final formattedRest = rest.replaceAllMapped(
      RegExp(r'(\d+?)(?=(\d\d)+$)'),
      (Match m) => '${m[1]},',
    );
    return '₹$formattedRest,$lastThree$decimalPart';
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
        const SizedBox(height: 28),
        _buildHeroSection(),
        const SizedBox(height: 12),
        _buildStatusBadge(),
        const SizedBox(height: 28),
        _buildClientSection(),
        const SizedBox(height: 18),
        _buildSummaryDetails(),
        const SizedBox(height: 28),
        _buildPaymentHistorySection(),
        const SizedBox(height: 24),
        _buildSettlementNotice(),
        const SizedBox(height: 16),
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
          onPressed: () {
            if (onBack != null) {
              onBack!();
            } else {
              Navigator.of(context).maybePop();
            }
          },
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Invoice Paid',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$invoiceNumber · Settled',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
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
          _formatWholeAmount(totalReceived),
          style: AppTextStyles.salesHeroAmount.copyWith(
            color: AppColors.textPrimary,
            fontSize: 38,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Total received',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF9C3),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Color(0xFFD97706),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            'Paid',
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

  Widget _buildClientSection() {
    return Text(
      clientName,
      style: AppTextStyles.storeTitle.copyWith(
        fontSize: 20,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildSummaryDetails() {
    return Column(
      children: [
        _detailRow('Invoice total', _formatDecimalsAmount(invoiceTotal)),
        const SizedBox(height: 16),
        _detailRow('Balance due', _formatDecimalsAmount(balanceDue)),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 15,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        Text(
          value,
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 15,
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentHistorySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment history',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 8),
        ...paymentHistory.map((item) {
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.title,
                            style: AppTextStyles.cardTitle.copyWith(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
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
                      _formatWholeAmount(item.amount),
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              const Divider(
                color: Color(0xFFF1F5F9),
                height: 16,
                thickness: 1,
              ),
            ],
          );
        }),
      ],
    );
  }

  Widget _buildSettlementNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFEFCE8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        'This invoice is fully paid.',
        style: AppTextStyles.cardSubtitle.copyWith(
          fontSize: 13.5,
          color: const Color(0xFF713F12),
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
                  onPressed: () {
                    if (onDone != null) {
                      onDone!();
                    } else {
                      Navigator.of(context).maybePop();
                    }
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F3E99),
                    side: const BorderSide(color: Color(0xFF0F3E99), width: 1.5),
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
            const SizedBox(width: 14),
            Expanded(
              child: SizedBox(
                height: 50,
                child: ElevatedButton(
                  onPressed: () {
                    if (onShareReceipt != null) {
                      onShareReceipt!();
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => ShareDocumentPage(
                            invoiceNumber: invoiceNumber,
                          ),
                        ),
                      );
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('Opening share options...'),
                            backgroundColor: AppColors.primaryBlue,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.actionAmber,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                  child: Text(
                    'Share Receipt',
                    style: AppTextStyles.actionButtonText.copyWith(
                      color: AppColors.textPrimary,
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
