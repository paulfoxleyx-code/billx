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
import 'stock_updated_page.dart';

class AdjustStockPage extends StatefulWidget {
  final ProductItem product;

  const AdjustStockPage({
    super.key,
    required this.product,
  });

  @override
  State<AdjustStockPage> createState() => _AdjustStockPageState();
}

class _AdjustStockPageState extends State<AdjustStockPage> {
  late final TextEditingController _typeController;
  late final TextEditingController _quantityController;
  late final TextEditingController _reasonController;
  late final TextEditingController _referenceController;

  @override
  void initState() {
    super.initState();
    _typeController = TextEditingController();
    _quantityController = TextEditingController();
    _reasonController = TextEditingController();
    _referenceController = TextEditingController();
    _quantityController.addListener(_refresh);
  }

  @override
  void dispose() {
    _typeController.dispose();
    _quantityController.dispose();
    _reasonController.dispose();
    _referenceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Adjust Stock',
              subtitle: widget.product.name,
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(isDesktop: false, isMobile: true),
          tablet: (context) => _buildContent(isDesktop: false, isMobile: false),
          desktop: (context) => _buildContent(isDesktop: true, isMobile: false),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent({required bool isDesktop, required bool isMobile}) {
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
            _buildHeader(),
            const SizedBox(height: 28),
          ],
          Text('${widget.product.stockQuantity}', style: AppTextStyles.salesHeroAmount.copyWith(color: Colors.black, fontSize: 38, letterSpacing: -1.0)),
          const SizedBox(height: 2),
          Text('Packs currently in stock', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
          const SizedBox(height: 22),
          _fieldLabel('Adjustment type'),
          _field(_typeController, hintText: 'Add stock', readOnly: true),
          _fieldLabel('Quantity'),
          _field(_quantityController, hintText: 'Enter quantity'),
          _fieldLabel('Reason'),
          _field(_reasonController, hintText: 'e.g. New stock, damaged, return'),
          _fieldLabel('Reference / note'),
          _field(
            _referenceController,
            hintText: 'Optional supplier delivery or reference',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _saveAdjustment(),
          ),
          _summaryRow('Stock after adjustment', '$_stockAfterAdjustment packs'),
          const SizedBox(height: 8),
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

  Widget _buildHeader() {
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
              Text('Adjust Stock', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text(widget.product.name, style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
    );
  }

  Widget _field(
    TextEditingController controller, {
    String? hintText,
    bool readOnly = false,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        canRequestFocus: !readOnly,
        mouseCursor: readOnly ? SystemMouseCursors.basic : null,
        textInputAction: textInputAction ?? (readOnly ? null : TextInputAction.next),
        onSubmitted: onSubmitted ?? (readOnly ? null : (_) => FocusScope.of(context).nextFocus()),
        keyboardType: const TextInputType.numberWithOptions(decimal: false),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.cardSubtitle,
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          focusedBorder: !readOnly
              ? OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                  borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                )
              : OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          disabledBorder: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        ),
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
      ),
    );
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400))),
          Text(value, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text('Stock adjustments are kept in the product activity history.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
    );
  }

  void _saveAdjustment() {
    final updatedProduct = widget.product.copyWith(
      stockQuantity: _stockAfterAdjustment,
    );
    context.read<ProductsBloc>().add(
      UpdateProductEvent(updatedProduct),
    );
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => StockUpdatedPage(
          product: updatedProduct,
          productName: updatedProduct.name,
          availableStock: _stockAfterAdjustment,
          previousStock: widget.product.stockQuantity,
          stockAdded: int.tryParse(_quantityController.text) ?? 0,
          reason: _reasonController.text,
          date: '17 Sep 2026',
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _saveAdjustment,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
          ),
          child: Text('Save Stock', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white, fontSize: 16)),
        ),
      ),
    );
  }

  int get _stockAfterAdjustment => widget.product.stockQuantity + (int.tryParse(_quantityController.text) ?? 0);

  void _refresh() => setState(() {});
}
