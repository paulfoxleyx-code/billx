import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/billing_summary.dart';

/// Hero amount display showing total billed amount and invoice count for the period.
class BillingHeroAmount extends StatelessWidget {
  final BillingSummary summary;

  const BillingHeroAmount({
    super.key,
    required this.summary,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          CurrencyFormatter.format(summary.totalAmount),
          style: AppTextStyles.salesHeroAmount.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          '${summary.totalInvoices} invoices · ${summary.periodLabel}',
          style: AppTextStyles.cardSubtitle,
        ),
      ],
    );
  }
}
