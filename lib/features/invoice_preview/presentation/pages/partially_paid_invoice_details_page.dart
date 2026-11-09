import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import 'remaining_payment_page.dart';
import 'send_reminder_page.dart';

class PartiallyPaidInvoiceDetailsPage extends StatelessWidget {
  final String invoiceNumber;
  final String clientName;

  const PartiallyPaidInvoiceDetailsPage({
    super.key,
    required this.invoiceNumber,
    this.clientName = '',
  });

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Invoice Details',
              subtitle: '$invoiceNumber · Updated balance',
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
          Text('₹1,150', style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Remaining balance', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 18),
          _buildStatusChip(),
          if (clientName.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(clientName, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
          ],
          const SizedBox(height: 20),
          Text('Due on 24 Sep 2026', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 14),
          _detailRow('Invoice total', '₹2,150.00'),
          _detailRow('Payment received', '₹1,000.00'),
          const Divider(color: AppColors.cardBorder, height: 18),
          Text('Payment history', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 20),
          _buildPaymentHistory(),
          const Divider(color: AppColors.cardBorder, height: 34),
          Text('Items', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 22),
          _buildItem(),
          const SizedBox(height: 24),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => SendReminderPage(invoiceNumber: invoiceNumber),
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
              ),
              child: Text('Send reminder', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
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
              Text('Invoice Details', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('$invoiceNumber · Updated balance', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: BorderRadius.circular(999)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(width: 7, height: 7, decoration: const BoxDecoration(color: AppColors.primaryBlue, shape: BoxShape.circle)),
          const SizedBox(width: 7),
          Text('Part paid', style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary, fontSize: 13)),
        ],
      ),
    );
  }

  Widget _detailRow(String label, String value) {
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

  Widget _buildPaymentHistory() {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('UPI payment', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
              const SizedBox(height: 5),
              Text('17 Sep 2026 · Receipt RCP-047', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
            ],
          ),
        ),
        Text('₹1,000', style: AppTextStyles.cardTitle.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
        const SizedBox(width: 10),
        const Icon(Icons.chevron_right, size: 22),
      ],
    );
  }

  Widget _buildItem() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Hardbound Notebook', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
              const SizedBox(height: 5),
              Text('25 pieces × ₹86 · Tax included', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
            ],
          ),
        ),
        Text('₹2,150', style: AppTextStyles.cardTitle.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Invoice shared'), behavior: SnackBarBehavior.floating),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Share', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => RemainingPaymentPage(
                      invoiceNumber: invoiceNumber,
                      clientName: clientName,
                    ),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.actionAmber,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Record Payment', style: AppTextStyles.actionButtonText),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
