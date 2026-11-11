import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../products/domain/entities/product_item.dart';
import '../../../products/presentation/bloc/products_bloc.dart';
import '../../../products/presentation/bloc/products_event.dart';
import '../../../products/presentation/bloc/products_state.dart';
import '../../domain/entities/quick_bill_category.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../bloc/quick_bill_bloc.dart';
import '../bloc/quick_bill_event.dart';
import '../bloc/quick_bill_state.dart';
import '../widgets/add_product_item_tile.dart';
import '../widgets/add_products_search_bar.dart';
import '../../../products/presentation/pages/add_product_page.dart';
import 'category_products_page.dart';
import 'quick_counter_bill_page.dart';

/// Full-featured catalogue picker supporting:
/// - Distinct Grocery Supermarket 2-column Grid and Salon & Spa Services List modes
/// - Single business type display (no switcher) based on user's setup
/// - Subcategory filter chips
/// - Quick Bill sticky bottom bar with accurate live totals
/// - Navigation to Quick Counter Bill with selected items & edit capability
class AddProductsPage extends StatefulWidget {
  final BusinessType? initialBusinessType;
  final String? initialCategory;
  final bool showBackButton;
  final bool openedFromQuickBill;
  final VoidCallback? onAvatarTap;
  final bool showHeader;

  const AddProductsPage({
    super.key,
    this.initialBusinessType,
    this.initialCategory,
    this.showBackButton = true,
    this.openedFromQuickBill = false,
    this.onAvatarTap,
    this.showHeader = true,
  });

  @override
  State<AddProductsPage> createState() => _AddProductsPageState();
}

class _AddProductsPageState extends State<AddProductsPage> {
  late BusinessType _activeBusinessType;
  late String _activeCategory;
  late final TextEditingController _searchController;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();

    if (widget.initialBusinessType != null) {
      _activeBusinessType = widget.initialBusinessType!;
    } else {
      _activeBusinessType = BusinessType.vendor;
    }

