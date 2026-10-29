import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../domain/entities/quote_data.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_state.dart';

class QuotePreviewPage extends StatelessWidget {
  final QuoteData? quote;
  final DateTime? validUntil;

  const QuotePreviewPage({
    super.key,
    this.quote,
    this.validUntil,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(context),
          tablet: (context) => _buildConstrained(context, isDesktop: false),
          desktop: (context) => _buildConstrained(context, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildMobile(BuildContext context) {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildHeader(context), const SizedBox(height: 24), _buildContent()],
      ),
    );
  }

  Widget _buildConstrained(BuildContext context, {required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 680 : 560),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [_buildHeader(context), const SizedBox(height: 24), _buildContent()],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final quoteNumber = quote?.number ?? 'QT-2026-014';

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
              Text('Quote Preview', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text(quoteNumber, style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
        BlocBuilder<AccountBloc, AccountState>(
          builder: (context, state) {
            String initials = 'AV';
            if (state is AccountLoadedState && state.profile.initials.isNotEmpty) {
              initials = state.profile.initials;
            }
            return Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(color: AppColors.avatarBg, shape: BoxShape.circle),
              alignment: Alignment.center,
              child: Text(initials, style: AppTextStyles.avatarText),
            );
          },
        ),
      ],
    );
  }

  Widget _buildContent() {
    final clientName = quote?.client ?? 'Kavya Traders';
    final amountText = quote?.amount ?? '₹3,540';
    final statusText = quote?.status ?? 'Sent';

    final validityText = quote != null && quote!.validity.isNotEmpty
        ? quote!.validity
        : (validUntil != null ? DateFormat('d MMM yyyy').format(validUntil!) : '24 Sep 2026');

    final items = (quote != null && quote!.items.isNotEmpty)
        ? quote!.items
        : const [
            QuotedItem(name: 'A4 Copier Paper', quantity: 5, unit: 'packs', unitPrice: 400),
            QuotedItem(name: 'Ballpoint Pens', quantity: 10, unit: 'boxes', unitPrice: 100),
          ];

    final subtotal = items.fold<double>(0.0, (sum, i) => sum + i.total);
    final gst = subtotal * 0.18;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Ananya Stores', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        Text('GSTIN: 32ABCDE1234F1Z5', style: AppTextStyles.cardSubtitle),
        const SizedBox(height: 18),
        _statusChip(statusText),
        const SizedBox(height: 20),
        Text('QUOTATION', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        Text('Prepared for $clientName', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 4),
        Text('17 Sep 2026 · Valid until $validityText', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        const SizedBox(height: 20),
        ...items.map((item) => _item(item.name, item.detail, item.formattedTotal)),
        const SizedBox(height: 14),
        _totalRow('Subtotal', '₹${NumberFormat('#,##,###.00').format(subtotal)}'),
        _totalRow('GST (18%)', '₹${NumberFormat('#,##,###.00').format(gst)}', bottomBorder: true),
        const SizedBox(height: 18),
        Text(amountText, style: AppTextStyles.storeTitle.copyWith(fontSize: 32, letterSpacing: -0.8)),
        const SizedBox(height: 2),
        Text('Quoted total', style: AppTextStyles.cardSubtitle),
        const SizedBox(height: 18),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primaryBlueLight,
            borderRadius: AppDimensions.borderRadiusLarge,
          ),
          child: Text('Quote valid until $validityText', style: AppTextStyles.cardSubtitle),
        ),
        const SizedBox(height: 28),
      ],
    );
  }

  Widget _statusChip(String status) {
    final isAccepted = status == 'Accepted';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: isAccepted ? AppColors.searchBarBg : AppColors.primaryBlueLight,
        borderRadius: AppDimensions.borderRadiusPill,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: isAccepted ? AppColors.textPrimary : AppColors.primaryBlue,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(status, style: AppTextStyles.pillBadgeText.copyWith(color: AppColors.textPrimary)),
        ],
      ),
    );
  }

  Widget _item(String name, String detail, String amount) {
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
                Text(name, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w600)),
                const SizedBox(height: 5),
                Text(detail, style: AppTextStyles.cardSubtitle),
              ],
            ),
          ),
          Text(amount, style: AppTextStyles.billAmount.copyWith(fontSize: 19)),
          const SizedBox(width: 8),
          const Icon(Icons.chevron_right, color: AppColors.textSecondary),
        ],
      ),
    );
  }

  Widget _totalRow(String label, String value, {bool bottomBorder = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 9),
      decoration: bottomBorder
          ? const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.cardBorder)))
          : null,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
          Text(value, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: SizedBox(
                height: 52,
                child: OutlinedButton.icon(
                  onPressed: () => _showShareSuccess(context),
                  icon: const Icon(Icons.share_outlined, size: 20),
                  label: Text('Share Quote', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                    shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: SizedBox(
                height: 52,
                child: ElevatedButton.icon(
                  onPressed: () => _showConvertSuccess(context),
                  icon: const Icon(Icons.receipt_long_outlined, size: 20),
                  label: Text('Create Bill', style: AppTextStyles.actionButtonText),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.actionAmber,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showShareSuccess(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Quote link copied to clipboard'), behavior: SnackBarBehavior.floating),
    );
  }

  void _showConvertSuccess(BuildContext context) {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Quote converted to active draft bill'), behavior: SnackBarBehavior.floating),
    );
  }
}
