import 'dart:io';

import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/widgets/category_visual_widget.dart';
import '../../domain/entities/product_item.dart';

class ProductListTile extends StatelessWidget {
  final ProductItem product;
  final VoidCallback? onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool hideFallbackIcon;

  const ProductListTile({
    super.key,
    required this.product,
    this.onTap,
    this.onEdit,
    this.onDelete,
    this.hideFallbackIcon = false,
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
                              : ' / ${product.unit}  ·  ${_formatStock(product.stockQuantity, product.unit)}',
                          style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13, color: AppColors.textSecondary),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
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

  String _formatStock(int count, String unit) {
    final pluralUnit = unit.toLowerCase() == 'box' ? 'boxes' : '${unit}s';
    return '$count $pluralUnit in stock';
  }
}
