import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../domain/entities/product_item.dart';
import 'adjust_stock_page.dart';
import 'edit_product_page.dart';

class ProductDetailsPage extends StatelessWidget {
  final ProductItem product;

  const ProductDetailsPage({super.key, required this.product});

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Product Details',
              subtitle: product.name,
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false, isMobile: true),
          tablet: (context) => _buildContent(context, isDesktop: false, isMobile: false),
          desktop: (context) => _buildContent(context, isDesktop: true, isMobile: false),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop, required bool isMobile}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 32 : 20,
        isMobile ? 18 : 24,
        isDesktop ? 32 : 20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            _buildHeader(context),
            const SizedBox(height: 28),
          ],
          Text(
            '₹${product.price.toInt()}',
            style: AppTextStyles.salesHeroAmount.copyWith(
              color: Colors.black,
              fontSize: 38,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            'Selling price / ${_unitLabel(product.unit)} · Before GST',
            style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 20),
          Text(
            product.name,
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 17,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 16),
          _detailRow('Category', product.category),
          _detailRow('Available stock', '${product.stockQuantity} packs'),
          _detailRow('GST rate', '${_number(product.gstRate)}%'),
          _detailRow('SKU', 'PAPER-A4-001'),
          const SizedBox(height: 8),
          Text(
            'Stock activity',
            style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
          ),
          const SizedBox(height: 16),
          _activityRow('Stock added', '16 Sep · Purchase replenishment', '+50'),
          _activityRow('Invoice #046', '16 Sep · Sold', '-3'),
          _activityRow('Invoice #048', '17 Sep · Sold', '-5'),
        ],
      ),
    );

    if (!isMobile) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
          child: content,
        ),
      );
    }
    return content;
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Product Details',
                style: AppTextStyles.storeTitle.copyWith(fontSize: 26),
              ),
              const SizedBox(height: 2),
              Text(product.name, style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: AppTextStyles.cardTitle.copyWith(
                fontWeight: FontWeight.w400,
              ),
            ),
          ),
          Text(
            value,
            style: AppTextStyles.cardTitle.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _activityRow(String title, String subtitle, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 0),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
                ),
              ],
            ),
          ),
          Text(
            amount,
            style: AppTextStyles.cardTitle.copyWith(
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AdjustStockPage(product: product),
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(
                    color: AppColors.primaryBlue,
                    width: 1.5,
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                  ),
                ),
                child: Text(
                  'Adjust Stock',
                  style: AppTextStyles.actionButtonText.copyWith(
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => EditProductPage(product: product),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueLight,
                  foregroundColor: AppColors.primaryBlueDark,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                  ),
                ),
                child: Text(
                  'Edit Product',
                  style: AppTextStyles.actionButtonText.copyWith(
                    color: AppColors.primaryBlueDark,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _unitLabel(String unit) => unit.isEmpty ? 'unit' : unit;

  String _number(double value) => value.truncateToDouble() == value
      ? value.toInt().toString()
      : value.toString();
}
