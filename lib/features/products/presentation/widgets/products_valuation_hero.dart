import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/products_summary.dart';

/// Hero metric banner showing total stock valuation and count.
class ProductsValuationHero extends StatelessWidget {
  final ProductsSummary summary;
  final bool isServices;

  const ProductsValuationHero({
    super.key,
    required this.summary,
    this.isServices = false,
  });

  @override
  Widget build(BuildContext context) {
    final count = summary.totalProductsCount;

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
