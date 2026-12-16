import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/products_summary.dart';

/// Hero metric banner showing total stock valuation and count.
class ProductsValuationHero extends StatelessWidget {
  final ProductsSummary summary;
  final bool isServices;
  final bool showCostAndMargin;
  final bool showExpirySummary;

  const ProductsValuationHero({
    super.key,
    required this.summary,
    this.isServices = false,
    this.showCostAndMargin = false,
    this.showExpirySummary = false,
  });

  @override
  Widget build(BuildContext context) {
    final count = summary.totalProductsCount;
    final hasCostSummary =
        !isServices && showCostAndMargin && summary.costedProductsCount > 0;
    final hasExpiryAlert = !isServices &&
        showExpirySummary &&
        (summary.expiredCount > 0 || summary.expiringSoonCount > 0);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isServices
              ? '$count'
              : '₹${_formatCurrency(summary.totalStockValue)}',
          style: AppTextStyles.salesHeroAmount.copyWith(
            fontSize: 38,
            fontWeight: FontWeight.w900,
            color: AppColors.textPrimary,
            letterSpacing: -0.8,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          isServices
              ? '${count == 1 ? "Service" : "Services"} in catalogue · Ready for billing'
              : 'Stock value · $count products',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w500,
            color: AppColors.textSecondary,
          ),
        ),
        if (hasCostSummary) ...[
          const SizedBox(height: 6),
          Text(
            key: const ValueKey('hero_cost_margin_summary'),
            'Cost ₹${_formatCurrency(summary.totalCostValue)} · Est. profit ₹${_formatCurrency(summary.estimatedGrossProfit)}'
            '${summary.estimatedMarginPercent != null ? ' (${summary.estimatedMarginPercent!.toStringAsFixed(1)}%)' : ''}',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF047857),
            ),
          ),
        ],
        if (hasExpiryAlert) ...[
          const SizedBox(height: 6),
          Text(
            key: const ValueKey('hero_expiry_summary'),
            [
              if (summary.expiredCount > 0) '${summary.expiredCount} expired',
              if (summary.expiringSoonCount > 0)
                '${summary.expiringSoonCount} expiring soon',
            ].join(' · '),
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: summary.expiredCount > 0
                  ? AppColors.statusOverdueText
                  : AppColors.statusPendingText,
            ),
          ),
        ],
      ],
    );
  }

  String _formatCurrency(double amount) {
    final rounded = amount.toInt().toString();
    if (rounded.length > 3) {
      final lastThree = rounded.substring(rounded.length - 3);
      final remaining = rounded.substring(0, rounded.length - 3);
      return '$remaining,$lastThree';
    }
    return rounded;
  }
}
