import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import 'download_document_page.dart';
import 'share_document_page.dart';

class DiscountedInvoiceLineItem {
  final String title;
  final String subtitle;
  final double amount;

  const DiscountedInvoiceLineItem({
    required this.title,
    required this.subtitle,
    required this.amount,
  });
}

/// Screen displaying the Discounted Invoice Preview (INV-2026-049 · Kavya Traders)
/// with multi-item list, discount and GST tax breakdown, hero total payable,
/// pending status badge, payment callout card, and dual action bottom bar.
class DiscountedInvoicePreviewPage extends StatelessWidget {
  final String invoiceNumber;
  final String customerName;
  final String storeName;
  final String gstin;
  final List<DiscountedInvoiceLineItem> items;
  final double subtotal;
  final double discountPercentage;
  final double gstPercentage;
  final String dueDate;
  final String upiId;
  final VoidCallback? onDownloadPdf;
  final VoidCallback? onShare;

  const DiscountedInvoicePreviewPage({
    super.key,
    this.invoiceNumber = 'INV-2026-049',
    this.customerName = 'Kavya Traders',
    this.storeName = 'Ananya Stores',
    this.gstin = '32ABCDE1234F1Z5',
    this.items = defaultItems,
    this.subtotal = 3000.0,
    this.discountPercentage = 10.0,
    this.gstPercentage = 18.0,
    this.dueDate = '24 Sep 2026',
    this.upiId = 'ananyastores@upi',
    this.onDownloadPdf,
    this.onShare,
  });

  static const List<DiscountedInvoiceLineItem> defaultItems = [
    DiscountedInvoiceLineItem(
      title: 'A4 Copier Paper',
      subtitle: '5 packs × ₹400',
      amount: 2000.0,
    ),
    DiscountedInvoiceLineItem(
      title: 'Ballpoint Pens',
      subtitle: '10 boxes × ₹100',
      amount: 1000.0,
    ),
  ];

  double get discountAmount => subtotal * (discountPercentage / 100);
  double get taxableSubtotal => subtotal - discountAmount;
  double get gstAmount => taxableSubtotal * (gstPercentage / 100);
  double get totalPayable => taxableSubtotal + gstAmount;

  static String _formatIndianCurrency(double value) {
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
        _buildStoreSection(),
        const SizedBox(height: 24),
        _buildClientSection(),
        const SizedBox(height: 16),
        _buildItemsList(),
        const SizedBox(height: 8),
        _buildFinancialBreakdown(),
        const SizedBox(height: 28),
        _buildHeroTotal(),
        const SizedBox(height: 24),
        _buildPaymentInfoCard(),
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
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Invoice Preview',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$invoiceNumber · $customerName',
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

  Widget _buildStoreSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          storeName,
          style: AppTextStyles.storeTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'GSTIN: $gstin',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildClientSection() {
    return Text(
      'Bill to · $customerName',
      style: AppTextStyles.sectionHeaderTitle.copyWith(
        fontSize: 18,
        fontWeight: FontWeight.w800,
      ),
    );
  }

  Widget _buildItemsList() {
    return Column(
      children: items.map((item) {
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
              height: 16,
              thickness: 1,
              color: Color(0xFFF1F5F9),
            ),
          ],
        );
      }).toList(),
    );
  }

  Widget _buildFinancialBreakdown() {
    final discountStr = discountPercentage % 1 == 0
        ? '${discountPercentage.toInt()}%'
        : '$discountPercentage%';
    final gstStr = gstPercentage % 1 == 0
        ? '${gstPercentage.toInt()}%'
        : '$gstPercentage%';

    return Column(
      children: [
        _breakdownRow(
          label: 'Subtotal',
          value: _formatIndianCurrency(subtotal),
        ),
        const SizedBox(height: 14),
        _breakdownRow(
          label: 'Discount · $discountStr',
          value: '– ${_formatIndianCurrency(discountAmount)}',
        ),
        const SizedBox(height: 14),
        _breakdownRow(
          label: 'GST · $gstStr',
          value: _formatIndianCurrency(gstAmount),
        ),
        const SizedBox(height: 14),
        const Divider(
          height: 1,
          thickness: 1,
          color: Color(0xFFF1F5F9),
        ),
      ],
    );
  }

  Widget _breakdownRow({required String label, required String value}) {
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

  Widget _buildHeroTotal() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _formatWholeAmount(totalPayable),
          style: AppTextStyles.salesHeroAmount.copyWith(
            color: AppColors.textPrimary,
            fontSize: 38,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Total payable',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFEFF6FF),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: const BoxDecoration(
                  color: Color(0xFF0F3E99),
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(width: 7),
              Text(
                'Pending',
                style: AppTextStyles.cardSubtitle.copyWith(
                  color: AppColors.textPrimary,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPaymentInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F4FA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Due on $dueDate',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13.5,
              color: const Color(0xFF334155),
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'UPI: $upiId',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Please mention $invoiceNumber.',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13.5,
              color: AppColors.textSecondary,
            ),
          ),
        ],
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
                    if (onDownloadPdf != null) {
                      onDownloadPdf!();
                    } else {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => DownloadDocumentPage(
                            invoiceNumber: invoiceNumber,
                          ),
                        ),
                      );
                      ScaffoldMessenger.of(context)
                        ..hideCurrentSnackBar()
                        ..showSnackBar(
                          const SnackBar(
                            content: Text('Downloading PDF...'),
                            backgroundColor: AppColors.primaryBlue,
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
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
                    'Download PDF',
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
                    if (onShare != null) {
                      onShare!();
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
                            content: Text('Sharing invoice...'),
                            backgroundColor: AppColors.actionAmberDark,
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
                    'Share',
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
