import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import '../../domain/entities/product_item.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../widgets/edit_product_bottom_bar.dart';
import '../widgets/edit_product_text_field.dart';

/// Dedicated Edit Product page matching the Figma design screenshot.
class EditProductPage extends StatefulWidget {
  final ProductItem product;

  const EditProductPage({
    super.key,
    required this.product,
  });

  @override
  State<EditProductPage> createState() => _EditProductPageState();
}

class _EditProductPageState extends State<EditProductPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _priceController;
  late final TextEditingController _unitController;
  late final TextEditingController _stockController;
  late final TextEditingController _categoryController;
  late final TextEditingController _gstController;

  bool _isSaving = false;
  late String _initialName;
  late String _initialPrice;
  late String _initialUnit;
  late String _initialStock;
  late String _initialCategory;
  late String _initialGst;

  late String _heroPriceDisplay;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    final p = widget.product;
    _initialName = p.name;
    _initialPrice = p.price.toStringAsFixed(2);
    _initialUnit = p.unit.isNotEmpty
        ? '${p.unit[0].toUpperCase()}${p.unit.substring(1)}'
        : '';
    _initialStock = p.stockQuantity.toString();
    _initialCategory = p.category;
    _initialGst = p.gstRate.toStringAsFixed(
      p.gstRate.truncateToDouble() == p.gstRate ? 0 : 1,
    );

    _nameController = TextEditingController(text: _initialName);
    _priceController = TextEditingController(text: _initialPrice);
    _unitController = TextEditingController(text: _initialUnit);
    _stockController = TextEditingController(text: _initialStock);
    _categoryController = TextEditingController(text: _initialCategory);
    _gstController = TextEditingController(text: _initialGst);

    for (final c in [
      _nameController,
      _priceController,
      _unitController,
      _stockController,
      _categoryController,
      _gstController,
    ]) {
      c.addListener(_onFieldChanged);
    }

    _heroPriceDisplay = _formatHeroPrice(p.price);
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    final currentPriceClean = _priceController.text.replaceAll('₹', '').trim();
    final currentGstClean = _gstController.text.replaceAll('%', '').trim();
    final initialPriceClean = _initialPrice.replaceAll('₹', '').trim();
    final initialGstClean = _initialGst.replaceAll('%', '').trim();

    return _nameController.text.trim() != _initialName.trim() ||
        currentPriceClean != initialPriceClean ||
        _unitController.text.trim() != _initialUnit.trim() ||
        _stockController.text.trim() != _initialStock.trim() ||
        _categoryController.text.trim() != _initialCategory.trim() ||
        currentGstClean != initialGstClean;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _priceController.dispose();
    _unitController.dispose();
    _stockController.dispose();
    _categoryController.dispose();
    _gstController.dispose();
    super.dispose();
  }

  String _formatHeroPrice(double price) {
    if (price.truncateToDouble() == price) {
      return '₹${price.toInt()}';
    } else {
      return '₹${price.toStringAsFixed(2)}';
    }
  }

  void _onPriceChanged(String value) {
    final clean = value.replaceAll('₹', '').trim();
    final parsed = double.tryParse(clean);
    setState(() {
      if (parsed != null) {
        _heroPriceDisplay = _formatHeroPrice(parsed);
      } else if (clean.isNotEmpty) {
        _heroPriceDisplay = '₹$clean';
      } else {
        _heroPriceDisplay = '₹0';
      }
      if (_errorMessage != null) _errorMessage = null;
    });
  }

  void _onSaveProduct() {
    final name = _nameController.text.trim();
    final priceText = _priceController.text.replaceAll('₹', '').trim();
    final price = double.tryParse(priceText);
    final unit = _unitController.text.trim();
    final stockText = _stockController.text.trim();
    final stock = int.tryParse(stockText);
    final category = _categoryController.text.trim();
    final gstText = _gstController.text.replaceAll('%', '').trim();
    final gstRate = double.tryParse(gstText) ?? 18.0;

    if (name.isEmpty) {
      setState(() => _errorMessage = 'Please enter product name');
      return;
    }

    if (price == null || price < 0) {
      setState(() => _errorMessage = 'Please enter a valid selling price');
      return;
    }

    if (stock == null || stock < 0) {
      setState(() => _errorMessage = 'Please enter a valid stock quantity');
      return;
    }

    _isSaving = true;
    _initialName = name;
    _initialPrice = price.toStringAsFixed(2);
    _initialUnit = unit;
    _initialStock = stock.toString();
    _initialCategory = category;
    _initialGst = gstRate.toString();

    final updated = widget.product.copyWith(
      name: name,
      price: price,
      unit: unit.isNotEmpty ? unit.toLowerCase() : widget.product.unit,
      stockQuantity: stock,
      category: category.isNotEmpty ? category : widget.product.category,
      gstRate: gstRate,
    );

    context.read<ProductsBloc>().add(UpdateProductEvent(updated));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _isSaving) return;
        final discard = await UnsavedChangesDialog.show(context);
        if (discard && context.mounted) {
          _isSaving = true;
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        body: SafeArea(
          child: ResponsiveLayout(
            mobile: (ctx) => _buildMobileView(ctx),
            tablet: (ctx) => _buildTabletDesktopView(ctx, isDesktop: false),
            desktop: (ctx) => _buildTabletDesktopView(ctx, isDesktop: true),
          ),
        ),
        bottomNavigationBar: EditProductBottomBar(
          isSaveEnabled: _hasChanges,
          onCancel: () async {
            if (_hasChanges) {
              final discard = await UnsavedChangesDialog.show(context);
              if (!discard) return;
            }
            if (context.mounted) {
              Navigator.of(context).pop();
            }
          },
          onSave: _onSaveProduct,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(
            Icons.chevron_left,
            size: 28,
            color: AppColors.textPrimary,
          ),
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
                'Edit Product',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Update your catalogue',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: Color(0xFFE2E8F0),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            'AV',
            style: AppTextStyles.navLabel.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontSize: 14,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildHeroPrice() {
    return Text(
      _heroPriceDisplay,
      style: AppTextStyles.storeTitle.copyWith(
        fontSize: 38,
        fontWeight: FontWeight.w900,
        color: AppColors.textPrimary,
        letterSpacing: -1.0,
      ),
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFF87171)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 18, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 1. Product Name
        EditProductTextField(
          label: 'Product name',
          placeholder: 'A4 Copier Paper',
          controller: _nameController,
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
        ),
        const SizedBox(height: 18),

        // 2. Selling Price (before GST)
        EditProductTextField(
          label: 'Selling price (before GST)',
          placeholder: '400.00',
          prefixText: '₹',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          controller: _priceController,
          onChanged: _onPriceChanged,
        ),
        const SizedBox(height: 18),

        // 3. Unit
        EditProductTextField(
          label: 'Unit',
          placeholder: 'Pack',
          controller: _unitController,
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
        ),
        const SizedBox(height: 18),

        // 4. Stock quantity
        EditProductTextField(
          label: 'Stock quantity',
          placeholder: '42',
          keyboardType: TextInputType.number,
          controller: _stockController,
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
        ),
        const SizedBox(height: 18),

        // 5. Category
        EditProductTextField(
          label: 'Category',
          placeholder: 'Paper',
          controller: _categoryController,
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
        ),
        const SizedBox(height: 18),

        // 6. GST rate
        EditProductTextField(
          label: 'GST rate',
          placeholder: '18',
          suffixText: '%',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          controller: _gstController,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onSaveProduct(),
          onChanged: (_) {
            if (_errorMessage != null) setState(() => _errorMessage = null);
          },
        ),
      ],
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          _buildHeader(context),
          const SizedBox(height: 24),
          _buildHeroPrice(),
          const SizedBox(height: 24),
          _buildFormFields(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildTabletDesktopView(BuildContext context, {required bool isDesktop}) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 680 : 560,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppDimensions.borderRadiusLarge,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeader(context),
                const SizedBox(height: 20),
                _buildHeroPrice(),
                const SizedBox(height: 24),
                _buildFormFields(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
