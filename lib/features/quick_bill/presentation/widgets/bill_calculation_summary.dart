import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/tax/tax_calculator.dart';
import '../../../../core/utils/money.dart';
import '../../domain/entities/quick_bill_draft.dart';

/// Calculation summary breakdown displaying Subtotal, Discount, tax split, and Total.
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
    final breakdown = draft.computeTaxBreakdown();
    final symbol = Money.symbolFor(breakdown.currency);
    final subtotalMajor =
        Money.fromMinor(breakdown.subtotalMinor, currency: breakdown.currency)
            .majorUnits;
    final taxTotalMajor =
        Money.fromMinor(breakdown.taxTotalMinor, currency: breakdown.currency)
            .majorUnits;
    final cgstMajor =
        Money.fromMinor(breakdown.cgstMinor, currency: breakdown.currency)
            .majorUnits;
    final sgstMajor =
        Money.fromMinor(breakdown.sgstMinor, currency: breakdown.currency)
            .majorUnits;
    final igstMajor =
        Money.fromMinor(breakdown.igstMinor, currency: breakdown.currency)
            .majorUnits;
    final grandTotalMajor =
        Money.fromMinor(breakdown.grandTotalMinor, currency: breakdown.currency)
            .majorUnits;

    return Column(
      children: [
        // Subtotal Row
        _buildSummaryRow(
          label: breakdown.pricingMode == TaxPricingMode.inclusive
              ? 'Taxable base + disc'
              : 'Subtotal',
          value: '$symbol${subtotalMajor.toStringAsFixed(2)}',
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
              '$symbol${draft.discount.toStringAsFixed(2)}',
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Tax Row + CGST/SGST or IGST split detail
        _buildSummaryRow(
          label:
              '${breakdown.currency == 'INR' ? 'GST' : 'Tax'} · ${draft.gstPercentage.toStringAsFixed(draft.gstPercentage % 1 == 0 ? 0 : 1)}%',
          value: '$symbol${taxTotalMajor.toStringAsFixed(2)}',
        ),
        if (breakdown.supplyType == SupplyType.intraState &&
            breakdown.taxTotalMinor > 0) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'CGST $symbol${cgstMajor.toStringAsFixed(2)} • SGST $symbol${sgstMajor.toStringAsFixed(2)}',
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
            ),
          ),
        ] else if (breakdown.supplyType == SupplyType.interState &&
            breakdown.taxTotalMinor > 0) ...[
          const SizedBox(height: 4),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'IGST $symbol${igstMajor.toStringAsFixed(2)}',
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
            ),
          ),
        ],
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
                  '$symbol${grandTotalMajor.round()}',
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
