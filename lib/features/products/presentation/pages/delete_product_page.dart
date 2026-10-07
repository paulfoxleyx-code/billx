import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../domain/entities/product_item.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';

class DeleteProductPage extends StatelessWidget {
  final ProductItem product;

  const DeleteProductPage({
    super.key,
    required this.product,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(context, isDesktop: false),
          tablet: (context) => _buildContent(context, isDesktop: false),
          desktop: (context) => _buildContent(context, isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent(BuildContext context, {required bool isDesktop}) {
    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildHeader(context),
          const SizedBox(height: 28),
          Text('Delete ${product.name}?', style: AppTextStyles.cardTitle.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          Text(
            'This product will no longer appear when adding new bill items. Existing invoices keep their original item details.',
            style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400, height: 1.45),
          ),
          const SizedBox(height: 24),
          _detailRow('Current stock', '${product.stockQuantity} packs'),
          const SizedBox(height: 10),
          _buildNotice(),
        ],
      ),
    );

    if (isDesktop) {
      return Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 680), child: content));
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
              Text('Delete Product', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Confirm catalogue change', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(color: AppColors.avatarBg, shape: BoxShape.circle),
          alignment: Alignment.center,
          child: Text('AV', style: AppTextStyles.avatarText),
        ),
      ],
    );
  }

  Widget _detailRow(String label, String value) {
    return Row(
      children: [
        Expanded(child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400))),
        Text(value, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
      ],
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: AppColors.searchBarBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text('You can cancel and keep this product in your catalogue.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Keep Product', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  context.read<ProductsBloc>().add(DeleteProductEvent(product.id));
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlueLight,
                  foregroundColor: AppColors.primaryBlueDark,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Delete Product', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlueDark)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
