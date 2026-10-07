import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/invoice_detail.dart';

/// Card displaying payment status, method, date, and customer appreciation note.
class PaymentReceivedCard extends StatelessWidget {
  final InvoiceDetail invoice;

  const PaymentReceivedCard({
    super.key,
    required this.invoice,
  });

  @override
  Widget build(BuildContext context) {
    final formattedDate = DateFormat('d MMM yyyy').format(invoice.paymentDate);
    final dueDate = DateFormat(
      'd MMM yyyy',
    ).format(invoice.paymentDate.add(const Duration(days: 7)));
    final backgroundColor = invoice.isPaid
      ? AppColors.statusPaidBg
      : AppColors.statusPendingBg;
    final borderColor = invoice.isPaid
      ? AppColors.statusPaidBorder
      : AppColors.statusPendingBorder;
    final textColor = invoice.isPaid
      ? AppColors.statusPaidText
      : AppColors.statusPendingText;
    final dotColor = invoice.isPaid
      ? AppColors.statusPaidDot
      : AppColors.statusPendingDot;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(
          color: const Color(0xFFFEF08A).withValues(alpha: 0.6),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Paid Badge
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: backgroundColor,
              borderRadius: AppDimensions.borderRadiusPill,
              border: Border.all(color: borderColor, width: 1),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 6,
                  height: 6,
                  decoration: BoxDecoration(
                    color: dotColor,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  invoice.isPaid ? 'Paid' : 'Pending',
                  style: AppTextStyles.pillBadgeText.copyWith(
                    color: textColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),

          if (invoice.isPaid) ...[
            Text(
              'Received via ${invoice.paymentMethod} on $formattedDate',
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(invoice.note, style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          ] else ...[
            Text(
              'Due on $dueDate',
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Payment pending · ₹${invoice.total.toStringAsFixed(2)}',
              style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
            ),
          ],
        ],
      ),
    );
  }
}
