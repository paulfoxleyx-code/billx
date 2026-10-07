import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/invoice_item.dart';

/// Sort options bar with "Sort by" label and selectable chips.
class BillingSortBar extends StatelessWidget {
  final InvoiceSortOption activeSortOption;
  final ValueChanged<InvoiceSortOption> onSortSelected;

  const BillingSortBar({
    super.key,
    required this.activeSortOption,
    required this.onSortSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Sort by',
          style: AppTextStyles.cardSubtitle.copyWith(
            color: AppColors.textSecondary,
            fontSize: 13,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                _buildSortChip(
                  label: 'Newest ↓',
                  option: InvoiceSortOption.newest,
                ),
                const SizedBox(width: 8),
                _buildSortChip(
                  label: 'Oldest',
                  option: InvoiceSortOption.oldest,
                ),
                const SizedBox(width: 8),
                _buildSortChip(
                  label: 'Amount',
                  option: InvoiceSortOption.amount,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSortChip({
    required String label,
    required InvoiceSortOption option,
  }) {
    final isSelected = activeSortOption == option;

    return InkWell(
      onTap: () => onSortSelected(option),
      borderRadius: AppDimensions.borderRadiusPill,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.filterChipActiveBg
              : AppColors.filterChipInactiveBg,
          borderRadius: AppDimensions.borderRadiusPill,
          border: isSelected
              ? Border.all(color: AppColors.primaryBlueBorder, width: 1)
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
