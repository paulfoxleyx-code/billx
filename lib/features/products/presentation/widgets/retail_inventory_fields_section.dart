import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/money.dart';
import '../../../account/domain/entities/inventory_capabilities.dart';

/// Shared inventory metadata form section used on Add & Edit Product screens.
///
/// Renders only the sections enabled by [capabilities] and [isService]:
/// - Cost price & live gross profit / margin % ([InventoryCapabilities.trackCostAndMargin])
/// - Shelf/aisle location & max/par stock level ([InventoryCapabilities.enableCycleCountAndShelfLocation])
/// - Initial batch number & expiry date picker ([InventoryCapabilities.trackExpiryAndBatches] when adding stock)
class RetailInventoryFieldsSection extends StatelessWidget {
  final InventoryCapabilities capabilities;
  final bool isService;
  final TextEditingController costPriceController;
  final double? sellingPrice;
  final TextEditingController? shelfLocationController;
  final TextEditingController? maxStockController;
  final TextEditingController? batchNumberController;
  final DateTime? expiryDate;
  final VoidCallback? onPickExpiryDate;
  final VoidCallback? onClearExpiryDate;
  final bool showInitialBatchFields;
  final bool hasPositiveOpeningStock;
  final VoidCallback? onChanged;

  const RetailInventoryFieldsSection({
    super.key,
    required this.capabilities,
    required this.isService,
    required this.costPriceController,
    required this.sellingPrice,
    this.shelfLocationController,
    this.maxStockController,
    this.batchNumberController,
    this.expiryDate,
    this.onPickExpiryDate,
    this.onClearExpiryDate,
    this.showInitialBatchFields = false,
    this.hasPositiveOpeningStock = true,
    this.onChanged,
  });

  bool get _showShelfAndPar =>
      capabilities.trackInventory &&
      !isService &&
      capabilities.enableCycleCountAndShelfLocation &&
      (shelfLocationController != null || maxStockController != null);

  bool get _showInitialBatch =>
      showInitialBatchFields &&
      capabilities.trackInventory &&
      !isService &&
      capabilities.trackExpiryAndBatches &&
      hasPositiveOpeningStock &&
      batchNumberController != null;

