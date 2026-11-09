import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../domain/entities/party_item.dart';
import 'edit_party_page.dart';

class PartyTransactionItem {
  final String invoiceNumber;
  final String dateAndStatus;
  final String amount;

  const PartyTransactionItem({
    required this.invoiceNumber,
    required this.dateAndStatus,
    required this.amount,
  });
}

class PartyDetailsPage extends StatelessWidget {
  final PartyItem party;
  final double? totalBilled;
  final double? totalReceived;
  final List<PartyTransactionItem>? transactions;

  const PartyDetailsPage({
    super.key,
    required this.party,
    this.totalBilled,
    this.totalReceived,
    this.transactions,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Party Details',
              subtitle: party.name,
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false),
          tablet: (context) => _buildConstrained(context, isDesktop: false),
          desktop: (context) => _buildConstrained(context, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildConstrained(BuildContext context, {required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: _buildContent(context, isDesktop: isDesktop, showHeader: false),
      ),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop, bool showHeader = true}) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeader) ...[
            _buildHeader(context),
            const SizedBox(height: 28),
          ],
          Text(_formatCurrency(party.balance), style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Outstanding balance', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 18),
          _buildStatusChip(),
          const SizedBox(height: 20),
          Text(party.name, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          if (party.phoneNumber.isNotEmpty)
            Text(party.phoneNumber, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 14)),
          if ((party.businessAddress ?? '').isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(party.businessAddress!, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 14)),
          ],
          const SizedBox(height: 20),
          Text('Client summary', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 12),
          _detailRow('Total billed', totalBilled != null ? _formatCurrency(totalBilled!) : '₹0'),
          _detailRow('Total received', totalReceived != null ? _formatCurrency(totalReceived!) : '₹0'),
          const SizedBox(height: 8),
          Text('Transactions', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
          const SizedBox(height: 16),
          if ((transactions ?? []).isNotEmpty)
            ...transactions!.map((t) => _transactionRow(t.invoiceNumber, t.dateAndStatus, t.amount))
          else
            Text('No transactions yet', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 14)),
        ],
      ),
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
              Text('Party Details', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text(party.name, style: AppTextStyles.greetingSubtitle),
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
          Text(party.status.displayName, style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary, fontSize: 13)),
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

  Widget _transactionRow(String invoice, String subtitle, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.cardBorder))),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(invoice, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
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
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => EditPartyPage(party: party)),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Edit Party', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Payment recording opened'), behavior: SnackBarBehavior.floating),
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

  String _formatCurrency(double value) {
    final formatted = value.toStringAsFixed(0);
    return '₹${formatted.replaceAllMapped(RegExp(r'\B(?=(\d{3})+(?!\d))'), (match) => ',')}';
  }
}
