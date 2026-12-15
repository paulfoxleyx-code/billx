import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';

class AddProductsSearchBar extends StatelessWidget {
  final ValueChanged<String> onChanged;
  final TextEditingController? controller;
  final VoidCallback? onScanBarcode;

  const AddProductsSearchBar({
    super.key,
    required this.onChanged,
    this.controller,
    this.onScanBarcode,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      onSubmitted: onChanged,
      textInputAction: TextInputAction.search,
      style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textPrimary),
      decoration: InputDecoration(
        hintText: 'Search product name or barcode',
        hintStyle: AppTextStyles.cardSubtitle,
        prefixIcon: const Icon(Icons.search, color: AppColors.textPrimary),
        suffixIcon: onScanBarcode != null
            ? IconButton(
                key: const ValueKey('add_products_scan_barcode_btn'),
                tooltip: 'Scan barcode',
                onPressed: onScanBarcode,
                icon: const Icon(
                  Icons.qr_code_scanner_rounded,
                  color: AppColors.primaryBlue,
                  size: 20,
                ),
              )
            : null,
        filled: true,
        fillColor: AppColors.searchBarBg,
        border: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusLarge,
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusLarge,
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: AppDimensions.borderRadiusLarge,
          borderSide: const BorderSide(color: AppColors.primaryBlue),
        ),
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
      ),
    );
  }
}