  @override
  Widget build(BuildContext context) {
    final showCost = capabilities.trackCostAndMargin;
    if (!showCost && !_showShelfAndPar && !_showInitialBatch) {
      return const SizedBox.shrink();
    }

    final costVal = double.tryParse(costPriceController.text.trim());
    final sellVal = sellingPrice;
    final hasMarginData =
        costVal != null && costVal >= 0 && sellVal != null && sellVal > 0;
    final marginAmount = hasMarginData ? (sellVal - costVal) : null;
    final marginPct =
        hasMarginData ? (((sellVal - costVal) / sellVal) * 100.0) : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showCost) ...[
          Container(
            key: const ValueKey('retail_cost_margin_card'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isService
                      ? 'Service Cost & Margin (Optional)'
                      : 'Cost Price & Margin (Optional)',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const ValueKey('product_cost_price_input'),
                  controller: costPriceController,
                  onChanged: (_) => onChanged?.call(),
                  keyboardType:
                      const TextInputType.numberWithOptions(decimal: true),
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Purchase / Cost price (₹)',
                    hintText: '0.00',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                      borderSide: const BorderSide(
                        color: AppColors.primaryBlue,
                        width: 1.5,
                      ),
                    ),
                  ),
                ),
                if (marginAmount != null && marginPct != null) ...[
                  const SizedBox(height: 10),
                  Container(
                    key: const ValueKey('product_margin_preview'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: marginAmount >= 0
                          ? const Color(0xFFECFDF5)
                          : const Color(0xFFFEF2F2),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      children: [
                        Icon(
                          marginAmount >= 0
                              ? Icons.trending_up_rounded
                              : Icons.warning_amber_rounded,
                          size: 16,
                          color: marginAmount >= 0
                              ? const Color(0xFF047857)
                              : const Color(0xFFB91C1C),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            marginAmount >= 0
                                ? 'Profit ${Money.fromMajor(marginAmount).format()} · Margin ${marginPct.toStringAsFixed(1)}%'
                                : 'Selling below cost (${Money.fromMajor(marginAmount).format()} · ${marginPct.toStringAsFixed(1)}%)',
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: marginAmount >= 0
                                  ? const Color(0xFF047857)
                                  : const Color(0xFFB91C1C),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (_showShelfAndPar) ...[
          Container(
            key: const ValueKey('retail_shelf_par_card'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Shelf & Reorder Targets',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (shelfLocationController != null)
                      Expanded(
                        flex: 3,
                        child: TextField(
                          key: const ValueKey('product_shelf_location_input'),
                          controller: shelfLocationController,
                          onChanged: (_) => onChanged?.call(),
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Aisle / Shelf',
                            hintText: 'e.g. Aisle 2 · Rack B',
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: AppDimensions.borderRadiusMedium,
                              borderSide:
                                  const BorderSide(color: AppColors.cardBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: AppDimensions.borderRadiusMedium,
                              borderSide:
                                  const BorderSide(color: AppColors.cardBorder),
                            ),
                          ),
                        ),
                      ),
                    if (shelfLocationController != null &&
                        maxStockController != null)
                      const SizedBox(width: 10),
                    if (maxStockController != null)
                      Expanded(
                        flex: 2,
                        child: TextField(
                          key: const ValueKey('product_max_stock_input'),
                          controller: maxStockController,
                          onChanged: (_) => onChanged?.call(),
                          keyboardType: TextInputType.number,
                          style: const TextStyle(
                            fontSize: 14.5,
                            color: AppColors.textPrimary,
                          ),
                          decoration: InputDecoration(
                            labelText: 'Max / Par level',
                            hintText: 'e.g. 50',
                            filled: true,
                            fillColor: Colors.white,
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 12,
                            ),
                            border: OutlineInputBorder(
                              borderRadius: AppDimensions.borderRadiusMedium,
                              borderSide:
                                  const BorderSide(color: AppColors.cardBorder),
                            ),
                            enabledBorder: OutlineInputBorder(
                              borderRadius: AppDimensions.borderRadiusMedium,
                              borderSide:
                                  const BorderSide(color: AppColors.cardBorder),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
        if (_showInitialBatch) ...[
          Container(
            key: const ValueKey('opening_batch_expiry_card'),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.event_available_outlined,
                      size: 17,
                      color: AppColors.primaryBlue,
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        'Opening Batch & Expiry Date',
                        style: AppTextStyles.cardTitle.copyWith(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  key: const ValueKey('product_initial_batch_input'),
                  controller: batchNumberController,
                  onChanged: (_) => onChanged?.call(),
                  style: const TextStyle(
                    fontSize: 14.5,
                    color: AppColors.textPrimary,
                  ),
                  decoration: InputDecoration(
                    labelText: 'Batch / Lot number',
                    hintText: 'e.g. LOT-2026-01 (optional)',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                      borderSide:
                          const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusMedium,
                      borderSide:
                          const BorderSide(color: AppColors.cardBorder),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                InkWell(
                  key: const ValueKey('product_initial_expiry_picker'),
                  onTap: onPickExpiryDate,
                  borderRadius: AppDimensions.borderRadiusMedium,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: AppDimensions.borderRadiusMedium,
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.calendar_today_outlined,
                          size: 18,
                          color: AppColors.textSecondary,
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            expiryDate != null
                                ? 'Expires ${DateFormat('dd MMM yyyy').format(expiryDate!)}'
                                : 'Set expiry date (optional)',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: expiryDate != null
                                  ? FontWeight.w600
                                  : FontWeight.w400,
                              color: expiryDate != null
                                  ? AppColors.textPrimary
                                  : AppColors.textSecondary,
                            ),
                          ),
                        ),
                        if (expiryDate != null && onClearExpiryDate != null)
                          IconButton(
                            onPressed: onClearExpiryDate,
                            icon: const Icon(Icons.close, size: 18),
                            padding: EdgeInsets.zero,
                            constraints: const BoxConstraints(),
                            tooltip: 'Clear expiry date',
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
        ],
      ],
    );
  }
}
