import 'dart:io';

import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/category_visual_widget.dart';
import '../../../products/domain/entities/product_item.dart';

/// Product and service catalogue card for Quick Bill.
/// Renders distinct, specialized layouts for:
/// - Products (Retail / Supermarket / Grocery) with MRP, savings chip, units & stock
/// - Services (Salon / Spa / Maintenance) with duration, specialist badge & descriptions
class AddProductItemTile extends StatelessWidget {
  final ProductItem product;
  final int quantity;
  final int? quantityMilli;
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback? onTapQuantity;
  final bool showExpiryBadges;
  final int expiryAlertDays;
  final bool isGridMode;
  final bool hideFallbackIcon;

  const AddProductItemTile({
    super.key,
    required this.product,
    required this.quantity,
    this.quantityMilli,
    required this.onIncrement,
    required this.onDecrement,
    this.onTapQuantity,
    this.showExpiryBadges = false,
    this.expiryAlertDays = 15,
    this.isGridMode = false,
    this.hideFallbackIcon = false,
  });

  int get _effectiveMilli =>
      quantityMilli ?? (quantity * QuantityFormatter.scale);
  bool get _isOutOfStock =>
      !product.isService && product.effectiveStockMilli <= 0;
  bool get _canIncrement =>
      product.isService || _effectiveMilli < product.effectiveStockMilli;
  bool get _isExpired =>
      showExpiryBadges && !product.isService && product.isExpiredNearestAt();
  bool get _isExpiringSoon =>
      showExpiryBadges &&
      !product.isService &&
      !_isExpired &&
      product.isExpiringWithinDays(expiryAlertDays);

