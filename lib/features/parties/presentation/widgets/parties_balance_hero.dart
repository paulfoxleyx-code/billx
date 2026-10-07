import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/parties_summary.dart';

/// Hero card displaying total outstanding balance and unpaid invoices count.
class PartiesBalanceHero extends StatelessWidget {
  final PartiesSummary summary;

  const PartiesBalanceHero({super.key, required this.summary});

  String _formatAmount(double amount) {
    final intAmount = amount.toInt();
    final str = intAmount.toString();
    if (str.length <= 3) return str;

    // Indian numbering format (e.g. 41,450)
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            '₹${_formatAmount(summary.totalOutstanding)}',
            style: AppTextStyles.salesHeroAmount.copyWith(
              fontSize: 36,
              fontWeight: FontWeight.w900,
              color: AppColors.textPrimary,
              letterSpacing: -1.0,
            ),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Total outstanding · ${summary.unpaidInvoicesCount} unpaid invoices',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