    _activeCategory = widget.initialCategory ??
        (_activeBusinessType == BusinessType.services
            ? 'Salon, Spa & Personal Care'
            : 'Grocery & Supermarket');
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _initialized = true;
      _checkAndInitFromBloc();
    }
  }

  void _checkAndInitFromBloc() {
    if (widget.initialBusinessType != null) {
      final bType = widget.initialBusinessType!;
      final category = widget.initialCategory ??
          (bType == BusinessType.services
              ? 'Salon, Spa & Personal Care'
              : 'Grocery & Supermarket');
      setState(() {
        _activeBusinessType = bType;
        _activeCategory = category;
      });
      context.read<ProductsBloc>().add(
        LoadProductsEvent(
          businessType: bType,
          category: category,
        ),
      );
      return;
    }

    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        final prefs = accountState.preferences;
        final bType = prefs.businessType;
        final category = (widget.initialCategory != null &&
                widget.initialCategory!.isNotEmpty)
            ? widget.initialCategory!
            : (prefs.businessCategory.isNotEmpty
                ? prefs.businessCategory
                : (bType == BusinessType.services
                    ? 'Salon, Spa & Personal Care'
                    : 'Grocery & Supermarket'));

        setState(() {
          _activeBusinessType = bType;
          _activeCategory = category;
        });
        context.read<ProductsBloc>().add(
          LoadProductsEvent(
            businessType: bType,
            category: category,
          ),
        );
      }
    } catch (_) {
      // In standalone tests where AccountBloc is not in widget tree
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  int _currentQuantity(String productId, QuickBillDraft draft) {
    final matches = draft.products.where((product) => product.id == productId);
    return matches.isEmpty ? 0 : matches.first.quantity;
  }

  void _updateQuantity(
    BuildContext context,
    ProductItem product,
    int newQuantity,
  ) {
    context.read<QuickBillBloc>().add(
      ChangeProductQuantityEvent(
        productId: product.id,
        quantity: newQuantity < 0 ? 0 : newQuantity,
        productName: product.name,
        unitPrice: product.price,
        isService: product.isService,
        durationMinutes: product.durationMinutes,
        unit: product.unit,
      ),
    );
  }

  void _onViewBillTap(BuildContext context) {
    if (widget.openedFromQuickBill && Navigator.of(context).canPop()) {
      Navigator.of(context).pop();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => const QuickCounterBillPage(showBackButton: true),
        ),
      );
    }
  }

  Future<void> _openAddProductPage({
    String? initialName,
  }) async {
    final result = await Navigator.of(context).push<ProductItem>(
      MaterialPageRoute(
        builder: (_) => AddProductPage(
          category: _activeCategory,
          businessType: _activeBusinessType,
          initialName: initialName,
        ),
      ),
    );

    if (result != null && mounted) {
      context.read<ProductsBloc>().add(
        LoadProductsEvent(
          businessType: _activeBusinessType,
          category: _activeCategory,
        ),
      );
    }
  }

  Widget _buildAddProductButton(BuildContext context) {
    final isServices = _activeBusinessType == BusinessType.services;
    final label = isServices ? 'Add Service' : 'Add Product';
    return SizedBox(
      height: 38,
      child: ElevatedButton.icon(
        onPressed: () => _openAddProductPage(),
        icon: const Icon(Icons.add_rounded, size: 18),
        label: Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            letterSpacing: -0.2,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0F3E99),
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
          ),
        ),
      ),
    );
  }

  // ─── Shared top controls (header + category badge + search + count) ─────────
  Widget _buildTopControls(
    BuildContext context,
    QuickBillLoadedState billState,
    int selectedCount,
    ProductsLoadedState productsState,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showHeader) ...[
          _buildHeader(context),
          const SizedBox(height: 14),
        ] else if (widget.showBackButton) ...[
          _buildHeader(context),
          const SizedBox(height: 8),
        ],

        // Business Category Badge (Shows user's active business type)
        _buildBusinessCategoryBadge(),
        const SizedBox(height: 14),

        AddProductsSearchBar(
          controller: _searchController,
          onChanged: (query) {
            setState(() {});
            context.read<ProductsBloc>().add(SearchProductsEvent(query));
          },
        ),
        const SizedBox(height: 12),

        Align(
          alignment: Alignment.centerLeft,
          child: _buildAddProductButton(context),
        ),
        const SizedBox(height: 16),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Selected items', style: AppTextStyles.cardSubtitle),
            Text(
              '$selectedCount items',
              style: AppTextStyles.cardTitle.copyWith(fontSize: 14),
            ),
          ],
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  String _getCategoryEmoji(String category) {
    switch (category) {
      case 'Mobile, Electronics & Computers':
        return '📱';
      case 'Clothing, Apparel & Footwear':
        return '👕';
      case 'Hardware, Electrical & Sanitary':
        return '🔧';
      case 'Pharmacy & Medical Store':
        return '💊';
      case 'Restaurant, Bakery & Cafe':
        return '☕';
      case 'Wholesale Distributor & FMCG':
        return '📦';
      case 'Books & Stationery Store':
        return '📚';
      case 'Grocery & Supermarket':
        return '🌾';
      case 'Salon, Spa & Personal Care':
      case 'Salon & Spa Services':
        return '✂️';
      case 'Repair & Maintenance (Auto/Home)':
        return '🛠️';
      case 'IT, Creative, Freelance & Web':
        return '💻';
      case 'Accounting, Legal & Consulting':
        return '💼';
      case 'Education, Tuition & Coaching':
        return '🎓';
      case 'Healthcare, Clinic & Diagnostics':
        return '🏥';
      case 'Logistics, Transport & Delivery':
        return '🚚';
      case 'Cleaning & Facility Services':
        return '🧹';
      default:
        return _activeBusinessType == BusinessType.services ? '💼' : '🏬';
    }
  }

  String _getCategoryBadgeLabel(String category) {
    if (category == 'Salon, Spa & Personal Care') {
      return 'Salon & Spa Services';
    }
    return category;
  }

  // Business Category Badge showing user's selected business type
  Widget _buildBusinessCategoryBadge() {
    final isServices = _activeBusinessType == BusinessType.services;
    final emoji = _getCategoryEmoji(_activeCategory);
    final label = _getCategoryBadgeLabel(_activeCategory);

    return InkWell(
      onTap: () => _showCategoryPickerSheet(context),
      borderRadius: BorderRadius.circular(8),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isServices ? const Color(0xFFF3E8FF) : const Color(0xFFEFF6FF),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isServices ? const Color(0xFFDDD6FE) : const Color(0xFFDBEAFE),
          ),
        ),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 13)),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: isServices
                    ? const Color(0xFF6B21A8)
                    : const Color(0xFF1D4ED8),
              ),
            ),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 14,
              color: isServices
                  ? const Color(0xFF6B21A8)
                  : const Color(0xFF1D4ED8),
            ),
          ],
        ),
      ),
    );
  }

  void _showCategoryPickerSheet(BuildContext context) {
    final isServices = _activeBusinessType == BusinessType.services;
    final categories = isServices
        ? const [
            'IT, Creative, Freelance & Web',
            'Salon, Spa & Personal Care',
            'Repair & Maintenance (Auto/Home)',
            'Accounting, Legal & Consulting',
            'Education, Tuition & Coaching',
            'Healthcare, Clinic & Diagnostics',
            'Logistics, Transport & Delivery',
            'Cleaning & Facility Services',
            'Other',
          ]
        : const [
            'Grocery & Supermarket',
            'Mobile, Electronics & Computers',
            'Clothing, Apparel & Footwear',
            'Hardware, Electrical & Sanitary',
            'Pharmacy & Medical Store',
            'Restaurant, Bakery & Cafe',
            'Wholesale Distributor & FMCG',
            'Books & Stationery Store',
            'Other',
          ];

    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          isServices
                              ? 'Select Service Category'
                              : 'Select Category',
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF0F172A),
                          ),
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 20),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: categories.length,
                    itemBuilder: (ctx, index) {
                      final cat = categories[index];
                      final isSelected =
                          cat.toLowerCase() == _activeCategory.toLowerCase();
                      final emoji = _getCategoryEmoji(cat);

                      return ListTile(
                        leading: Text(emoji, style: const TextStyle(fontSize: 20)),
                        title: Text(
                          _getCategoryBadgeLabel(cat),
                          style: TextStyle(
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                            color: isSelected
                                ? (isServices
                                    ? const Color(0xFF6B21A8)
                                    : const Color(0xFF1D4ED8))
                                : const Color(0xFF1E293B),
                          ),
                        ),
                        trailing: isSelected
                            ? Icon(
                                Icons.check_circle_rounded,
                                color: isServices
                                    ? const Color(0xFF6B21A8)
                                    : const Color(0xFF1D4ED8),
                              )
                            : null,
                        onTap: () {
                          Navigator.pop(ctx);
                          if (!isSelected) {
                            setState(() {
                              _activeCategory = cat;
                            });
                            context.read<ProductsBloc>().add(
                              LoadProductsEvent(
                                businessType: _activeBusinessType,
                                category: cat,
                              ),
                            );
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  // ─── Format A: Services Layout (Distinct Full-width List) ────────────────
  Widget _buildServiceList(
    BuildContext context,
    QuickBillDraft draft,
    List<ProductItem> services,
  ) {
    if (services.isEmpty) {
      return _buildEmptyResults();
    }

    return Column(
      children: services.map((service) {
        final qty = _currentQuantity(service.id, draft);
        return AddProductItemTile(
          product: service,
          quantity: qty,
          isGridMode: false,
          onDecrement: () => _updateQuantity(context, service, qty - 1),
          onIncrement: () => _updateQuantity(context, service, qty + 1),
        );
      }).toList(),
    );
  }

  // ─── Format B: Products Layout (Distinct 2-Column Grid) ───────────────────
  Widget _buildProductGrid(
    BuildContext context,
    QuickBillDraft draft,
    List<ProductItem> products,
    int columns,
  ) {
    if (products.isEmpty) {
      return _buildEmptyResults();
    }

    final rows = <Widget>[];
    for (int i = 0; i < products.length; i += columns) {
      final chunk = products.skip(i).take(columns).toList();
      rows.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: List.generate(columns, (colIndex) {
              if (colIndex < chunk.length) {
                final product = chunk[colIndex];
                final qty = _currentQuantity(product.id, draft);
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(
                      left: colIndex == 0 ? 0 : 6,
                      right: colIndex == columns - 1 ? 0 : 6,
                    ),
                    child: AddProductItemTile(
                      product: product,
                      quantity: qty,
                      isGridMode: true,
                      onDecrement: () =>
                          _updateQuantity(context, product, qty - 1),
                      onIncrement: () =>
                          _updateQuantity(context, product, qty + 1),
                    ),
                  ),
                );
              } else {
                return const Expanded(child: SizedBox());
              }
            }),
          ),
        ),
      );
    }
    return Column(children: rows);
  }

  Widget _buildEmptyProductsState(BuildContext context, bool isServices) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              color: const Color(0xFFEFF6FF),
              shape: BoxShape.circle,
              border: Border.all(color: const Color(0xFFBFDBFE)),
            ),
            child: Center(
              child: Text(
                _getCategoryEmoji(_activeCategory),
                style: const TextStyle(fontSize: 28),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Text(
            isServices ? 'No Services Added Yet' : 'No Products Added Yet',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isServices
                ? 'Only services you add will appear here. Use "+ Add Service" above to create your service catalogue.'
                : 'Only products you add will appear here. Use "+ Add Product" above to create your product catalogue.',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchEmptyState(
    BuildContext context,
    String query,
    bool isServices,
  ) {
    final label = isServices ? 'Add Service' : 'Add Product';
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 36),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: const BoxDecoration(
              color: Color(0xFFF1F5F9),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.search_off_rounded,
              size: 32,
              color: Color(0xFF94A3B8),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'No items matching "$query"',
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 4),
          const Text(
            'Create this item directly and add it to your catalogue.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12.5, color: Color(0xFF64748B)),
          ),
          const SizedBox(height: 18),
          ElevatedButton.icon(
            onPressed: () => _openAddProductPage(initialName: query),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: Text('Add "$query" as $label'),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF0F3E99),
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 11),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyResults() {
    final isServices = _activeBusinessType == BusinessType.services;
    final query = _searchController.text.trim();
    if (query.isNotEmpty) {
      return _buildSearchEmptyState(context, query, isServices);
    }
    return _buildEmptyProductsState(context, isServices);
  }

  // ─── Quick Bill Category Navigation & Handlers ─────────────────────────
  void _openCategoryProductsPage(
    BuildContext context,
    QuickBillCategoryItem category,
  ) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => CategoryProductsPage(
          category: category,
          businessType: _activeBusinessType,
        ),
      ),
    );
  }

  /// Carousel of featured store / service banners
  Widget _buildShopByStoreCarousel(BuildContext context) {
    final isServices = _activeBusinessType == BusinessType.services;
    final banners = QuickBillCategoriesData.getBannersForCategory(
      _activeCategory,
      _activeBusinessType,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isServices ? 'Featured Services' : 'Shop by Store',
          style: const TextStyle(
            fontSize: 17,
            fontWeight: FontWeight.w800,
            color: Color(0xFF0F172A),
            letterSpacing: -0.3,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 125,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: banners.length,
            separatorBuilder: (_, _) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final banner = banners[index];
              final colors = banner.colors;
              return InkWell(
                onTap: () {
                  final sections =
                      QuickBillCategoriesData.getSectionsForCategory(
                    _activeCategory,
                    _activeBusinessType,
                  );
                  final item = sections
                      .expand((s) => s.items)
                      .firstWhere(
                        (i) => i.id == banner.targetItemId,
                        orElse: () => sections.first.items.first,
                      );
                  _openCategoryProductsPage(context, item);
                },
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 135,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: colors,
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                        color: colors.first.withValues(alpha: 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 3),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        banner.emoji,
                        style: const TextStyle(fontSize: 24),
                      ),
                      Flexible(
                        child: Text(
                          banner.title,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  /// 4-Column category sections (4 items per row)
  Widget _build4ColumnCategorySections(BuildContext context) {
    final sections = QuickBillCategoriesData.getSectionsForCategory(
      _activeCategory,
      _activeBusinessType,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: sections.map((section) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                section.sectionTitle,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F172A),
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 10,
                  mainAxisSpacing: 12,
                  mainAxisExtent: 112,
                ),
                itemCount: section.items.length,
                itemBuilder: (context, index) {
                  final item = section.items[index];
                  return _buildCategoryGridTile(context, item);
                },
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildCategoryGridTile(
    BuildContext context,
    QuickBillCategoryItem item,
  ) {
    return InkWell(
      onTap: () => _openCategoryProductsPage(context, item),
      borderRadius: BorderRadius.circular(14),
      child: Column(
        children: [
          Expanded(
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                color: item.backgroundColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: Colors.black.withValues(alpha: 0.04),
                  width: 1,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.02),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Stack(
                children: [
                  Center(
                    child: Text(
                      item.iconEmoji,
                      style: const TextStyle(fontSize: 28),
                    ),
                  ),
                  if (item.badge != null)
                    Positioned(
                      top: 4,
                      right: 4,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 4,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFF16A34A),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          item.badge!,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 7.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          SizedBox(
            height: 28,
            child: Text(
              item.title,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1E293B),
                height: 1.15,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ─── Mobile View ─────────────────────────────────────────────────────────
  Widget _buildMobileView(
    BuildContext context,
    QuickBillLoadedState billState,
    ProductsLoadedState productsState,
  ) {
    final draft = billState.draft;
    final activeProducts = draft.products.where((p) => p.quantity > 0).toList();
    final selectedCount = activeProducts.fold<int>(
      0,
      (total, p) => total + p.quantity,
    );
    final isServices = _activeBusinessType == BusinessType.services;
    final isSearching = _searchController.text.trim().isNotEmpty;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile.copyWith(bottom: 90),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildTopControls(context, billState, selectedCount, productsState),
          if (isSearching) ...[
            if (productsState.filteredProducts.isEmpty)
              _buildSearchEmptyState(
                context,
                _searchController.text.trim(),
                isServices,
              )
            else if (isServices)
              _buildServiceList(context, draft, productsState.filteredProducts)
            else
              _buildProductGrid(
                context,
                draft,
                productsState.filteredProducts,
                2,
              ),
          ] else ...[
            // 1. Featured Shop by Store carousel
            _buildShopByStoreCarousel(context),
            const SizedBox(height: 20),

            // 2. 4-Column Category Hub
            _build4ColumnCategorySections(context),
            const SizedBox(height: 8),

            // 3. Quick Favorites / Frequently Billed Items
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: Text(
                    isServices
                        ? 'Popular Services'
                        : 'Frequently Billed Items',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  '${productsState.filteredProducts.length} items',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF64748B),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            if (productsState.filteredProducts.isEmpty)
              _buildEmptyProductsState(context, isServices)
            else if (isServices)
              _buildServiceList(context, draft, productsState.filteredProducts)
            else
              _buildProductGrid(
                context,
                draft,
                productsState.filteredProducts,
                2,
              ),
          ],
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  // ─── Tablet Portrait View ────────────────────────────────────────────────
  Widget _buildTabletPortraitView(
    BuildContext context,
    QuickBillLoadedState billState,
    ProductsLoadedState productsState,
    int selectedCount,
    bool isServices,
    bool isSearching,
  ) {
    final draft = billState.draft;
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingTablet.copyWith(bottom: 90),
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 720,
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildTopControls(
                context,
                billState,
                selectedCount,
                productsState,
              ),
              if (isSearching) ...[
                if (productsState.filteredProducts.isEmpty)
                  _buildSearchEmptyState(
                    context,
                    _searchController.text.trim(),
                    isServices,
                  )
                else if (isServices)
                  _buildServiceList(
                    context,
                    draft,
                    productsState.filteredProducts,
                  )
                else
                  _buildProductGrid(
                    context,
                    draft,
                    productsState.filteredProducts,
                    2,
                  ),
              ] else ...[
                _buildShopByStoreCarousel(context),
                const SizedBox(height: 20),
                _build4ColumnCategorySections(context),
                const SizedBox(height: 12),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Text(
                        isServices
                            ? 'Popular Services'
                            : 'Frequently Billed Items',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '${productsState.filteredProducts.length} items',
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                if (productsState.filteredProducts.isEmpty)
                  _buildEmptyProductsState(context, isServices)
                else if (isServices)
                  _buildServiceList(
                    context,
                    draft,
                    productsState.filteredProducts,
                  )
                else
                  _buildProductGrid(
                    context,
                    draft,
                    productsState.filteredProducts,
                    2,
                  ),
              ],
              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  // ─── Landscape Split View (Ref: Dashboard Landscape 2-Column) ───────────
  Widget _buildLandscapeSplitView(
    BuildContext context,
    QuickBillLoadedState billState,
    ProductsLoadedState productsState,
    int selectedCount,
    bool isServices,
    bool isSearching,
  ) {
    final draft = billState.draft;
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 90),
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 1240,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Controls Bar (Header, Category Badge, Search, Voice, Selected Counter)
            _buildLandscapeTopControls(
              context,
              billState,
              selectedCount,
              productsState,
            ),
            const SizedBox(height: 16),

            if (isSearching) ...[
              // When searching, full-width product search results
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppDimensions.borderRadiusLarge,
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Search Results (${productsState.filteredProducts.length})',
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFF0F172A),
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (productsState.filteredProducts.isEmpty)
                      _buildSearchEmptyState(
                        context,
                        _searchController.text.trim(),
                        isServices,
                      )
                    else if (isServices)
                      _buildServiceList(
                        context,
                        draft,
                        productsState.filteredProducts,
                      )
                    else
                      _buildProductGrid(
                        context,
                        draft,
                        productsState.filteredProducts,
                        3,
                      ),
                  ],
                ),
              ),
            ] else ...[
              // 2-Column Split: Left = Shop by Store & Categories, Right = Frequently Billed Items
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Column: Shop by Store & Categories Hub
                  Expanded(
                    flex: 5,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppDimensions.borderRadiusLarge,
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildShopByStoreCarousel(context),
                          const SizedBox(height: 20),
                          _build4ColumnCategorySections(context),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 18),

                  // Right Column: Frequently Billed Items
                  Expanded(
                    flex: 5,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppDimensions.borderRadiusLarge,
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(
                                child: Text(
                                  isServices
                                      ? 'Popular Services'
                                      : 'Frequently Billed Items',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFF0F172A),
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                '${productsState.filteredProducts.length} items',
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          if (productsState.filteredProducts.isEmpty)
                            _buildEmptyProductsState(context, isServices)
                          else if (isServices)
                            _buildServiceList(
                              context,
                              draft,
                              productsState.filteredProducts,
                            )
                          else
                            _buildProductGrid(
                              context,
                              draft,
                              productsState.filteredProducts,
                              2,
                            ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // ─── Tablet View ─────────────────────────────────────────────────────────
  Widget _buildTabletView(
    BuildContext context,
    QuickBillLoadedState billState,
    ProductsLoadedState productsState,
  ) {
    final draft = billState.draft;
    final activeProducts = draft.products.where((p) => p.quantity > 0).toList();
    final selectedCount = activeProducts.fold<int>(
      0,
      (total, p) => total + p.quantity,
    );
    final isServices = _activeBusinessType == BusinessType.services;
    final isSearching = _searchController.text.trim().isNotEmpty;
    final size = MediaQuery.sizeOf(context);
    final isLandscape =
        MediaQuery.orientationOf(context) == Orientation.landscape ||
        size.width > size.height;

    return LayoutBuilder(
      builder: (context, constraints) {
        if (!isLandscape || constraints.maxWidth < 840) {
          return _buildTabletPortraitView(
            context,
            billState,
            productsState,
            selectedCount,
            isServices,
            isSearching,
          );
        }
        return _buildLandscapeSplitView(
          context,
          billState,
          productsState,
          selectedCount,
          isServices,
          isSearching,
        );
      },
    );
  }

  // ─── Desktop View ────────────────────────────────────────────────────────
  Widget _buildDesktopView(
    BuildContext context,
    QuickBillLoadedState billState,
    ProductsLoadedState productsState,
  ) {
    final draft = billState.draft;
    final activeProducts = draft.products.where((p) => p.quantity > 0).toList();
    final selectedCount = activeProducts.fold<int>(
      0,
      (total, p) => total + p.quantity,
    );
    final isServices = _activeBusinessType == BusinessType.services;
    final isSearching = _searchController.text.trim().isNotEmpty;

    return LayoutBuilder(
      builder: (context, constraints) {
        return _buildLandscapeSplitView(
          context,
          billState,
          productsState,
          selectedCount,
          isServices,
          isSearching,
        );
      },
    );
  }

  /// Compact single-row top controls for landscape tablet & desktop
  Widget _buildLandscapeTopControls(
    BuildContext context,
    QuickBillLoadedState billState,
    int selectedCount,
    ProductsLoadedState productsState,
  ) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader || widget.showBackButton) ...[
            _buildHeader(context),
            const SizedBox(height: 12),
          ],
          Row(
            children: [
              _buildBusinessCategoryBadge(),
              const SizedBox(width: 12),
              Expanded(
                child: AddProductsSearchBar(
                  controller: _searchController,
                  onChanged: (query) {
                    setState(() {});
                    context.read<ProductsBloc>().add(
                      SearchProductsEvent(query),
                    );
                  },
                ),
              ),
              const SizedBox(width: 10),
              _buildAddProductButton(context),
              const SizedBox(width: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Selected items',
                      style: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 10.5,
                      ),
                    ),
                    Text(
                      '$selectedCount items',
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF1E293B),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    if (!widget.showHeader) {
      if (widget.showBackButton) {
        return IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        );
      }
      return const SizedBox.shrink();
    }

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showBackButton) ...[
          IconButton(
            icon: const Icon(Icons.chevron_left, size: 28),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: 'Back',
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _activeBusinessType == BusinessType.services ? 'Add Services' : 'Add Products',
                style: AppTextStyles.storeTitle.copyWith(fontSize: 26),
              ),
              const SizedBox(height: 2),
              Text(
                _activeBusinessType == BusinessType.services
                    ? 'Search or pick favorites to add to this order'
                    : 'Search, scan, or pick favorites to add to this order',
                style: AppTextStyles.greetingSubtitle,
              ),
            ],
          ),
        ),
        Builder(
          builder: (ctx) {
            String initials = 'YS';
            try {
              final accountState = ctx.watch<AccountBloc>().state;
              if (accountState is AccountLoadedState) {
                if (accountState.profile.initials.isNotEmpty) {
                  initials = accountState.profile.initials;
                } else if (accountState.profile.storeName.isNotEmpty) {
                  initials = accountState.profile.storeName.substring(0, 1).toUpperCase();
                }
              }
            } catch (_) {}
            return InkWell(
              onTap:
                  widget.onAvatarTap ??
                  () {
                    Navigator.of(
                      context,
                    ).push(MaterialPageRoute(builder: (_) => const AccountPage()));
                  },
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 44,
                height: 44,
                decoration: const BoxDecoration(
                  color: AppColors.avatarBg,
                  shape: BoxShape.circle,
                ),
                alignment: Alignment.center,
                child: Text(initials, style: AppTextStyles.avatarText),
              ),
            );
          },
        ),
      ],
    );
  }



  // ─── Sticky Bottom Cart Bar ──────────────────────────────
  Widget _buildQuickBillBottomBar(
    BuildContext context,
    int selectedCount,
    double totalAmount,
    String previewText,
    bool isServiceMode,
  ) {
    return ResponsiveScaler.centeredContainer(
      context: context,
      maxWidth: 640,
      child: Container(
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: const Color(0xFF0F3E99),
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0F3E99).withValues(alpha: 0.35),
              blurRadius: 16,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: [
            // Left: Count Badge + Total Amount + Selected Preview
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 6,
                    runSpacing: 2,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.2),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          '$selectedCount ${isServiceMode ? 'SERVICES' : 'ITEMS'}',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ),
                      Text(
                        '₹ ${totalAmount.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  if (previewText.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      previewText,
                      style: TextStyle(
                        fontSize: 11,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),

            // Right: View Bill Action Button
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(8),
              child: InkWell(
                onTap: () => _onViewBillTap(context),
                borderRadius: BorderRadius.circular(8),
                child: const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        'View Bill',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          color: Color(0xFF0F3E99),
                        ),
                      ),
                      SizedBox(width: 4),
                      Icon(
                        Icons.arrow_forward_rounded,
                        size: 14,
                        color: Color(0xFF0F3E99),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<QuickBillBloc, QuickBillState>(
      listener: (context, state) {},
      builder: (context, billState) {
        if (billState is! QuickBillLoadedState) {
          return const Scaffold(
            backgroundColor: AppColors.scaffoldBackground,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            ),
          );
        }

        final draft = billState.draft;
        final isServiceMode = _activeBusinessType == BusinessType.services;

        return Scaffold(
          backgroundColor: AppColors.scaffoldBackground,
          body: SafeArea(
            child: BlocConsumer<ProductsBloc, ProductsState>(
              listener: (context, state) {},
              builder: (context, productsState) {
                if (productsState is! ProductsLoadedState) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primaryBlue,
                    ),
                  );
                }

                final currentActive = draft.products
                    .where((p) => p.quantity > 0)
                    .toList();
                final currentCount = currentActive.fold<int>(
                  0,
                  (total, p) => total + p.quantity,
                );
                final currentTotal = currentActive.fold<double>(
                  0.0,
                  (total, p) => total + p.lineTotal,
                );
                final currentPreview = currentActive.map((p) => p.name).join(', ');

                return Scaffold(
                  backgroundColor: AppColors.scaffoldBackground,
                  body: ResponsiveLayout(
                    mobile: (ctx) =>
                        _buildMobileView(ctx, billState, productsState),
                    tablet: (ctx) =>
                        _buildTabletView(ctx, billState, productsState),
                    desktop: (ctx) =>
                        _buildDesktopView(ctx, billState, productsState),
                  ),
                  bottomNavigationBar: currentCount > 0
                      ? SafeArea(
                          child: _buildQuickBillBottomBar(
                            context,
                            currentCount,
                            currentTotal,
                            currentPreview,
                            isServiceMode,
                          ),
                        )
                      : null,
                );
              },
            ),
          ),
        );
      },
    );
  }
}
