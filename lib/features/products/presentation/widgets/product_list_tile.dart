import 'dart:io';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/category_visual_widget.dart';
import '../../../account/domain/entities/inventory_capabilities.dart';
import '../../../business_operations/domain/entities/business_domain_models.dart';
import '../../../business_operations/domain/entities/business_vertical_spec.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../domain/entities/product_item.dart';

class ProductListTile extends StatelessWidget {
  final ProductItem product;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onAddStock;
  final bool hideFallbackIcon;
  final InventoryCapabilities? capabilities;
  final CosmeticsProductMeta? cosmeticsMeta;
  final BusinessVerticalSpec? verticalSpec;
  final VerticalProductSpecs? verticalProductSpecs;

  const ProductListTile({
    super.key,
    required this.product,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.onAddStock,
    this.hideFallbackIcon = false,
    this.capabilities,
    this.cosmeticsMeta,
    this.verticalSpec,
    this.verticalProductSpecs,
  });

  @override
  Widget build(BuildContext context) {
    final hasImg = product.imagePath != null && File(product.imagePath!).existsSync();
    final hasEmoji =
        product.iconEmoji != null && product.iconEmoji!.trim().isNotEmpty;
    final showVisual = hasImg || hasEmoji || !hideFallbackIcon;

    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Product Photo / Icon Thumbnail
            if (showVisual)
              Container(
                width: 44,
                height: 44,
                margin: const EdgeInsets.only(right: 12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: hasImg
                    ? ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: Image.file(
                          File(product.imagePath!),
                          width: 44,
                          height: 44,
                          fit: BoxFit.cover,
                        ),
                      )
                    : CategoryVisualWidget(
                        imageSource: hasEmoji
                            ? product.iconEmoji!
                            : (product.isService ? '💼' : '📦'),
                        size: 32,
                        emojiSize: 22,
                        borderRadius: 8,
                      ),
              ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: AppTextStyles.cardTitle.copyWith(fontSize: 17.5, fontWeight: FontWeight.w700),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (_cosmeticsSubtitle != null) ...[
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        if (cosmeticsMeta?.parsedShadeColor != null) ...[
                          Container(
                            width: 10,
                            height: 10,
                            margin: const EdgeInsets.only(right: 6),
                            decoration: BoxDecoration(
                              color: cosmeticsMeta!.parsedShadeColor,
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: AppColors.cardBorder,
                                width: 0.8,
                              ),
                            ),
                          ),
                        ],
                        Expanded(
                          child: Text(
                            _cosmeticsSubtitle!,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF9D174D),
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ] else if (_verticalSubtitle != null) ...[
                    const SizedBox(height: 3),
                    Text(
                      _verticalSubtitle!,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        color: verticalSpec?.accentColor ?? AppColors.primaryBlue,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Text(
                        '₹${product.price.toInt()}',
                        style: AppTextStyles.cardTitle.copyWith(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.textPrimary),
                      ),
                      Expanded(
                        child: Text(
                          product.isService
                              ? ' / ${product.unit}'
                              : ' / ${product.unit}  ·  ${_formatStock(product.formattedStockQuantity, product.unit)}',
                          style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13, color: AppColors.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  if (_hasStatusPills || _showAddStockAction) ...[
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        if (product.isOutOfStock || product.isLowStockWarning)
                          _statusPill(
                            label: product.isOutOfStock
                                ? 'Out of stock'
                                : 'Low stock',
                            bgColor: product.isOutOfStock
                                ? AppColors.statusOverdueBg
                                : AppColors.statusPendingBg,
                            textColor: product.isOutOfStock
                                ? AppColors.statusOverdueText
                                : AppColors.statusPendingText,
                          ),
                        if (_showExpiryPill)
                          _statusPill(
                            label: _expiryPillLabel,
                            bgColor: product.isExpiredNearestAt()
                                ? AppColors.statusOverdueBg
                                : AppColors.statusPendingBg,
                            textColor: product.isExpiredNearestAt()
                                ? AppColors.statusOverdueText
                                : AppColors.statusPendingText,
                          ),
                        if (_showMarginPill)
                          _statusPill(
                            label:
                                'Margin ${product.grossMarginPercent!.toStringAsFixed(0)}%',
                            bgColor: product.grossMarginPercent! >= 0
                                ? const Color(0xFFECFDF5)
                                : AppColors.statusOverdueBg,
                            textColor: product.grossMarginPercent! >= 0
                                ? const Color(0xFF047857)
                                : AppColors.statusOverdueText,
                          ),
                        if (_showShelfPill)
                          _statusPill(
                            label: product.shelfLocation!.trim(),
                            bgColor: const Color(0xFFF1F5F9),
                            textColor: AppColors.textSecondary,
                          ),
                        if (_showPaoPill)
                          _statusPill(
                            label: 'PAO ${cosmeticsMeta!.paoMonths.trim()}',
                            bgColor: const Color(0xFFFDF2F8),
                            textColor: const Color(0xFF9D174D),
                          ),
                        if (_showTesterPill)
                          _statusPill(
                            label:
                                '${cosmeticsMeta!.testerUnits} tester${cosmeticsMeta!.testerUnits == 1 ? '' : 's'}',
                            bgColor: const Color(0xFFF5F3FF),
                            textColor: const Color(0xFF6D28D9),
                          ),
                        if (_showAddStockAction) _buildAddStockButton(),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit_outlined, size: 20, color: AppColors.textPrimary),
                  onPressed: onEdit,
                  splashRadius: 20,
                  tooltip: 'Edit',
                ),
                IconButton(
                  icon: const Icon(Icons.delete_outline, size: 20, color: AppColors.textPrimary),
                  onPressed: onDelete,
                  splashRadius: 20,
                  tooltip: 'Delete',
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  bool get _showExpiryPill {
    if (product.isService) return false;
    final caps = capabilities;
    if (caps == null || !caps.trackExpiryAndBatches) return false;
    return product.isExpiredNearestAt() ||
        product.isExpiringWithinDays(caps.expiryAlertDays);
  }

  String get _expiryPillLabel {
    if (product.isExpiredNearestAt()) return 'Expired';
    final exp = product.nearestExpiryDate;
    if (exp == null) return 'Expiring soon';
    return 'Exp ${DateFormat('d MMM').format(exp)}';
  }

  bool get _showMarginPill =>
      capabilities?.trackCostAndMargin == true &&
      product.grossMarginPercent != null;

  String? get _cosmeticsSubtitle {
    final meta = cosmeticsMeta;
    if (meta == null) return null;
    final parts = [
      meta.brand.trim(),
      meta.shadeName.trim(),
      meta.packSize.trim(),
    ].where((p) => p.isNotEmpty).toList();
    if (parts.isEmpty) return null;
    return parts.join(' · ');
  }

  String? get _verticalSubtitle {
    final spec = verticalSpec;
    final specs = verticalProductSpecs;
    if (spec == null || specs == null || !specs.hasAnyAttribute) return null;
    final prioritizedKeys = spec.itemFields
        .where((f) => f.showInTileBadge)
        .map((f) => f.key)
        .toList();
    var parts = specs.nonEmptyValues(prioritizedKeys);
    if (parts.isEmpty) {
      parts = specs.nonEmptyValues(spec.itemFields.map((f) => f.key));
    }
    if (parts.isEmpty) return null;
    return parts.take(3).join(' · ');
  }

  bool get _showPaoPill =>
      cosmeticsMeta != null && cosmeticsMeta!.paoMonths.trim().isNotEmpty;

  bool get _showTesterPill =>
      cosmeticsMeta != null && cosmeticsMeta!.testerUnits > 0;

  bool get _showShelfPill =>
      capabilities?.enableCycleCountAndShelfLocation == true &&
      !product.isService &&
      (product.shelfLocation?.trim().isNotEmpty ?? false);

  bool get _hasStatusPills =>
      product.isOutOfStock ||
      product.isLowStockWarning ||
      _showExpiryPill ||
      _showMarginPill ||
      _showShelfPill ||
      _showPaoPill ||
      _showTesterPill;

  bool get _showAddStockAction =>
      !product.isService && onAddStock != null;

  Widget _buildAddStockButton() {
    return Material(
      color: const Color(0xFFEFF6FF),
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        key: ValueKey('product_add_stock_${product.id}'),
        onTap: onAddStock,
        borderRadius: BorderRadius.circular(10),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.add_rounded,
                size: 13.5,
                color: AppColors.primaryBlue,
              ),
              SizedBox(width: 3),
              Text(
                'Add Stock',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryBlue,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusPill({
    required String label,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: textColor,
        ),
      ),
    );
  }

  String _formatStock(String qtyText, String unit) {
    final pluralUnit = unit.toLowerCase() == 'box' ? 'boxes' : '${unit}s';
    return '$qtyText $pluralUnit in stock';
  }
}
