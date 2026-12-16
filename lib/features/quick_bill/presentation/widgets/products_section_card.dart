import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/bill_product_item.dart';

/// Card showing the bill's products, quantities, and "Add / Change" picker link.
class ProductsSectionCard extends StatelessWidget {
  final List<BillProductItem> products;
  final VoidCallback? onAddChangeTap;
  final void Function(String productId, int newQuantity)? onQuantityChanged;
  final void Function(String productId, int newQuantityMilli)?
      onQuantityMilliChanged;
  final void Function(BillProductItem item)? onQuantityTap;

  const ProductsSectionCard({
    super.key,
    required this.products,
    this.onAddChangeTap,
    this.onQuantityChanged,
    this.onQuantityMilliChanged,
    this.onQuantityTap,
  });

  @override
  Widget build(BuildContext context) {
    final activeProducts =
        products.where((p) => p.effectiveQuantityMilli > 0).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Section Header Row: Products + Add / Change
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'Products',
              style: AppTextStyles.sectionHeaderTitle.copyWith(
                fontSize: 16,
              ),
            ),
            InkWell(
              onTap: onAddChangeTap,
              borderRadius: BorderRadius.circular(6),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4.0, vertical: 2.0),
                child: Text(
                  'Add / Change',
                  style: AppTextStyles.sectionActionLink.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Product Items Card
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
          decoration: BoxDecoration(
            color: const Color(0xFFF3F7FF),
            borderRadius: AppDimensions.borderRadiusLarge,
          ),
          child: activeProducts.isEmpty
              ? Container(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  alignment: Alignment.center,
                  child: Column(
                    children: [
                      const Icon(
                        Icons.inventory_2_outlined,
                        size: 36,
                        color: Color(0xFF94A3B8),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'No items in this bill yet',
                        style: AppTextStyles.cardSubtitle.copyWith(
                          fontSize: 13,
                          color: const Color(0xFF64748B),
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextButton.icon(
                        onPressed: onAddChangeTap,
                        icon: const Icon(Icons.add, size: 16),
                        label: const Text('Add Items'),
                        style: TextButton.styleFrom(
                          backgroundColor: const Color(0xFF0F3E99),
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 8,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                        ),
                      ),
                    ],
                  ),
                )
              : Column(
                  children: activeProducts.asMap().entries.map((entry) {
                    final index = entry.key;
                    final product = entry.value;

                    return Column(
                      children: [
                        if (index > 0) ...[
                          const SizedBox(height: 10),
                          const Divider(
                            height: 1,
                            thickness: 1,
                            color: Color(0xFFE2E8F0),
                          ),
                          const SizedBox(height: 10),
                        ],
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            // Left: Product Name & Subtitle
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    product.name,
                                    style: AppTextStyles.cardTitle.copyWith(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w700,
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    product.isService &&
                                            product.durationMinutes != null
                                        ? '⏱️ ${product.durationMinutes} mins • ₹${product.unitPrice.toStringAsFixed(0)}'
                                        : '₹${product.unitPrice.toStringAsFixed(0)}${product.unit != null ? ' / ${product.unit}' : ''}',
                                    style: AppTextStyles.cardSubtitle.copyWith(
                                      fontSize: 13.5,
                                      color: const Color(0xFF64748B),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Inline Quantity Stepper: [-] qty [+]
                            Container(
                              height: 30,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(6),
                                border: Border.all(
                                  color: const Color(0xFFCBD5E1),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  SizedBox(
                                    width: 26,
                                    height: 30,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      iconSize: 14,
                                      icon: const Icon(Icons.remove),
                                      color: const Color(0xFF0F3E99),
                                      tooltip: 'Decrease ${product.name}',
                                      onPressed: onQuantityMilliChanged != null
                                          ? () {
                                              final next =
                                                  product.effectiveQuantityMilli -
                                                      1000;
                                              onQuantityMilliChanged!(
                                                product.id,
                                                next < 0 ? 0 : next,
                                              );
                                            }
                                          : (onQuantityChanged != null
                                              ? () => onQuantityChanged!(
                                                    product.id,
                                                    product.quantity - 1,
                                                  )
                                              : null),
                                    ),
                                  ),
                                  InkWell(
                                    onTap: onQuantityTap != null
                                        ? () => onQuantityTap!(product)
                                        : null,
                                    borderRadius: BorderRadius.circular(4),
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 4,
                                      ),
                                      child: Text(
                                        product.formattedQuantity,
                                        style: const TextStyle(
                                          fontSize: 12.5,
                                          fontWeight: FontWeight.w700,
                                          color: Color(0xFF0F3E99),
                                        ),
                                      ),
                                    ),
                                  ),
                                  SizedBox(
                                    width: 26,
                                    height: 30,
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      iconSize: 14,
                                      icon: const Icon(Icons.add),
                                      color: const Color(0xFF0F3E99),
                                      tooltip: 'Increase ${product.name}',
                                      onPressed: onQuantityMilliChanged != null
                                          ? () => onQuantityMilliChanged!(
                                                product.id,
                                                product.effectiveQuantityMilli +
                                                    1000,
                                              )
                                          : (onQuantityChanged != null
                                              ? () => onQuantityChanged!(
                                                    product.id,
                                                    product.quantity + 1,
                                                  )
                                              : null),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),

                            // Right: Line Total Amount
                            Text(
                              '₹${product.lineTotal.toStringAsFixed(2)}',
                              style: AppTextStyles.billAmount.copyWith(
                                fontSize: 16.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  }).toList(),
                ),
        ),
        const SizedBox(height: 8),

        // Helper Caption
        Text(
          'Edit quantities above or use Add / Change to open the full catalog.',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 12.5,
            color: AppColors.textSecondary,
          ),
        ),
      ],
    );
  }
}
