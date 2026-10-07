import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/quick_bill_draft.dart';

/// Calculation summary breakdown displaying Subtotal, Discount, GST, and Total.
class BillCalculationSummary extends StatelessWidget {
  final QuickBillDraft draft;
  final VoidCallback? onAddDiscountTap;

  const BillCalculationSummary({
    super.key,
    required this.draft,
    this.onAddDiscountTap,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Subtotal Row
        _buildSummaryRow(
          label: 'Subtotal',
          value: '₹${draft.subtotal.toStringAsFixed(2)}',
        ),
        const SizedBox(height: 12),

        // Discount Row with Add action
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Discount',
                      style: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 15,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    Text(
                      ' · ',
                      style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
                    ),
                    InkWell(
                      onTap: onAddDiscountTap,
                      child: Text(
                        'Add',
                        style: AppTextStyles.sectionActionLink.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '₹${draft.discount.toStringAsFixed(2)}',
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // GST Row
        _buildSummaryRow(
          label: 'GST · ${draft.gstPercentage.toInt()}%',
          value: '₹${draft.gstAmount.toStringAsFixed(2)}',
        ),
        const SizedBox(height: 16),

        // Big Total Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              'Total',
              style: AppTextStyles.storeTitle.copyWith(
                fontSize: 22,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(width: 8),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerRight,
                child: Text(
                  '₹${draft.grandTotal.round()}',
                  style: AppTextStyles.salesHeroAmount.copyWith(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildSummaryRow({
    required String label,
    required String value,
  }) {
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
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 8),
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
}
