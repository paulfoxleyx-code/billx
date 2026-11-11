import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../domain/entities/product_item.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../../../quick_bill/presentation/bloc/quick_bill_bloc.dart';
import '../../../quick_bill/presentation/bloc/quick_bill_event.dart';

class DeleteProductPage extends StatelessWidget {
  final ProductItem product;

  const DeleteProductPage({
    super.key,
    required this.product,
  });

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;
    final itemType = product.isService ? 'Service' : 'Product';

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Delete $itemType',
              subtitle: 'Confirm catalogue removal',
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
    final itemType = product.isService ? 'Service' : 'Product';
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
          Text('Delete ${product.name}?', style: AppTextStyles.cardTitle.copyWith(fontSize: 17, fontWeight: FontWeight.w700)),
          const SizedBox(height: 20),
          Text(
            'This ${itemType.toLowerCase()} will no longer appear when adding new bill items. Existing invoices keep their original item details.',
            style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400, height: 1.45),
          ),
          const SizedBox(height: 24),
          if (product.isService)
            _detailRow('Category', product.category)
          else
            _detailRow('Current stock', '${product.stockQuantity} ${product.unit.toLowerCase() == 'pack' ? 'packs' : product.unit}'),
          const SizedBox(height: 10),
          _buildNotice(),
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
    final itemType = product.isService ? 'Service' : 'Product';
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
              Text('Delete $itemType', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Confirm catalogue change', style: AppTextStyles.greetingSubtitle),
            ],
          ),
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
    final itemType = product.isService ? 'service' : 'product';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: AppColors.searchBarBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text('You can cancel and keep this $itemType in your catalogue.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final itemType = product.isService ? 'Service' : 'Product';
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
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
                child: Text('Keep $itemType', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: () {
                  context.read<ProductsBloc>().add(DeleteProductEvent(product.id));
                  try {
                    context.read<QuickBillBloc>().add(ChangeProductQuantityEvent(
                      productId: product.id,
                      quantity: 0,
                      productName: product.name,
                      unitPrice: product.price,
                      isService: product.isService,
                    ));
                  } catch (_) {}
                  Navigator.of(context).pop();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
                ),
                child: Text('Delete $itemType', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
