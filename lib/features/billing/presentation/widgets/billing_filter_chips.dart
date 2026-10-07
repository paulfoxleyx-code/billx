import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/billing_summary.dart';
import '../../domain/entities/invoice_item.dart';

/// Horizontal row of status filter chips: All, Paid, Pending, Overdue.
class BillingFilterChips extends StatelessWidget {
  final BillingSummary summary;
  final InvoiceStatus? activeStatus;
  final ValueChanged<InvoiceStatus?> onStatusSelected;

  const BillingFilterChips({
    super.key,
    required this.summary,
    required this.activeStatus,
    required this.onStatusSelected,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: [
          // All Chip
          _buildChip(
            label: 'All ${summary.totalInvoices}',
            isSelected: activeStatus == null,
            onTap: () => onStatusSelected(null),
          ),
          const SizedBox(width: 8),

          // Paid Chip
          _buildChip(
            label: 'Paid ${summary.paidCount}',
            isSelected: activeStatus == InvoiceStatus.paid,
            onTap: () => onStatusSelected(InvoiceStatus.paid),
          ),
          const SizedBox(width: 8),

          // Pending Chip
          _buildChip(
            label: 'Pending ${summary.pendingCount}',
            isSelected: activeStatus == InvoiceStatus.pending,
            onTap: () => onStatusSelected(InvoiceStatus.pending),
          ),
          const SizedBox(width: 8),

          // Overdue Chip
          _buildChip(
            label: 'Overdue ${summary.overdueCount}',
            isSelected: activeStatus == InvoiceStatus.overdue,
            onTap: () => onStatusSelected(InvoiceStatus.overdue),
          ),
        ],
      ),
    );
  }

  Widget _buildChip({
    required String label,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusPill,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.filterChipActiveBg
              : AppColors.filterChipInactiveBg,
          borderRadius: AppDimensions.borderRadiusPill,
          border: isSelected
              ? Border.all(color: AppColors.primaryBlueBorder, width: 1.2)
              : null,
        ),
        child: Text(
          label,
          style: AppTextStyles.pillBadgeText.copyWith(
            color: isSelected
                ? AppColors.filterChipActiveText
                : AppColors.filterChipInactiveText,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            fontSize: 13,
          ),
        ),
      ),
    );
  }
}
