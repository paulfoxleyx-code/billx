import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/invoice_line_item.dart';

/// Tabular display of itemized invoice lines: Item, Qty, Rate, Amount.
class InvoiceItemsTable extends StatelessWidget {
  final List<InvoiceLineItem> items;

  const InvoiceItemsTable({
    super.key,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Table Header
        Row(
          children: [
            Expanded(
              flex: 5,
              child: Text(
                'Item',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Text(
                'Qty',
                textAlign: TextAlign.center,
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                'Rate',
                textAlign: TextAlign.right,
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Text(
                'Amount',
                textAlign: TextAlign.right,
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13,
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        const Divider(color: Color(0xFFF1F5F9), height: 16, thickness: 1),

        // Line Item Rows
        ...items.map((item) {
          final isLast = item == items.last;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 8.0),
                child: Row(
                  children: [
                    // Item Name + optional HSN/SAC
                    Expanded(
                      flex: 5,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: AppTextStyles.cardTitle.copyWith(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          if (item.hsnSac != null &&
                              item.hsnSac!.trim().isNotEmpty)
                            Text(
                              'HSN/SAC: ${item.hsnSac}',
                              style: AppTextStyles.cardSubtitle.copyWith(
                                fontSize: 11,
                                color: AppColors.textSecondary,
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Qty
                    Expanded(
                      flex: 2,
                      child: Text(
                        item.unit != null && item.unit!.trim().isNotEmpty && item.quantityMilli != null && item.quantityMilli! % 1000 != 0
                            ? '${item.formattedQuantity} ${item.unit}'
                            : item.formattedQuantity,
                        textAlign: TextAlign.center,
                        style: AppTextStyles.cardTitle.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    // Rate
                    Expanded(
                      flex: 3,
                      child: Text(
                        '₹${item.rate.toInt()}',
                        textAlign: TextAlign.right,
                        style: AppTextStyles.cardTitle.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),

                    // Amount
                    Expanded(
                      flex: 3,
                      child: Text(
                        '₹${_formatAmount(item.amount)}',
                        textAlign: TextAlign.right,
                        style: AppTextStyles.cardTitle.copyWith(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                const Divider(
                  color: Color(0xFFF1F5F9),
                  height: 12,
                  thickness: 1,
                ),
            ],
          );
        }),
      ],
    );
  }

  String _formatAmount(double amount) {
    // Return formatted with comma e.g. 2,000 or 1,000
    final rounded = amount.toInt().toString();
    if (rounded.length > 3) {
      final lastThree = rounded.substring(rounded.length - 3);
      final remaining = rounded.substring(0, rounded.length - 3);
      return '$remaining,$lastThree';
    }
    return rounded;
  }
}
