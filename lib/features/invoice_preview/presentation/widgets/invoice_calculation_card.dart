import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/money.dart';
import '../../domain/entities/invoice_detail.dart';

/// Calculation summary breakdown displaying Subtotal, Discount, tax split, and Total.
class InvoiceCalculationCard extends StatelessWidget {
  final InvoiceDetail invoice;

  const InvoiceCalculationCard({
    super.key,
    required this.invoice,
  });

  @override
  Widget build(BuildContext context) {
    final symbol = Money.symbolFor(invoice.currency);
    final rateLabel = invoice.gstPercentage % 1 == 0
        ? '${invoice.gstPercentage.toInt()}%'
        : '${invoice.gstPercentage}%';
    final hasCgstSgst = invoice.cgstAmount > 0 || invoice.sgstAmount > 0;
    final hasIgst = invoice.igstAmount > 0;

    return Column(
      children: [
        // Subtotal
        _buildSummaryRow(
          label: 'Subtotal',
          value: '$symbol${_formatCurrencyWithDecimals(invoice.subtotal)}',
        ),
        const SizedBox(height: 10),

        // Discount
        _buildSummaryRow(
          label: 'Discount',
          value: '$symbol${_formatCurrencyWithDecimals(invoice.discount)}',
        ),
        const SizedBox(height: 10),

        // Tax breakdown (CGST+SGST vs IGST or VAT/Sales Tax)
        if (hasCgstSgst) ...[
          _buildSummaryRow(
            label: 'CGST',
            value: '$symbol${_formatCurrencyWithDecimals(invoice.cgstAmount)}',
          ),
          const SizedBox(height: 8),
          _buildSummaryRow(
            label: 'SGST',
            value: '$symbol${_formatCurrencyWithDecimals(invoice.sgstAmount)}',
          ),
        ] else if (hasIgst) ...[
          _buildSummaryRow(
            label: 'IGST ($rateLabel)',
            value: '$symbol${_formatCurrencyWithDecimals(invoice.igstAmount)}',
          ),
        ] else ...[
          _buildSummaryRow(
            label: '${invoice.taxLabel} ($rateLabel)',
            value: '$symbol${_formatCurrencyWithDecimals(invoice.gstAmount)}',
          ),
        ],
        const SizedBox(height: 18),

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
                  '$symbol${_formatCurrencyInteger(invoice.total)}',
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

  String _formatCurrencyWithDecimals(double amount) {
    final formattedInt = _formatCurrencyInteger(amount);
    final decimals = (amount - amount.toInt()).toStringAsFixed(2).substring(2);
    return '$formattedInt.$decimals';
  }

  String _formatCurrencyInteger(double amount) {
    final rounded = amount.toInt().toString();
    if (rounded.length > 3) {
      final lastThree = rounded.substring(rounded.length - 3);
      final remaining = rounded.substring(0, rounded.length - 3);
      return '$remaining,$lastThree';
    }
    return rounded;
  }
}
