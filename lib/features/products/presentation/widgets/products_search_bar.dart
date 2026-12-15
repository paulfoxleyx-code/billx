import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Search input bar matching the Products catalogue design.
class ProductsSearchBar extends StatelessWidget {
  final TextEditingController? controller;
  final ValueChanged<String>? onSearchChanged;
  final VoidCallback? onClear;
  final VoidCallback? onScanBarcode;

  const ProductsSearchBar({
    super.key,
    this.controller,
    this.onSearchChanged,
    this.onClear,
    this.onScanBarcode,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 48,
      decoration: BoxDecoration(
        color: AppColors.searchBarBg,
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 14.0),
      child: Row(
        children: [
          const Icon(
            Icons.search,
            color: AppColors.textSecondary,
            size: 20,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TextField(
              controller: controller,
              onChanged: onSearchChanged,
              textInputAction: TextInputAction.search,
              onSubmitted: onSearchChanged,
              style: AppTextStyles.cardTitle.copyWith(
                fontWeight: FontWeight.w500,
                fontSize: 15,
              ),
              decoration: InputDecoration(
                hintText: 'Search your products',
                hintStyle: AppTextStyles.cardSubtitle.copyWith(
                  color: AppColors.textSecondary,
                  fontSize: 15,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          if (controller != null && controller!.text.isNotEmpty)
            GestureDetector(
              onTap: () {
                controller!.clear();
                if (onClear != null) {
                  onClear!();
                } else if (onSearchChanged != null) {
                  onSearchChanged!('');
                }
              },
              child: const Icon(
                Icons.close,
                color: AppColors.textSecondary,
                size: 18,
              ),
            ),
          if (onScanBarcode != null)
            IconButton(
              key: const ValueKey('products_scan_barcode_btn'),
              tooltip: 'Scan barcode',
              onPressed: onScanBarcode,
              constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
              padding: EdgeInsets.zero,
              icon: const Icon(
                Icons.qr_code_scanner_rounded,
                color: AppColors.primaryBlue,
                size: 20,
              ),
            ),
        ],
      ),
    );
  }
}
