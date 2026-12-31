import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/category_visual_widget.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/utils/inventory_capabilities_helper.dart';
import '../../../products/domain/entities/product_item.dart';
import '../../../products/presentation/bloc/products_bloc.dart';
import '../../../products/presentation/bloc/products_event.dart';
import '../../../products/presentation/bloc/products_state.dart';
import '../../../products/presentation/pages/add_product_page.dart';
import '../../domain/entities/quick_bill_category.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../../domain/services/catalog_category_matcher.dart';
import '../bloc/quick_bill_bloc.dart';
import '../bloc/quick_bill_event.dart';
import '../bloc/quick_bill_state.dart';
import '../widgets/decimal_quantity_dialog.dart';
import '../widgets/quick_bill_cart_bar.dart';

/// Category Product Browser Page:
/// Dedicated category product browser with:
/// - Left-hand vertical subcategory navigation rail
/// - Right-hand 2-column product grid with weight selector pills, prices, MRP, discounts
/// - Interactive ADD / Quantity stepper synced to QuickBillBloc
/// - Floating sticky Quick Bill Cart Bar at the bottom
class CategoryProductsPage extends StatefulWidget {
  final QuickBillCategoryItem category;
  final BusinessType? businessType;
  final bool isCustomCategory;
  final List<QuickBillCategoryItem>? allCategoryCards;

  const CategoryProductsPage({
    super.key,
    required this.category,
    this.businessType,
    this.isCustomCategory = false,
    this.allCategoryCards,
  });

  @override
  State<CategoryProductsPage> createState() => _CategoryProductsPageState();
}

class _CategoryProductsPageState extends State<CategoryProductsPage> {
  late String _selectedSubCategory;
  final TextEditingController _searchController = TextEditingController();
  bool _isSearching = false;

