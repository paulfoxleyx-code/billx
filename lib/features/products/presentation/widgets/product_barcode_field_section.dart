import 'package:barcode_widget/barcode_widget.dart' as bw;
import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/services/barcode_validator.dart';

/// Maps a [BarcodeType] enum to its `barcode_widget` / `pdf` symbology renderer.
bw.Barcode toWidgetBarcode(BarcodeType type) {
  switch (type) {
    case BarcodeType.ean13:
      return bw.Barcode.ean13();
    case BarcodeType.ean8:
      return bw.Barcode.ean8();
    case BarcodeType.upca:
      return bw.Barcode.upcA();
    case BarcodeType.qr:
      return bw.Barcode.qrCode();
    case BarcodeType.code128:
      return bw.Barcode.code128();
  }
}

/// Shared Barcode input, symbology badge, Generate / Clear controls, inline
/// validation message, and live preview used on [AddProductPage] and
/// [EditProductPage].
class ProductBarcodeFieldSection extends StatelessWidget {
  final TextEditingController controller;
  final BarcodeType selectedType;
  final String? errorText;
  final bool isGenerating;
  final ValueChanged<String> onChanged;
  final VoidCallback onGenerateTap;
  final VoidCallback onClearTap;
  final VoidCallback? onScanTap;

  const ProductBarcodeFieldSection({
    super.key,
    required this.controller,
    required this.selectedType,
    required this.onChanged,
    required this.onGenerateTap,
    required this.onClearTap,
    this.onScanTap,
    this.errorText,
    this.isGenerating = false,
  });

  @override
  Widget build(BuildContext context) {
    final trimmed = controller.text.trim();
    final validation = trimmed.isEmpty
        ? null
        : BarcodeValidator.validate(
            trimmed,
            expectedType: selectedType == BarcodeType.qr ? BarcodeType.qr : null,
          );
    final showPreview = trimmed.isNotEmpty && (validation?.isValid ?? false);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(
          color: errorText != null ? Colors.red.shade300 : AppColors.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Barcode',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Container(
                key: const ValueKey('product_barcode_type_chip'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueLight,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Text(
                  selectedType.displayName,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('product_barcode_input'),
            controller: controller,
            onChanged: onChanged,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              hintText: 'Type manufacturer code or Generate',
              hintStyle: AppTextStyles.cardSubtitle.copyWith(fontSize: 13.5),
              errorText: errorText,
              filled: true,
              fillColor: AppColors.searchBarBg,
              isDense: true,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: const BorderSide(
                  color: AppColors.primaryBlue,
                  width: 1.5,
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (onScanTap != null)
                OutlinedButton.icon(
                  key: const ValueKey('product_barcode_scan_btn'),
                  onPressed: onScanTap,
                  icon: const Icon(Icons.qr_code_scanner_rounded, size: 16),
                  label: const Text('Scan'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryBlue,
                    side: const BorderSide(color: AppColors.primaryBlue),
                  ),
                ),
              OutlinedButton.icon(
                key: const ValueKey('product_barcode_generate_btn'),
                onPressed: isGenerating ? null : onGenerateTap,
                icon: isGenerating
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.auto_awesome, size: 16),
                label: const Text('Generate'),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlue),
                ),
              ),
              if (trimmed.isNotEmpty)
                TextButton.icon(
                  key: const ValueKey('product_barcode_clear_btn'),
                  onPressed: onClearTap,
                  icon: const Icon(Icons.clear, size: 16),
                  label: const Text('Clear'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.textSecondary,
                  ),
                ),
            ],
          ),
          if (showPreview) ...[
            const SizedBox(height: 12),
            Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    bw.BarcodeWidget(
                      barcode: toWidgetBarcode(selectedType),
                      data: trimmed,
                      width: selectedType == BarcodeType.qr ? 90 : 180,
                      height: selectedType == BarcodeType.qr ? 90 : 52,
                      drawText: false,
                      errorBuilder: (context, error) => Text(
                        'Cannot preview ${selectedType.displayName}',
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.red.shade600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      trimmed,
                      style: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
