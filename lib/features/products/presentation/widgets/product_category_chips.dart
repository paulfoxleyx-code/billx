import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/products_summary.dart';

/// Horizontal scrollable category filter chips (All 24, Stationery, Paper, Other).
class ProductCategoryChips extends StatelessWidget {
  final ProductsSummary summary;
  final String activeCategory;
  final ValueChanged<String> onCategorySelected;

  const ProductCategoryChips({
    super.key,
    required this.summary,
    required this.activeCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final categories = ['All', 'Stationery', 'Paper', 'Other'];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: categories.map((cat) {
          final isSelected =
              activeCategory.toLowerCase() == cat.toLowerCase();
          final label = cat == 'All' ? 'All ${summary.totalProductsCount}' : cat;

          return Padding(
            padding: const EdgeInsets.only(right: 8.0),
            child: InkWell(
              onTap: () => onCategorySelected(cat),
              borderRadius: BorderRadius.circular(20),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 150),
                padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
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
                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                    color: isSelected
                        ? AppColors.textPrimary
                        : AppColors.textPrimary,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