  bool get _isServices {
    if (widget.businessType != null) {
      return widget.businessType == BusinessType.services;
    }
    try {
      final accState = context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        return accState.preferences.businessType == BusinessType.services;
      }
    } catch (_) {}
    return false;
  }

  BusinessType get _effectiveBusinessType {
    if (widget.businessType != null) {
      return widget.businessType!;
    }
    try {
      final accState = context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        return accState.preferences.businessType;
      }
    } catch (_) {}
    return BusinessType.vendor;
  }

  @override
  void initState() {
    super.initState();
    final hasAll = widget.category.subCategories
        .any((s) => s.toLowerCase().trim() == 'all');
    if (hasAll) {
      _selectedSubCategory = 'All';
    } else {
      _selectedSubCategory = widget.category.subCategories.isNotEmpty
          ? widget.category.subCategories.first
          : 'All';
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _currentMilli(String productId, QuickBillDraft? draft) {
    if (draft == null) return 0;
    final matches = draft.products.where((p) => p.id == productId);
    return matches.isEmpty ? 0 : matches.first.effectiveQuantityMilli;
  }

  void _updateQuantityMilli(
    BuildContext context,
    ProductItem product,
    int newQuantityMilli,
  ) {
    final sanitizedMilli = newQuantityMilli < 0 ? 0 : newQuantityMilli;
    if (!product.isService && sanitizedMilli > product.effectiveStockMilli) {
      final messenger = ScaffoldMessenger.of(context);
      messenger.hideCurrentSnackBar();
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            product.effectiveStockMilli <= 0
                ? '${product.name} is out of stock.'
                : 'Only ${product.formattedStockQuantity} ${product.unit} of ${product.name} in stock.',
          ),
          backgroundColor: AppColors.statusOverdueText,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }
    context.read<QuickBillBloc>().add(
      ChangeProductQuantityEvent(
        productId: product.id,
        quantity: QuantityFormatter.toLegacyInt(
          sanitizedMilli,
          minimumOneIfPositive: true,
        ),
        quantityMilli: sanitizedMilli,
        productName: product.name,
        unitPrice: product.price,
        isService: product.isService,
        durationMinutes: product.durationMinutes,
        unit: product.unit,
      ),
    );
  }

  Future<void> _promptDecimalQuantity(
    BuildContext context,
    ProductItem product,
    int currentMilli,
  ) async {
    final enteredMilli = await showDecimalQuantityDialog(
      context,
      itemName: product.name,
      unit: product.unit,
      currentMilli: currentMilli,
      maxAvailableMilli: product.isService ? null : product.effectiveStockMilli,
      allowFractional: true,
    );
    if (enteredMilli == null || !mounted || !context.mounted) return;
    _updateQuantityMilli(context, product, enteredMilli);
  }

  List<ProductItem> _filterProducts(List<ProductItem> source) {
    return source.where((p) {
      // Subcategory match
      final matchSub =
          _selectedSubCategory == 'All' ||
          (p.subCategory != null &&
              p.subCategory!.toLowerCase().contains(
                _selectedSubCategory.toLowerCase(),
              )) ||
          p.name.toLowerCase().contains(_selectedSubCategory.toLowerCase());

      // Query match
      final query = _searchController.text.toLowerCase().trim();
      final matchQuery =
          query.isEmpty ||
          p.name.toLowerCase().contains(query) ||
          (p.description != null &&
              p.description!.toLowerCase().contains(query));

      return matchSub && matchQuery;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: _buildAppBar(context),
      body: BlocBuilder<ProductsBloc, ProductsState>(
        builder: (context, productsState) {
          List<ProductItem> allAvailable = [];
          if (productsState is ProductsLoadedState) {
            allAvailable = productsState.allProducts;
          }

          // Filter by category (supports exact tile names, filterKeys, subcategories, & Excel synonyms)
          List<ProductItem> categoryProducts = allAvailable.where((p) {
            return CatalogCategoryMatcher.matchesCategoryCard(
              product: p,
              category: widget.category,
              allCategoryCards: widget.allCategoryCards,
            );
          }).toList();

          final displayedProducts = _filterProducts(categoryProducts);

          return BlocBuilder<QuickBillBloc, QuickBillState>(
            builder: (context, billState) {
              final draft = billState is QuickBillLoadedState
                  ? billState.draft
                  : null;

              return Column(
                children: [
                  // Main Split Area: Left Rail + Right 2-Col Grid
                  Expanded(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Left Subcategory Vertical Navigation Rail (Image 2)
                        _buildSubcategoryRail(),

                        // Vertical Divider Line
                        const VerticalDivider(
                          width: 1,
                          thickness: 1,
                          color: Color(0xFFF1F5F9),
                        ),

                        // Right 2-Column Product Grid
                        Expanded(
                          child: displayedProducts.isEmpty
                              ? _buildEmptyState()
                              : _buildProductGrid(displayedProducts, draft),
                        ),
                      ],
                    ),
                  ),

                  // Floating / Sticky Quick Bill Cart Bar
                  const QuickBillCartBar(),
                ],
              );
            },
          );
        },
      ),
    );
  }

  PreferredSizeWidget _buildAppBar(BuildContext context) {
    return AppBar(
      backgroundColor: Colors.white,
      elevation: 0,
      scrolledUnderElevation: 0.5,
      leading: IconButton(
        icon: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Color(0xFF1E293B),
          size: 20,
        ),
        tooltip: 'Back',
        onPressed: () => Navigator.of(context).pop(),
      ),
      title: _isSearching
          ? TextField(
              controller: _searchController,
              autofocus: true,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => setState(() {}),
              style: const TextStyle(fontSize: 15, color: Color(0xFF1E293B)),
              decoration: const InputDecoration(
                hintText: 'Search in this category...',
                border: InputBorder.none,
                hintStyle: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
              ),
              onChanged: (_) => setState(() {}),
            )
          : Text(
              widget.category.title,
              style: const TextStyle(
                color: Color(0xFF0F172A),
                fontSize: 18,
                fontWeight: FontWeight.w700,
              ),
            ),
      actions: [
        IconButton(
          icon: const Icon(
            Icons.add_circle_outline_rounded,
            color: Color(0xFF0F3E99),
            size: 24,
          ),
          tooltip: _isServices ? 'Add Service' : 'Add Product',
          onPressed: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => AddProductPage(
                  category: widget.category.title,
                  businessType: _effectiveBusinessType,
                  isCustomCategory: widget.isCustomCategory,
                ),
              ),
            );
          },
        ),
        IconButton(
          icon: Icon(
            _isSearching ? Icons.close : Icons.search_rounded,
            color: const Color(0xFF475569),
            size: 22,
          ),
          tooltip: _isSearching ? 'Close search' : 'Search',
          onPressed: () {
            setState(() {
              if (_isSearching) {
                _searchController.clear();
              }
              _isSearching = !_isSearching;
            });
          },
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  /// Left vertical subcategory navigation rail (Image 2)
  Widget _buildSubcategoryRail() {
    final subcategories = widget.category.subCategories;
    return Container(
      width: 86,
      color: const Color(0xFFFAFAFA),
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 8),
        itemCount: subcategories.length,
        itemBuilder: (context, index) {
          final subCat = subcategories[index];
          final isSelected = subCat == _selectedSubCategory;
          final subImage = widget.category.subCategoryImageFor(subCat);
          final hasSubVisual = CategoryVisualWidget.hasVisual(subImage);

          return InkWell(
            onTap: () => setState(() => _selectedSubCategory = subCat),
            child: Container(
              margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                border: isSelected
                    ? Border.all(color: AppColors.primaryBlue, width: 1.5)
                    : null,
                boxShadow: isSelected
                    ? [
                        BoxShadow(
                          color: AppColors.primaryBlue.withValues(alpha: 0.08),
                          blurRadius: 6,
                          offset: const Offset(0, 2),
                        ),
                      ]
                    : null,
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (hasSubVisual) ...[
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: isSelected
                            ? widget.category.backgroundColor
                            : const Color(0xFFF1F5F9),
                        shape: BoxShape.circle,
                      ),
                      child: Center(
                        child: CategoryVisualWidget(
                          imageSource: subImage,
                          size: 28,
                          emojiSize: 18,
                          borderRadius: 14,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                  ],

                  // Label
                  Text(
                    subCat,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: isSelected
                          ? FontWeight.w700
                          : FontWeight.w500,
                      color: isSelected
                          ? AppColors.primaryBlue
                          : const Color(0xFF64748B),
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  /// Right adaptive product grid supporting mobile (2-col) and landscape/tablets (4-6 cols)
  Widget _buildProductGrid(List<ProductItem> products, QuickBillDraft? draft) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        // Responsive column calculation for product cards:
        // Narrow phone (width < 380): 2 columns
        // Small tablet / phone landscape (380-600): 3 columns
        // Tablet portrait / medium landscape (600-850): 4 columns
        // Tablet landscape (850-1100): 5 columns
        // Wide tablet landscape / desktop (> 1100): 6 columns
        final crossAxisCount = (width / 190).floor().clamp(2, 6);

        return GridView.builder(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 80),
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: crossAxisCount,
            mainAxisExtent: 255,
            crossAxisSpacing: 8,
            mainAxisSpacing: 8,
          ),
          itemCount: products.length,
          itemBuilder: (context, index) {
            final product = products[index];
            final qtyMilli = _currentMilli(product.id, draft);
            return _buildProductCard(context, product, qtyMilli);
          },
        );
      },
    );
  }

  Widget _buildProductCard(
    BuildContext context,
    ProductItem product,
    int quantityMilli,
  ) {
    final hasMrp = product.mrp != null && product.mrp! > product.price;
    final discountPercent = hasMrp
        ? (((product.mrp! - product.price) / product.mrp!) * 100).round()
        : 0;

    final hasFileImg = product.imagePath != null && File(product.imagePath!).existsSync();
    final visual = (product.iconEmoji != null && product.iconEmoji!.trim().isNotEmpty)
        ? product.iconEmoji!.trim()
        : (widget.isCustomCategory
            ? ''
            : widget.category.subCategoryImageFor(product.subCategory ?? 'All'));
    final showVisualHeader =
        hasFileImg || CategoryVisualWidget.hasVisual(visual) || !widget.isCustomCategory;

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Image / Emoji Display Box (omitted for custom categories without images)
          if (showVisualHeader)
            Container(
              height: 80,
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Color(0xFFF8FAFC),
                borderRadius: BorderRadius.vertical(top: Radius.circular(13)),
              ),
              child: Stack(
                children: [
                  Center(
                    child: hasFileImg
                        ? ClipRRect(
                            borderRadius: const BorderRadius.vertical(
                              top: Radius.circular(13),
                            ),
                            child: Image.file(
                              File(product.imagePath!),
                              width: double.infinity,
                              height: 80,
                              fit: BoxFit.cover,
                            ),
                          )
                        : CategoryVisualWidget(
                            imageSource: visual,
                            size: 64,
                            emojiSize: 36,
                            borderRadius: 10,
                          ),
                  ),
                  // Veg Indicator (for vendor/food products only, not services)
                  if (!_isServices && !product.isService)
                    Positioned(
                      top: 8,
                      left: 8,
                      child: Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          border: Border.all(color: const Color(0xFF16A34A)),
                          borderRadius: BorderRadius.circular(3),
                          color: Colors.white,
                        ),
                        child: Center(
                          child: Container(
                            width: 6,
                            height: 6,
                            decoration: const BoxDecoration(
                              color: Color(0xFF16A34A),
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                      ),
                    ),
                  // Discount Badge
                  if (discountPercent > 0)
                    Positioned(
                      top: 8,
                      right: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          '$discountPercent% OFF',
                          style: const TextStyle(
                            color: Color(0xFF15803D),
                            fontSize: 9.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),

          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Weight Unit Pill (e.g. 250 g, 500 g)
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1F5F9),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          product.unit,
                          style: const TextStyle(
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                            color: Color(0xFF475569),
                          ),
                        ),
                      ),
                      const SizedBox(height: 5),

                      // Pricing Row (Price + Strikethrough MRP)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.baseline,
                        textBaseline: TextBaseline.alphabetic,
                        children: [
                          Text(
                            '₹${product.price.toStringAsFixed(0)}',
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF0F172A),
                            ),
                          ),
                          if (hasMrp) ...[
                            const SizedBox(width: 5),
                            Text(
                              '₹${product.mrp!.toStringAsFixed(0)}',
                              style: const TextStyle(
                                fontSize: 11,
                                decoration: TextDecoration.lineThrough,
                                color: Color(0xFF94A3B8),
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 3),

                      // Product Name
                      Text(
                        product.name,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 3),

                      // Stock status label
                      if (!product.isService)
                        Text(
                          product.effectiveStockMilli <= 0
                              ? 'Out of stock'
                              : (product.isLowStockWarning
                                  ? 'Low stock · ${product.formattedStockQuantity} left'
                                  : 'In Stock · ${product.formattedStockQuantity}'),
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w600,
                            color: product.effectiveStockMilli <= 0
                                ? AppColors.statusOverdueText
                                : (product.isLowStockWarning
                                    ? AppColors.statusPendingText
                                    : const Color(0xFF64748B)),
                          ),
                        )
                      else
                        const Text(
                          'Service · Available',
                          style: TextStyle(
                            fontSize: 9.5,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF64748B),
                          ),
                        ),
                    ],
                  ),

                  // Interactive ADD / Stepper Button (Image 2)
                  _buildAddButton(context, product, quantityMilli),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAddButton(
    BuildContext context,
    ProductItem product,
    int quantityMilli,
  ) {
    final caps = resolveInventoryCapabilities(
      context,
      fallbackBusinessType: widget.businessType,
      isServiceItem: product.isService,
    );
    final isOutOfStock =
        !product.isService && product.effectiveStockMilli <= 0;
    final canIncrement =
        product.isService || quantityMilli < product.effectiveStockMilli;

    if (quantityMilli <= 0) {
      if (isOutOfStock) {
        return Container(
          width: double.infinity,
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.statusOverdueBg,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFFFECACA)),
          ),
          child: const Text(
            'Out of stock',
            style: TextStyle(
              color: AppColors.statusOverdueText,
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        );
      }

      return SizedBox(
        width: double.infinity,
        height: 32,
        child: OutlinedButton(
          onPressed: () => _updateQuantityMilli(
            context,
            product,
            QuantityFormatter.scale,
          ),
          onLongPress: caps.allowFractionalQuantities && !product.isService
              ? () => _promptDecimalQuantity(context, product, 0)
              : null,
          style: OutlinedButton.styleFrom(
            side: const BorderSide(color: Color(0xFF0052CC), width: 1.2),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(8),
            ),
            padding: EdgeInsets.zero,
            backgroundColor: const Color(0xFFF0F5FF),
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                'ADD',
                style: TextStyle(
                  color: Color(0xFF0052CC),
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(width: 4),
              Icon(Icons.add, size: 14, color: Color(0xFF0052CC)),
            ],
          ),
        ),
      );
    }

    return Container(
      width: double.infinity,
      height: 32,
      decoration: BoxDecoration(
        color: AppColors.primaryBlue,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          InkWell(
            onTap: () => _updateQuantityMilli(
              context,
              product,
              quantityMilli <= QuantityFormatter.scale
                  ? 0
                  : quantityMilli - QuantityFormatter.scale,
            ),
            borderRadius: BorderRadius.circular(8),
            child: const SizedBox(
              width: 32,
              height: 32,
              child: Icon(Icons.remove, size: 15, color: Colors.white),
            ),
          ),
          InkWell(
            onTap: caps.allowFractionalQuantities && !product.isService
                ? () => _promptDecimalQuantity(context, product, quantityMilli)
                : null,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                QuantityFormatter.formatMilli(quantityMilli),
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w800,
                  fontSize: 13,
                ),
              ),
            ),
          ),
          InkWell(
            onTap: () => _updateQuantityMilli(
              context,
              product,
              quantityMilli + QuantityFormatter.scale,
            ),
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 32,
              height: 32,
              child: Icon(
                Icons.add,
                size: 15,
                color: canIncrement
                    ? Colors.white
                    : Colors.white.withValues(alpha: 0.45),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: const BoxDecoration(
                color: Color(0xFFF1F5F9),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.inventory_2_outlined,
                size: 36,
                color: Color(0xFF94A3B8),
              ),
            ),
            const SizedBox(height: 12),
            Text(
              _isServices
                  ? 'No services in this category yet'
                  : 'No products in this category yet',
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: Color(0xFF1E293B),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              _isServices
                  ? 'Only services you add will be shown here.'
                  : 'Only products you add will be shown here.',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: () async {
                final productsBloc = context.read<ProductsBloc>();
                final result = await Navigator.of(context).push<ProductItem>(
                  MaterialPageRoute(
                    builder: (_) => AddProductPage(
                      category: widget.category.title,
                      businessType: _effectiveBusinessType,
                      isCustomCategory: widget.isCustomCategory,
                    ),
                  ),
                );
                if (result != null && mounted) {
                  productsBloc.add(const LoadProductsEvent());
                }
              },
              icon: const Icon(Icons.add_rounded, size: 18),
              label: Text(
                _isServices
                    ? 'Add Service to this Category'
                    : 'Add Product to this Category',
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(8),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
