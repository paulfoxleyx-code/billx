import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/invoice_item.dart';

/// Grouped invoice listing component organized chronologically by date sections.
class InvoiceGroupList extends StatelessWidget {
  final List<InvoiceItem> invoices;
  final ValueChanged<InvoiceItem>? onInvoiceTap;

  const InvoiceGroupList({
    super.key,
    required this.invoices,
    this.onInvoiceTap,
  });

  @override
  Widget build(BuildContext context) {
    if (invoices.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 40.0),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.search_off,
                size: 48,
                color: AppColors.textTertiary,
              ),
              const SizedBox(height: 12),
              Text(
                'No invoices found',
                style: AppTextStyles.cardTitle.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      );
    }

    final groups = _groupInvoicesByDate(invoices);

    return ListView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: groups.length,
      itemBuilder: (context, groupIndex) {
        final groupTitle = groups.keys.elementAt(groupIndex);
        final groupItems = groups[groupTitle]!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Date Group Header (e.g. Today · 17 September)
            Padding(
              padding: const EdgeInsets.only(top: 18.0, bottom: 10.0),
              child: Text(
                groupTitle,
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),

            // Invoices in this date group
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: groupItems.length,
              separatorBuilder: (context, index) => const Divider(
                height: 24,
                thickness: 1,
                color: Color(0xFFF1F5F9),
              ),
              itemBuilder: (context, itemIndex) {
                final invoice = groupItems[itemIndex];
                return _buildInvoiceRow(context, invoice);
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildInvoiceRow(BuildContext context, InvoiceItem invoice) {
    final formattedTime = DateFormat('h:mm a').format(invoice.dateTime);

    return InkWell(
      onTap: () => onInvoiceTap?.call(invoice),
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4.0),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Left: Client Name and Metadata
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    invoice.clientName,
                    style: AppTextStyles.clientName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${invoice.invoiceNumber} · $formattedTime',
                    style: AppTextStyles.clientMetadata,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // Right: Amount and Status Badge
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  CurrencyFormatter.format(invoice.amount),
                  style: AppTextStyles.billAmount,
                ),
                const SizedBox(height: 6),
                _buildStatusPill(invoice.status),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill(InvoiceStatus status) {
    final Color bgColor;
    final Color borderColor;
    final Color dotColor;
    final Color textColor;
    final String label;

    switch (status) {
      case InvoiceStatus.paid:
        bgColor = AppColors.statusPaidBg;
        borderColor = AppColors.statusPaidBorder;
        dotColor = AppColors.statusPaidDot;
        textColor = AppColors.statusPaidText;
        label = 'Paid';
        break;
      case InvoiceStatus.pending:
        bgColor = AppColors.statusPendingBg;
        borderColor = AppColors.statusPendingBorder;
        dotColor = AppColors.statusPendingDot;
        textColor = AppColors.statusPendingText;
        label = 'Pending';
        break;
      case InvoiceStatus.partiallyPaid:
        bgColor = AppColors.statusPendingBg;
        borderColor = AppColors.statusPendingBorder;
        dotColor = AppColors.statusPendingDot;
        textColor = AppColors.statusPendingText;
        label = 'Partially Paid';
        break;
      case InvoiceStatus.overdue:
        bgColor = AppColors.statusOverdueBg;
        borderColor = AppColors.statusOverdueBorder;
        dotColor = AppColors.statusOverdueDot;
        textColor = AppColors.statusOverdueText;
        label = 'Overdue';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 5.0),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: AppDimensions.borderRadiusPill,
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(
              color: dotColor,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: AppTextStyles.pillBadgeText.copyWith(
              color: textColor,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Map<String, List<InvoiceItem>> _groupInvoicesByDate(List<InvoiceItem> items) {
    final Map<String, List<InvoiceItem>> groups = {};
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final yesterday = today.subtract(const Duration(days: 1));

    for (final item in items) {
      final itemDay = DateTime(
        item.dateTime.year,
        item.dateTime.month,
        item.dateTime.day,
      );
      final String groupKey;
      if (itemDay == today) {
        groupKey = 'Today · ${DateFormat('d MMMM').format(item.dateTime)}';
      } else if (itemDay == yesterday) {
        groupKey = 'Yesterday · ${DateFormat('d MMMM').format(item.dateTime)}';
      } else {
        groupKey = DateFormat('d MMMM').format(item.dateTime);
      }

      groups.putIfAbsent(groupKey, () => []).add(item);
    }

    return groups;
  }
}
