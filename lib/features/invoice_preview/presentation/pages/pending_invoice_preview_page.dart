import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';

/// Screen displaying the pending Invoice Preview for Rahul Menon (INV-2026-047)
/// matching the Figma reference design with full responsive support.
class PendingInvoicePreviewPage extends StatelessWidget {
  final String invoiceNumber;
  final String storeName;
  final String gstin;
  final String clientName;
  final String clientAddress;
  final String itemName;
  final String itemDetails;
  final double amount;
  final String dueDate;

  const PendingInvoicePreviewPage({
    super.key,
    this.invoiceNumber = 'INV-2026-047',
    this.storeName = 'Ananya Stores',
    this.gstin = '32ABCDE1234F1Z5',
    this.clientName = 'Rahul Menon',
    this.clientAddress = 'Irinjalakuda, Kerala · +91 98470 12345',
    this.itemName = 'Hardbound Notebook',
    this.itemDetails = '25 pieces × ₹86 · Tax included',
    this.amount = 2150.0,
    this.dueDate = '24 Sep 2026',
  });

  static String _formatAmount(double value) {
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
        const SizedBox(height: 20),
        _buildClientSection(),
        const SizedBox(height: 24),
        _buildItemRow(),
        const SizedBox(height: 24),
        _buildTotalSection(),
        const SizedBox(height: 24),
        _buildMetadataSection(),
        const SizedBox(height: 24),
        _buildPaymentInfoCard(),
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
                'Invoice Preview',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                invoiceNumber,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Bill to · $clientName',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          clientAddress,
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }

  Widget _buildItemRow() {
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
                      itemName,
                      style: AppTextStyles.cardTitle.copyWith(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      itemDetails,
                      style: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 13,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              Text(
                _formatAmount(amount),
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        const Divider(
          height: 1,
          thickness: 1,
          color: Color(0xFFF1F5F9),
        ),
      ],
    );
  }

  Widget _buildTotalSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          _formatAmount(amount),
          style: AppTextStyles.salesHeroAmount.copyWith(
            color: AppColors.textPrimary,
            fontSize: 38,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.0,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          'Invoice total',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 12),
        Container(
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

  Widget _buildMetadataSection() {
    return Column(
      children: [
        _metaRow('Received', '₹0.00'),
        const SizedBox(height: 14),
        _metaRow('Due date', dueDate),
      ],
    );
  }

  Widget _metaRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 15,
            color: AppColors.textPrimary,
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

  Widget _buildPaymentInfoCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.searchBarBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Payment to $storeName',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'UPI: ananyastores@upi',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Please mention $invoiceNumber.',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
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
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Downloading PDF...'),
                          backgroundColor: AppColors.primaryBlue,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  },
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFF0F3E99),
                    side: const BorderSide(color: Color(0xFF0F3E99), width: 1.5),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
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
                    ScaffoldMessenger.of(context)
                      ..hideCurrentSnackBar()
                      ..showSnackBar(
                        const SnackBar(
                          content: Text('Sharing invoice...'),
                          backgroundColor: AppColors.actionAmberDark,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.actionAmber,
                    foregroundColor: AppColors.textPrimary,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(25),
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
