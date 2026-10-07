import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../domain/entities/recent_bill.dart';

/// Section listing recent client invoices with their amounts and payment status badges.
/// Displays only the 2 latest bills by default, and expands to show all on "View all" click.
class RecentBillingSection extends StatefulWidget {
  final List<RecentBill> bills;
  final VoidCallback? onViewAll;
  final ValueChanged<RecentBill>? onBillTap;

  const RecentBillingSection({
    super.key,
    required this.bills,
    this.onViewAll,
    this.onBillTap,
  });

  @override
  State<RecentBillingSection> createState() => _RecentBillingSectionState();
}

class _RecentBillingSectionState extends State<RecentBillingSection> {
  bool _showAll = false;

  @override
  Widget build(BuildContext context) {
    final displayedBills =
        _showAll ? widget.bills : widget.bills.take(2).toList();
    final hasMore = widget.bills.length > 2;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Text(
                'Recent client billing',
                style: AppTextStyles.sectionHeaderTitle,
              ),
            ),
            if (hasMore)
              InkWell(
                onTap: () {
                  setState(() {
                    _showAll = !_showAll;
                  });
                  widget.onViewAll?.call();
                },
                borderRadius: BorderRadius.circular(6),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 4.0,
                    vertical: 2.0,
                  ),
                  child: Text(
                    _showAll ? 'Show less' : 'View all',
                    style: AppTextStyles.sectionActionLink,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: 14),

        // List of Billing Items
        if (displayedBills.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12.0),
            child: Text(
              'No recent bills',
              style: AppTextStyles.cardSubtitle,
            ),
          )
        else
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: displayedBills.length,
            separatorBuilder: (context, index) => const Divider(
              height: 28,
              thickness: 1,
              color: Color(0xFFF1F5F9),
            ),
            itemBuilder: (context, index) {
              final bill = displayedBills[index];
              return _buildBillItem(bill);
            },
          ),
      ],
    );
  }

  Widget _buildBillItem(RecentBill bill) {
    final formattedDate = DateFormat('d MMM yyyy').format(bill.date);

    return InkWell(
      onTap: () => widget.onBillTap?.call(bill),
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
                    bill.clientName,
                    style: AppTextStyles.clientName,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${bill.invoiceNumber} · $formattedDate',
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
                  CurrencyFormatter.format(bill.amount),
                  style: AppTextStyles.billAmount,
                ),
                const SizedBox(height: 6),
                _buildStatusPill(bill.status),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusPill(BillPaymentStatus status) {
    final isPaid = status == BillPaymentStatus.paid;

    final bgColor = isPaid ? AppColors.statusPaidBg : AppColors.statusPendingBg;
    final borderColor = isPaid ? AppColors.statusPaidBorder : AppColors.statusPendingBorder;
    final dotColor = isPaid ? AppColors.statusPaidDot : AppColors.statusPendingDot;
    final textColor = isPaid ? AppColors.statusPaidText : AppColors.statusPendingText;
    final label = isPaid ? 'Paid' : 'Pending';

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
}
