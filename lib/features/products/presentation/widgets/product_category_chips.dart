import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/products_summary.dart';

/// Horizontal scrollable category filter chips derived dynamically from the catalogue.
class ProductCategoryChips extends StatelessWidget {
  final ProductsSummary summary;
  final String activeCategory;
  final ValueChanged<String> onCategorySelected;
  final List<String>? customCategories;
  final int lowStockCount;
  final bool isLowStockSelected;
  final VoidCallback? onLowStockTap;
  final int expiringSoonCount;
  final bool isExpiringSoonSelected;
  final VoidCallback? onExpiringSoonTap;

  const ProductCategoryChips({
    super.key,
    required this.summary,
    required this.activeCategory,
    required this.onCategorySelected,
    this.customCategories,
    this.lowStockCount = 0,
    this.isLowStockSelected = false,
    this.onLowStockTap,
    this.expiringSoonCount = 0,
    this.isExpiringSoonSelected = false,
    this.onExpiringSoonTap,
  });

  @override
  Widget build(BuildContext context) {
    final categories = <String>['All'];

    if (customCategories != null && customCategories!.isNotEmpty) {
      for (final cat in customCategories!) {
        if (!categories.any((c) => c.toLowerCase() == cat.toLowerCase())) {
          categories.add(cat);
        }
      }
    }

    for (final cat in summary.categoryCounts.keys) {
      if (cat.toLowerCase() != 'all' && !categories.any((c) => c.toLowerCase() == cat.toLowerCase())) {
        categories.add(cat);
      }
    }

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          ...categories.map((cat) {
            final isSelected = !isLowStockSelected &&
                activeCategory.toLowerCase() == cat.toLowerCase();
            final label =
                cat == 'All' ? 'All ${summary.totalProductsCount}' : cat;

            return Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: InkWell(
                onTap: () => onCategorySelected(cat),
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 18,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isSelected
                        ? const Color(0xFFE0EDFF)
                        : AppColors.filterChipInactiveBg,
                    borderRadius: BorderRadius.circular(20),
                    border: isSelected
                        ? Border.all(color: const Color(0xFFBFDBFE), width: 1)
                        : null,
                  ),
                  child: Text(
                    label,
                    style: AppTextStyles.cardSubtitle.copyWith(
                      fontSize: 14,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w500,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ),
            );
          }),
          if (lowStockCount > 0 && onLowStockTap != null)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: InkWell(
                key: const ValueKey('low_stock_filter_chip'),
                onTap: onLowStockTap,
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isLowStockSelected
                        ? AppColors.statusPendingBg
                        : const Color(0xFFFFFBEB),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isLowStockSelected
                          ? AppColors.statusPendingText
                          : const Color(0xFFFDE68A),
                      width: isLowStockSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Text(
                    'Low stock ($lowStockCount)',
                    style: AppTextStyles.cardSubtitle.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.statusPendingText,
                    ),
                  ),
                ),
              ),
            ),
          if (expiringSoonCount > 0 && onExpiringSoonTap != null)
            Padding(
              padding: const EdgeInsets.only(right: 8.0),
              child: InkWell(
                key: const ValueKey('expiring_soon_filter_chip'),
                onTap: onExpiringSoonTap,
                borderRadius: BorderRadius.circular(20),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    color: isExpiringSoonSelected
                        ? AppColors.statusOverdueBg
                        : const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: isExpiringSoonSelected
                          ? AppColors.statusOverdueText
                          : const Color(0xFFFECACA),
                      width: isExpiringSoonSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Text(
                    'Expiring ($expiringSoonCount)',
                    style: AppTextStyles.cardSubtitle.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                      color: AppColors.statusOverdueText,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