  bool get _hasVisual {
    final hasImg =
        product.imagePath != null && File(product.imagePath!).existsSync();
    final hasEmoji =
        product.iconEmoji != null && product.iconEmoji!.trim().isNotEmpty;
    return hasImg || hasEmoji || !hideFallbackIcon;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: EdgeInsets.all(isGridMode && !product.isService ? 12 : 14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(
          color: _effectiveMilli > 0
              ? const Color(0xFF0F3E99).withValues(alpha: 0.35)
              : AppColors.cardBorder,
          width: _effectiveMilli > 0 ? 1.5 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: product.isService
          ? _buildServiceLayout(context)
          : (isGridMode
              ? _buildProductGridCard(context)
              : _buildProductLayout(context)),
    );
  }

  Widget _buildThumbnail({
    double size = 48,
    double fontSize = 24,
    double radius = 12,
    Color bgColor = const Color(0xFFEEF4FF),
    String fallbackEmoji = '📦',
  }) {
    final hasImg = product.imagePath != null && File(product.imagePath!).existsSync();
    final emoji = product.iconEmoji?.trim() ?? '';
    if (!hasImg && emoji.isEmpty && hideFallbackIcon) {
      return const SizedBox.shrink();
    }
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(radius),
      ),
      alignment: Alignment.center,
      child: hasImg
          ? ClipRRect(
              borderRadius: BorderRadius.circular(radius),
              child: Image.file(
                File(product.imagePath!),
                width: size,
                height: size,
                fit: BoxFit.cover,
              ),
            )
          : CategoryVisualWidget(
              imageSource: emoji.isNotEmpty ? emoji : fallbackEmoji,
              size: size,
              emojiSize: fontSize,
              borderRadius: radius,
            ),
    );
  }

  // ─── Format 1: Service layout (Salon, Spa, Personal Care) ────────────────
  Widget _buildServiceLayout(BuildContext context) {
    final priceStr = product.price % 1 == 0
        ? product.price.toStringAsFixed(0)
        : product.price.toStringAsFixed(2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Service Icon Avatar / Photo
            if (_hasVisual) ...[
              _buildThumbnail(
                size: 48,
                fontSize: 24,
                radius: 12,
                bgColor: const Color(0xFFF3E8FF),
                fallbackEmoji: '✂️',
              ),
              const SizedBox(width: 12),
            ],

            // Service Title & Details
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    product.name,
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (product.description != null &&
                      product.description!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      product.description!,
                      style: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 12,
                        color: const Color(0xFF64748B),
                        height: 1.25,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),

        // Service Metadata Badges Row (Duration, Specialist, Subcategory)
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            if (product.durationMinutes != null)
              _buildBadge(
                icon: Icons.timer_outlined,
                label: '${product.durationMinutes} mins',
                bgColor: const Color(0xFFE0F2FE),
                textColor: const Color(0xFF0284C7),
              ),
            if (product.specialist != null)
              _buildBadge(
                icon: Icons.person_outline,
                label: product.specialist!,
                bgColor: const Color(0xFFF1F5F9),
                textColor: const Color(0xFF475569),
              ),
            if (product.subCategory != null)
              _buildBadge(
                label: product.subCategory!,
                bgColor: const Color(0xFFFEF3C7),
                textColor: const Color(0xFFB45309),
              ),
          ],
        ),
        const SizedBox(height: 12),

        // Bottom Row: Rate + Stepper
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    '₹ $priceStr',
                    style: AppTextStyles.billAmount.copyWith(
                      fontSize: 18,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF0F3E99),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '/ session',
                      style: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 12,
                        color: const Color(0xFF94A3B8),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            _buildQuantityStepper(context),
          ],
        ),
      ],
    );
  }

  // ─── Format 2: Product layout (Grocery, Supermarket, Retail) ─────────────
  Widget _buildProductLayout(BuildContext context) {
    final priceStr = product.price % 1 == 0
        ? product.price.toStringAsFixed(0)
        : product.price.toStringAsFixed(2);

    final hasMrpDiscount = product.mrp != null && product.mrp! > product.price;
    final mrpStr = hasMrpDiscount
        ? (product.mrp! % 1 == 0
            ? product.mrp!.toStringAsFixed(0)
            : product.mrp!.toStringAsFixed(2))
        : '';
    final savings = hasMrpDiscount ? (product.mrp! - product.price) : 0.0;
    final savingsStr = savings % 1 == 0
        ? savings.toStringAsFixed(0)
        : savings.toStringAsFixed(2);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Product Emoji / Photo Thumbnail
        if (_hasVisual) ...[
          _buildThumbnail(
            size: 48,
            fontSize: 24,
            radius: 12,
            bgColor: const Color(0xFFEEF4FF),
            fallbackEmoji: '📦',
          ),
          const SizedBox(width: 12),
        ],

        // Product Information
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 3),
              if (product.description != null &&
                  product.description!.isNotEmpty) ...[
                Text(
                  product.description!,
                  style: AppTextStyles.cardSubtitle.copyWith(
                    fontSize: 12,
                    color: const Color(0xFF64748B),
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 3),
              ],
              Text(
                _isOutOfStock
                    ? 'Unit: ${product.unit} • Out of stock'
                    : 'Unit: ${product.unit} • Stock: ${product.formattedStockQuantity}',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 12,
                  color: _isOutOfStock
                      ? AppColors.statusOverdueText
                      : (product.isLowStockWarning
                          ? AppColors.statusPendingText
                          : AppColors.textSecondary),
                  fontWeight: _isOutOfStock || product.isLowStockWarning
                      ? FontWeight.w600
                      : FontWeight.w400,
                ),
              ),
              if (_isExpired || _isExpiringSoon) ...[
                const SizedBox(height: 4),
                _buildBadge(
                  icon: Icons.schedule_rounded,
                  label: _isExpired ? 'Expired batch' : 'Expiring soon',
                  bgColor: _isExpired
                      ? AppColors.statusOverdueBg
                      : AppColors.statusPendingBg,
                  textColor: _isExpired
                      ? AppColors.statusOverdueText
                      : AppColors.statusPendingText,
                ),
              ],
              const SizedBox(height: 6),
              // Pricing row: Selling price + MRP + Savings Badge
              Wrap(
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: 6,
                runSpacing: 4,
                children: [
                  Text(
                    '₹ $priceStr',
                    style: AppTextStyles.billAmount.copyWith(
                      fontSize: 18.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  if (hasMrpDiscount) ...[
                    Text(
                      '₹$mrpStr',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                        decoration: TextDecoration.lineThrough,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE6F4EA),
                        borderRadius: BorderRadius.circular(4),
                      ),
                      child: Text(
                        'SAVE ₹$savingsStr',
                        style: const TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF137333),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),

        // Add / Stepper Button
        _buildQuantityStepper(context),
      ],
    );
  }

  // ─── Add / Quantity Stepper Widget ──────────────────────────────────────
  Widget _buildQuantityStepper(BuildContext context) {
    if (_effectiveMilli == 0) {
      if (_isOutOfStock) {
        return Container(
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.statusOverdueBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: const Text(
            'Out of stock',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.statusOverdueText,
            ),
          ),
        );
      }

      // "+ ADD" Button
      return Container(
        height: 36,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFF0F3E99),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F3E99).withValues(alpha: 0.08),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Hidden/disabled decrement button maintaining tooltip & contract
            SizedBox(
              width: 26,
              height: 36,
              child: IconButton(
                padding: EdgeInsets.zero,
                iconSize: 16,
                onPressed: null,
                icon: const Icon(Icons.remove),
                color: Colors.transparent,
                disabledColor: const Color(0xFFCBD5E1),
                tooltip: 'Decrease ${product.name}',
              ),
            ),
            GestureDetector(
              onTap: onIncrement,
              onLongPress: onTapQuantity,
              behavior: HitTestBehavior.opaque,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 4),
                child: Text(
                  'ADD',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF0F3E99),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 26,
              height: 36,
              child: IconButton(
                padding: EdgeInsets.zero,
                iconSize: 18,
                onPressed: onIncrement,
                icon: const Icon(Icons.add),
                color: const Color(0xFF0F3E99),
                tooltip: 'Increase ${product.name}',
              ),
            ),
          ],
        ),
      );
    }

    // Active Stepper `[-] qty [+]`
    return Container(
      height: 36,
      decoration: BoxDecoration(
        color: const Color(0xFF0F3E99),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F3E99).withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 30,
            height: 36,
            child: IconButton(
              padding: EdgeInsets.zero,
              iconSize: 18,
              onPressed: onDecrement,
              icon: const Icon(Icons.remove),
              color: Colors.white,
              tooltip: 'Decrease ${product.name}',
            ),
          ),
          InkWell(
            onTap: onTapQuantity,
            borderRadius: BorderRadius.circular(4),
            child: Container(
              constraints: const BoxConstraints(minWidth: 24),
              padding: const EdgeInsets.symmetric(horizontal: 2),
              alignment: Alignment.center,
              child: Text(
                QuantityFormatter.formatMilli(_effectiveMilli),
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
            ),
          ),
          SizedBox(
            width: 30,
            height: 36,
            child: IconButton(
              padding: EdgeInsets.zero,
              iconSize: 18,
              onPressed: onIncrement,
              icon: const Icon(Icons.add),
              color: _canIncrement
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.45),
              tooltip: 'Increase ${product.name}',
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBadge({
    IconData? icon,
    required String label,
    required Color bgColor,
    required Color textColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 12, color: textColor),
            const SizedBox(width: 3),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }

  // ─── Format 3: Product Grid Card (Grocery, Supermarket 2-column grid) ──
  Widget _buildProductGridCard(BuildContext context) {
    final priceStr = product.price % 1 == 0
        ? product.price.toStringAsFixed(0)
        : product.price.toStringAsFixed(2);

    final hasMrpDiscount = product.mrp != null && product.mrp! > product.price;
    final mrpStr = hasMrpDiscount
        ? (product.mrp! % 1 == 0
            ? product.mrp!.toStringAsFixed(0)
            : product.mrp!.toStringAsFixed(2))
        : '';
    final savings = hasMrpDiscount ? (product.mrp! - product.price) : 0.0;
    final savingsStr = savings % 1 == 0
        ? savings.toStringAsFixed(0)
        : savings.toStringAsFixed(2);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Top row: Emoji thumbnail + Save badge if applicable
        if (_hasVisual || hasMrpDiscount) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_hasVisual)
                _buildThumbnail(
                  size: 44,
                  fontSize: 22,
                  radius: 10,
                  bgColor: const Color(0xFFEEF4FF),
                  fallbackEmoji: '📦',
                )
              else
                const SizedBox.shrink(),
              if (hasMrpDiscount)
                Flexible(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F4EA),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      'SAVE ₹$savingsStr',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 9.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF137333),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
        ],

        // Product Name (2 lines)
        SizedBox(
          height: 42,
          child: Text(
            product.name,
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              height: 1.25,
            ),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(height: 2),

        // Unit & Stock (matches test string "Unit: 1 kg • Stock: 50")
        Text(
          _isOutOfStock
              ? 'Unit: ${product.unit} • Out of stock'
              : (_isExpired
                  ? 'Unit: ${product.unit} • Expired'
                  : 'Unit: ${product.unit} • Stock: ${product.formattedStockQuantity}'),
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 10.5,
            color: _isOutOfStock || _isExpired
                ? AppColors.statusOverdueText
                : (product.isLowStockWarning || _isExpiringSoon
                    ? AppColors.statusPendingText
                    : const Color(0xFF64748B)),
            fontWeight: _isOutOfStock ||
                    _isExpired ||
                    product.isLowStockWarning ||
                    _isExpiringSoon
                ? FontWeight.w600
                : FontWeight.w400,
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        const SizedBox(height: 8),

        // Price & MRP
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 4,
          children: [
            Text(
              '₹ $priceStr',
              style: AppTextStyles.billAmount.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),
            if (hasMrpDiscount)
              Text(
                '₹$mrpStr',
                style: const TextStyle(
                  fontSize: 11,
                  color: Color(0xFF94A3B8),
                  decoration: TextDecoration.lineThrough,
                ),
              ),
          ],
        ),
        const SizedBox(height: 10),

        // Stepper: Full-width + ADD button
        _buildGridQuantityStepper(context),
      ],
    );
  }

  Widget _buildGridQuantityStepper(BuildContext context) {
    if (_effectiveMilli == 0) {
      if (_isOutOfStock) {
        return Container(
          height: 34,
          width: double.infinity,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.statusOverdueBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: const Text(
            'Out of stock',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: AppColors.statusOverdueText,
            ),
          ),
        );
      }

      return Container(
        height: 34,
        width: double.infinity,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: const Color(0xFF0F3E99),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F3E99).withValues(alpha: 0.08),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            SizedBox(
              width: 26,
              height: 34,
              child: IconButton(
                padding: EdgeInsets.zero,
                iconSize: 14,
                onPressed: null,
                icon: const Icon(Icons.remove),
                color: Colors.transparent,
                disabledColor: Colors.transparent,
                tooltip: 'Decrease ${product.name}',
              ),
            ),
            Expanded(
              child: GestureDetector(
                onTap: onIncrement,
                onLongPress: onTapQuantity,
                behavior: HitTestBehavior.opaque,
                child: const Center(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Text(
                        'ADD',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F3E99),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            SizedBox(
              width: 26,
              height: 34,
              child: IconButton(
                padding: EdgeInsets.zero,
                iconSize: 16,
                onPressed: onIncrement,
                icon: const Icon(Icons.add),
                color: const Color(0xFF0F3E99),
                tooltip: 'Increase ${product.name}',
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      height: 34,
      width: double.infinity,
      decoration: BoxDecoration(
        color: const Color(0xFF0F3E99),
        borderRadius: BorderRadius.circular(8),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0F3E99).withValues(alpha: 0.25),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          SizedBox(
            width: 28,
            height: 34,
            child: IconButton(
              padding: EdgeInsets.zero,
              iconSize: 16,
              onPressed: onDecrement,
              icon: const Icon(Icons.remove),
              color: Colors.white,
              tooltip: 'Decrease ${product.name}',
            ),
          ),
          Expanded(
            child: InkWell(
              onTap: onTapQuantity,
              borderRadius: BorderRadius.circular(4),
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4),
                    child: Text(
                      QuantityFormatter.formatMilli(_effectiveMilli),
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: 28,
            height: 34,
            child: IconButton(
              padding: EdgeInsets.zero,
              iconSize: 16,
              onPressed: onIncrement,
              icon: const Icon(Icons.add),
              color: _canIncrement
                  ? Colors.white
                  : Colors.white.withValues(alpha: 0.45),
              tooltip: 'Increase ${product.name}',
            ),
          ),
        ],
      ),
    );
  }
}