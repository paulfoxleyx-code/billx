import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/services/barcode_scanner_service.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import '../../data/datasources/catalog_json_loader.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/entities/shrinkage_reason.dart';
import '../../domain/services/barcode_payload_parser.dart';
import '../../domain/services/barcode_validator.dart';
import '../bloc/barcode_labels_bloc.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../bloc/products_state.dart';
import '../widgets/add_product_button.dart';
import '../widgets/product_category_chips.dart';
import '../widgets/product_list_tile.dart';
import '../widgets/products_header.dart';
import '../widgets/products_search_bar.dart';
import '../widgets/products_valuation_hero.dart';
import '../widgets/quick_add_stock_dialog.dart';
import '../utils/product_excel_import_coordinator.dart';
import 'add_product_page.dart';
import 'barcode_labels_page.dart';
import 'edit_product_page.dart';
import 'product_details_page.dart';
import 'delete_product_page.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../account/presentation/utils/inventory_capabilities_helper.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../../cosmetics/presentation/pages/cosmetics_manager_page.dart';
import '../../../business_operations/domain/entities/business_domain_models.dart';
import '../../../business_operations/domain/entities/business_vertical_catalog.dart';
import '../../../business_operations/domain/entities/business_vertical_spec.dart';
import '../../../business_operations/presentation/pages/business_operations_hub_page.dart';
import 'cycle_count_page.dart';
import 'empty_products_page.dart';

/// Full responsive Products & Inventory screen for Mobile, Tablet, and Desktop.
class ProductsPage extends StatefulWidget {
  final bool isZeroState;
  final bool showHeader;

  const ProductsPage({
    super.key,
    this.isZeroState = false,
    this.showHeader = true,
  });

  @override
  State<ProductsPage> createState() => _ProductsPageState();
}

class _ProductsPageState extends State<ProductsPage> {
  late final TextEditingController _searchController;
  String? _resolvedPatternKey;
  bool _categoryHasItemCode = true;
  bool _hasExcelImportHistory = false;
  Map<String, CosmeticsProductMeta> _cosmeticsMetas = const {};
  Map<String, VerticalProductSpecs> _verticalSpecs = const {};
  int _lastProductCount = -1;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
    _refreshExcelImportHistory();
    _refreshCosmeticsMetas();
  }

  Future<void> _refreshCosmeticsMetas() async {
    try {
      final metas =
          await InjectionContainer.cosmeticsMetadataStore.getAllProductMetas();
      final specs =
          await InjectionContainer.businessOperationsStore.getAllProductSpecs();
      if (!mounted) return;
      setState(() {
        _cosmeticsMetas = metas;
        _verticalSpecs = specs;
      });
    } catch (_) {}
  }

  BusinessVerticalSpec? _resolveActiveVerticalSpec(
    BuildContext context, {
    bool listen = false,
  }) {
    final prefs = _readPreferences(context, listen: listen);
    if (prefs == null) return null;
    return BusinessVerticalCatalog.resolve(
      businessType: prefs.businessType,
      category: prefs.businessCategory,
      isCustomCategory: prefs.isCustomCategory,
    );
  }

  Future<void> _openBusinessOperationsHubPage(BuildContext context) async {
    ProductsBloc? productsBloc;
    try {
      productsBloc = context.read<ProductsBloc>();
    } catch (_) {}
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => productsBloc != null
            ? BlocProvider.value(
                value: productsBloc,
                child: const BusinessOperationsHubPage(),
              )
            : const BusinessOperationsHubPage(),
      ),
    );
    await _refreshCosmeticsMetas();
  }

  Future<void> _openCosmeticsManagerPage(BuildContext context) async {
    ProductsBloc? productsBloc;
    try {
      productsBloc = context.read<ProductsBloc>();
    } catch (_) {}
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => productsBloc != null
            ? BlocProvider.value(
                value: productsBloc,
                child: const CosmeticsManagerPage(),
              )
            : const CosmeticsManagerPage(),
      ),
    );
    await _refreshCosmeticsMetas();
  }

  Future<void> _refreshExcelImportHistory() async {
    try {
      final batches =
          await InjectionContainer.productImportHistoryStore.getBatches();
      if (!mounted) return;
      final hasHistory = batches.isNotEmpty;
      if (_hasExcelImportHistory != hasHistory) {
        setState(() => _hasExcelImportHistory = hasHistory);
      }
    } catch (_) {}
  }

  Future<void> _openExcelImportPage(BuildContext context) async {
    await ProductExcelImportCoordinator.openImportPage(
      context,
      isServiceOverride: _isServices(context),
      defaultCategoryOverride: _businessCategory(context),
      onAfterChange: _refreshExcelImportHistory,
    );
    await _refreshExcelImportHistory();
  }

  Future<void> _openExcelHistorySheet(BuildContext context) async {
    await ProductExcelImportCoordinator.openImportHistory(
      context,
      isService: _isServices(context),
      onAfterChange: _refreshExcelImportHistory,
    );
    await _refreshExcelImportHistory();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  OnboardingPreferences? _readPreferences(BuildContext context, {bool listen = false}) {
    try {
      final accState = listen
          ? context.watch<AccountBloc>().state
          : context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        return accState.preferences;
      }
    } catch (_) {}
    return null;
  }

  void _syncCategoryItemCode(OnboardingPreferences? prefs) {
    if (prefs == null) return;
    final key = '${prefs.businessType.name}::${prefs.businessCategory}';
    if (_resolvedPatternKey == key) return;
    _resolvedPatternKey = key;
    CatalogJsonLoader.getPatternFor(
      businessType: prefs.businessType,
      category: prefs.businessCategory,
    ).then((pattern) {
      if (!mounted) return;
      if (_categoryHasItemCode != pattern.hasItemCode) {
        setState(() => _categoryHasItemCode = pattern.hasItemCode);
      }
    });
  }

  bool _canShowBarcodeMenu(BuildContext context, {bool listen = true}) {
    final prefs = _readPreferences(context, listen: listen);
    if (prefs == null) return false;
    _syncCategoryItemCode(prefs);
    return BarcodeVisibilityHelper.shouldShowBarcodeUi(
      settings: prefs.barcodeSettings,
      businessType: prefs.businessType,
      isService: prefs.businessType == BusinessType.services,
      categoryHasItemCode: _categoryHasItemCode,
    );
  }

  Future<void> _openBarcodeLabelsPage(BuildContext context) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider<BarcodeLabelsBloc>(
          create: (_) => InjectionContainer.createBarcodeLabelsBloc(),
          child: const BarcodeLabelsPage(),
        ),
      ),
    );
    if (context.mounted) {
      context.read<ProductsBloc>().add(const LoadProductsEvent());
    }
  }

  Future<void> _openStocktakePage(
    BuildContext context,
    InventoryCapabilities caps,
  ) async {
    final productsBloc = context.read<ProductsBloc>();
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: productsBloc,
          child: CycleCountPage(
            allowFractionalQuantities: caps.allowFractionalQuantities,
          ),
        ),
      ),
    );
  }

  Future<void> _scanBarcodeToSearch(BuildContext context) async {
    final scanned = await BarcodeScannerService.scanBarcode(
      context,
      title: 'Find Product by Barcode',
      subtitle: 'Scan barcode or QR to filter your inventory',
    );
    if (scanned == null || !mounted || !context.mounted) return;
    final parsed = BarcodePayloadParser.parseRaw(
      scanned.code,
      hintedType: scanned.type,
    );
    var query = parsed.barcode.trim();
    if (query.isEmpty) return;

    final scaleParsed = BarcodePayloadParser.tryParseScaleBarcode(query);
    if (scaleParsed != null) {
      query = scaleParsed.pluCode;
    }

    setState(() {
      _searchController.text = query;
    });
    context.read<ProductsBloc>().add(SearchProductsEvent(query));
  }

  Future<void> _pushAndRefresh(
    BuildContext context,
    Widget page,
  ) async {
    await Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => page),
    );
    await _refreshCosmeticsMetas();
  }

  static bool _supportsDecimalUnit(String unit) {
    final normalized = unit.trim().toLowerCase();
    return normalized == 'kg' ||
        normalized == 'kilogram' ||
        normalized == 'g' ||
        normalized == 'gram' ||
        normalized == 'grams' ||
        normalized == 'l' ||
        normalized == 'lt' ||
        normalized == 'ltr' ||
        normalized == 'litre' ||
        normalized == 'liter' ||
        normalized == 'ml' ||
        normalized == 'm' ||
        normalized == 'meter' ||
        normalized == 'metre' ||
        normalized == 'ft' ||
        normalized == 'yard';
  }

  Future<void> _openQuickAddStock(
    BuildContext context,
    ProductItem product,
    InventoryCapabilities caps,
  ) async {
    final productsBloc = context.read<ProductsBloc>();
    final deltaMilli = await QuickAddStockDialog.show(
      context,
      product: product,
      allowFractional:
          caps.allowFractionalQuantities || _supportsDecimalUnit(product.unit),
    );
    if (deltaMilli == null || deltaMilli <= 0 || !mounted) return;
    productsBloc.add(
      AdjustStockEvent(
        productId: product.id,
        delta: QuantityFormatter.toLegacyInt(
          deltaMilli,
          minimumOneIfPositive: true,
        ),
        deltaMilli: deltaMilli,
        reason: 'Quick restock from catalogue',
        reasonCode: StockAdjustmentReasonCode.purchaseRestock.code,
      ),
    );
  }

  Widget _buildAddWithOptionalBarcodeMenu(
    BuildContext context, {
    required bool showInlineMenu,
    required bool showBarcodeOption,
    required bool showStocktakeOption,
    required InventoryCapabilities caps,
  }) {
    final isCosmetics = !_isServices(context) &&
        CosmeticsFeatureGate.isActiveForContext(context, listen: true);
    final addButton = AddProductButton(
      label: _isServices(context) ? 'Add Service' : 'Add Product',
      onTap: () {
        final isServices = _isServices(context);
        _pushAndRefresh(
          context,
          BlocProvider.value(
            value: context.read<ProductsBloc>(),
            child: AddProductPage(
              businessType:
                  isServices ? BusinessType.services : BusinessType.vendor,
              category: _businessCategory(context),
              isCustomCategory: _isCustomCategory(context),
            ),
          ),
        );
      },
    );

    final Widget mainRow;
    if (!showInlineMenu || (!showBarcodeOption && !showStocktakeOption)) {
      mainRow = addButton;
    } else {
      mainRow = Row(
        children: [
          Expanded(child: addButton),
          const SizedBox(width: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppDimensions.borderRadiusLarge,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: PopupMenuButton<String>(
              key: const ValueKey('products_barcode_menu_btn'),
              tooltip: 'Product options',
              icon: const Icon(
                Icons.more_vert,
                color: AppColors.textPrimary,
              ),
              onSelected: (value) {
                if (value == 'print_barcode_labels') {
                  _openBarcodeLabelsPage(context);
                } else if (value == 'cycle_count') {
                  _openStocktakePage(context, caps);
                }
              },
              itemBuilder: (_) => [
                if (showBarcodeOption)
                  const PopupMenuItem<String>(
                    value: 'print_barcode_labels',
                    child: Row(
                      children: [
                        Icon(Icons.qr_code_2, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Print barcode labels',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
                if (showStocktakeOption)
                  const PopupMenuItem<String>(
                    key: ValueKey('menu_cycle_count_item'),
                    value: 'cycle_count',
                    child: Row(
                      children: [
                        Icon(Icons.fact_check_outlined, size: 18),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Physical stocktake',
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        mainRow,
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                key: const ValueKey('products_import_excel_btn'),
                onPressed: () => _openExcelImportPage(context),
                icon: const Icon(Icons.upload_file_outlined, size: 18),
                label: const Text(
                  'Import from Excel',
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.primaryBlue,
                  backgroundColor: AppColors.background,
                  side: const BorderSide(color: AppColors.cardBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                  ),
                ),
              ),
            ),
            if (_hasExcelImportHistory) ...[
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: const ValueKey('products_excel_history_btn'),
                onPressed: () => _openExcelHistorySheet(context),
                icon: const Icon(Icons.history, size: 18),
                label: const Text(
                  'Uploads',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13.5),
                ),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  backgroundColor: AppColors.background,
                  side: const BorderSide(color: AppColors.cardBorder),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 10,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                  ),
                ),
              ),
            ],
          ],
        ),
        if (isCosmetics) ...[
          const SizedBox(height: 8),
          OutlinedButton.icon(
            key: const ValueKey('products_cosmetics_manager_btn'),
            onPressed: () => _openCosmeticsManagerPage(context),
            icon: const Icon(Icons.face_retouching_natural_outlined, size: 18),
            label: const Text(
              'Cosmetics Manager Hub',
              style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: const Color(0xFFBE185D),
              backgroundColor: const Color(0xFFFDF2F8),
              side: const BorderSide(color: Color(0xFFFBCFE8)),
              padding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 10,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
            ),
          ),
        ] else
          Builder(
            builder: (ctx) {
              final spec = _resolveActiveVerticalSpec(ctx, listen: true);
              if (spec == null || spec.usesSpecializedCosmeticsModule) {
                return const SizedBox.shrink();
              }
              return Padding(
                padding: const EdgeInsets.only(top: 8),
                child: OutlinedButton.icon(
                  key: ValueKey('products_vertical_hub_btn_${spec.key}'),
                  onPressed: () => _openBusinessOperationsHubPage(ctx),
                  icon: Icon(spec.hubIcon, size: 18),
                  label: Text(
                    spec.hubTitle,
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                    ),
                  ),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: spec.accentColor,
                    backgroundColor: spec.accentSoftBg,
                    side: BorderSide(color: spec.accentBorder),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 10,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                    ),
                  ),
                ),
              );
            },
          ),
      ],
    );
  }

  bool _isServices(BuildContext context) =>
      tryReadOnboardingPreferences(context, listen: false)?.businessType ==
      BusinessType.services;

  String? _businessCategory(BuildContext context) {
    final category =
        tryReadOnboardingPreferences(context, listen: false)?.businessCategory;
    if (category != null && category.isNotEmpty) {
      return category;
    }
    return null;
  }

  bool _isCustomCategory(BuildContext context) =>
      tryReadOnboardingPreferences(context, listen: false)?.isCustomCategory ??
      false;

  @override
  Widget build(BuildContext context) {
    tryReadOnboardingPreferences(context, listen: true);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
        child: BlocConsumer<ProductsBloc, ProductsState>(
          listener: (context, state) {
            if (state is ProductsLoadedState) {
              if (state.allProducts.length != _lastProductCount ||
                  state.userMessage != null) {
                _lastProductCount = state.allProducts.length;
                _refreshCosmeticsMetas();
              }
            }
            if (state is ProductsLoadedState && state.userMessage != null) {
              ScaffoldMessenger.of(context).hideCurrentSnackBar();
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(state.userMessage!),
                  backgroundColor: AppColors.primaryBlue,
                  behavior: SnackBarBehavior.floating,
                ),
              );
            }
          },
          builder: (context, state) {
            if (state is ProductsLoadingState || state is ProductsInitialState) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primaryBlue),
              );
            }

            if (state is ProductsErrorState) {
              return Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      size: 48,
                      color: AppColors.statusOverdueText,
                    ),
                    const SizedBox(height: 16),
                    Text('Failed to load products: ${state.message}'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<ProductsBloc>().add(
                              const LoadProductsEvent(),
                            );
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            if (state is ProductsLoadedState) {
              if (widget.isZeroState || state.summary.totalProductsCount == 0 || state.allProducts.isEmpty) {
                return EmptyProductsPage(
                  showHeader: widget.showHeader,
                  onImportExcel: () => _openExcelImportPage(context),
                  onAddProduct: () {
                    final isServices = _isServices(context);
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BlocProvider.value(
                          value: context.read<ProductsBloc>(),
                          child: AddProductPage(
                            businessType: isServices ? BusinessType.services : BusinessType.vendor,
                            category: _businessCategory(context),
                            isCustomCategory: _isCustomCategory(context),
                          ),
                        ),
                      ),
                    );
                  },
                  onAvatarTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AccountPage()),
                    );
                  },
                );
              }

              return RefreshIndicator(
                color: AppColors.primaryBlue,
                onRefresh: () async {
                  context.read<ProductsBloc>().add(const LoadProductsEvent());
                  await _refreshCosmeticsMetas();
                },
                child: ResponsiveLayout(
                  mobile: (ctx) => _buildMobileView(ctx, state),
                  tablet: (ctx) => _buildTabletDesktopView(ctx, state, isDesktop: false),
                  desktop: (ctx) => _buildTabletDesktopView(ctx, state, isDesktop: true),
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  // Mobile View matching the Figma screenshot exactly
  Widget _buildMobileView(BuildContext context, ProductsLoadedState state) {
    final isServices = _isServices(context);
    final caps = resolveInventoryCapabilities(
      context,
      fallbackBusinessType:
          isServices ? BusinessType.services : BusinessType.vendor,
      fallbackCategory: _businessCategory(context),
      isServiceItem: isServices,
    );
    final showBarcodeMenu = _canShowBarcodeMenu(context);
    final showStocktakeMenu =
        !isServices && caps.trackInventory && caps.enableCycleCountAndShelfLocation;
    final showExpiryTracking =
        !isServices && caps.trackInventory && caps.trackExpiryAndBatches;

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            const SizedBox(height: 6),
            // Top Header
            ProductsHeader(
              showBarcodeMenu: showBarcodeMenu,
              onPrintBarcodeLabelsTap: () => _openBarcodeLabelsPage(context),
              showStocktakeMenu: showStocktakeMenu,
              onStocktakeTap: () => _openStocktakePage(context, caps),
              onAvatarTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AccountPage()),
                );
              },
            ),
            const SizedBox(height: 20),
          ] else ...[
            const SizedBox(height: 8),
          ],

          // Stock Value / Services Count Hero
          ProductsValuationHero(
            summary: state.summary,
            isServices: isServices,
            showCostAndMargin: caps.trackCostAndMargin,
            showExpirySummary: showExpiryTracking,
          ),
          const SizedBox(height: 18),

          // + Add Product / Service CTA Button (plus optional menu when embedded)
          _buildAddWithOptionalBarcodeMenu(
            context,
            showInlineMenu:
                !widget.showHeader && (showBarcodeMenu || showStocktakeMenu),
            showBarcodeOption: showBarcodeMenu,
            showStocktakeOption: showStocktakeMenu,
            caps: caps,
          ),
          const SizedBox(height: 16),

          // Search Bar
          ProductsSearchBar(
            controller: _searchController,
            onSearchChanged: (query) {
              context.read<ProductsBloc>().add(SearchProductsEvent(query));
            },
            onScanBarcode: isServices
                ? null
                : () => _scanBarcodeToSearch(context),
          ),
          const SizedBox(height: 16),

          // Category Chips (All 24, Stationery, Paper, Other, Low stock, Expiring)
          ProductCategoryChips(
            summary: state.summary,
            activeCategory: state.selectedCategory,
            lowStockCount: isServices ? 0 : state.lowStockCount,
            isLowStockSelected: state.onlyLowStock,
            onLowStockTap: () {
              context.read<ProductsBloc>().add(
                    FilterLowStockEvent(!state.onlyLowStock),
                  );
            },
            expiringSoonCount:
                showExpiryTracking ? state.expiringSoonCount : 0,
            isExpiringSoonSelected: state.onlyExpiringSoon,
            onExpiringSoonTap: () {
              context.read<ProductsBloc>().add(
                    FilterExpiringSoonEvent(!state.onlyExpiringSoon),
                  );
            },
            onCategorySelected: (category) {
              context.read<ProductsBloc>().add(FilterCategoryEvent(category));
            },
          ),
          if (!isServices && state.lowStockCount > 0) ...[
            const SizedBox(height: 12),
            _buildLowStockAlertBanner(context, state),
          ],
          if (showExpiryTracking && state.expiringSoonCount > 0) ...[
            const SizedBox(height: 10),
            _buildExpiryAlertBanner(context, state),
          ],
          const SizedBox(height: 16),

          // Product List Items
          if (state.filteredProducts.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40.0),
              child: Center(
                child: Text(
                  'No products match your criteria',
                  style: TextStyle(
                    fontSize: 15,
                    color: AppColors.textSecondary,
                  ),
                ),
              ),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: state.filteredProducts.length,
              separatorBuilder: (context, index) => const Divider(
                color: Color(0xFFF1F5F9),
                height: 1,
                thickness: 1,
              ),
              itemBuilder: (context, index) {
                final product = state.filteredProducts[index];
                final productsBloc = context.read<ProductsBloc>();
                final isCosmetics = !isServices &&
                    CosmeticsFeatureGate.isActiveForContext(
                      context,
                      listen: true,
                    );
                final activeSpec =
                    _resolveActiveVerticalSpec(context, listen: true);
                return ProductListTile(
                  product: product,
                  hideFallbackIcon: _isCustomCategory(context),
                  capabilities: caps,
                  cosmeticsMeta: isCosmetics ? _cosmeticsMetas[product.id] : null,
                  verticalSpec: !isCosmetics ? activeSpec : null,
                  verticalProductSpecs:
                      !isCosmetics ? _verticalSpecs[product.id] : null,
                  onAddStock: product.isService
                      ? null
                      : () => _openQuickAddStock(context, product, caps),
                  onTap: () => _pushAndRefresh(
                    context,
                    BlocProvider.value(
                      value: productsBloc,
                      child: ProductDetailsPage(product: product),
                    ),
                  ),
                  onEdit: () => _pushAndRefresh(
                    context,
                    BlocProvider.value(
                      value: productsBloc,
                      child: EditProductPage(product: product),
                    ),
                  ),
                  onDelete: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => BlocProvider.value(
                          value: productsBloc,
                          child: DeleteProductPage(product: product),
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // Tablet & Desktop view: 2-column balanced layout
  Widget _buildTabletDesktopView(
    BuildContext context,
    ProductsLoadedState state, {
    required bool isDesktop,
  }) {
    final isServices = _isServices(context);
    final caps = resolveInventoryCapabilities(
      context,
      fallbackBusinessType:
          isServices ? BusinessType.services : BusinessType.vendor,
      fallbackCategory: _businessCategory(context),
      isServiceItem: isServices,
    );
    final showBarcodeMenu = _canShowBarcodeMenu(context);
    final showStocktakeMenu =
        !isServices && caps.trackInventory && caps.enableCycleCountAndShelfLocation;
    final showExpiryTracking =
        !isServices && caps.trackInventory && caps.trackExpiryAndBatches;

    return TabletConstrainedBody(
      maxWidth: isDesktop ? 1040 : 800,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : 24,
        vertical: 24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            ProductsHeader(
              showBarcodeMenu: showBarcodeMenu,
              onPrintBarcodeLabelsTap: () => _openBarcodeLabelsPage(context),
              showStocktakeMenu: showStocktakeMenu,
              onStocktakeTap: () => _openStocktakePage(context, caps),
              onAvatarTap: () {},
            ),
            const SizedBox(height: 24),
          ],
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Column: Valuation Hero, Add Product, Search & Category Chips
                  Expanded(
                    flex: isDesktop ? 5 : 4,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: AppDimensions.borderRadiusLarge,
                            border: Border.all(color: AppColors.cardBorder),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ProductsValuationHero(
                                summary: state.summary,
                                isServices: isServices,
                                showCostAndMargin: caps.trackCostAndMargin,
                                showExpirySummary: showExpiryTracking,
                              ),
                              const SizedBox(height: 18),
                              _buildAddWithOptionalBarcodeMenu(
                                context,
                                showInlineMenu: !widget.showHeader &&
                                    (showBarcodeMenu || showStocktakeMenu),
                                showBarcodeOption: showBarcodeMenu,
                                showStocktakeOption: showStocktakeMenu,
                                caps: caps,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 20),
                        ProductsSearchBar(
                          controller: _searchController,
                          onSearchChanged: (query) {
                            context.read<ProductsBloc>().add(SearchProductsEvent(query));
                          },
                          onScanBarcode: isServices
                              ? null
                              : () => _scanBarcodeToSearch(context),
                        ),
                        const SizedBox(height: 16),
                        ProductCategoryChips(
                          summary: state.summary,
                          activeCategory: state.selectedCategory,
                          lowStockCount: isServices ? 0 : state.lowStockCount,
                          isLowStockSelected: state.onlyLowStock,
                          onLowStockTap: () {
                            context.read<ProductsBloc>().add(
                                  FilterLowStockEvent(!state.onlyLowStock),
                                );
                          },
                          expiringSoonCount:
                              showExpiryTracking ? state.expiringSoonCount : 0,
                          isExpiringSoonSelected: state.onlyExpiringSoon,
                          onExpiringSoonTap: () {
                            context.read<ProductsBloc>().add(
                                  FilterExpiringSoonEvent(!state.onlyExpiringSoon),
                                );
                          },
                          onCategorySelected: (category) {
                            context.read<ProductsBloc>().add(FilterCategoryEvent(category));
                          },
                        ),
                        if (!isServices && state.lowStockCount > 0) ...[
                          const SizedBox(height: 14),
                          _buildLowStockAlertBanner(context, state),
                        ],
                        if (showExpiryTracking &&
                            state.expiringSoonCount > 0) ...[
                          const SizedBox(height: 10),
                          _buildExpiryAlertBanner(context, state),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),

                  // Right Column: Product Items Catalogue
                  Expanded(
                    flex: 6,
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
                          Text(
                            'Catalogue (${state.filteredProducts.length})',
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 12),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: state.filteredProducts.length,
                            separatorBuilder: (context, index) => const Divider(
                              color: Color(0xFFF1F5F9),
                              height: 1,
                              thickness: 1,
                            ),
                            itemBuilder: (context, index) {
                              final product = state.filteredProducts[index];
                              final productsBloc = context.read<ProductsBloc>();
                              final isCosmetics = !isServices &&
                                  CosmeticsFeatureGate.isActiveForContext(
                                    context,
                                    listen: true,
                                  );
                              final activeSpec = _resolveActiveVerticalSpec(
                                context,
                                listen: true,
                              );
                              return ProductListTile(
                                product: product,
                                hideFallbackIcon: _isCustomCategory(context),
                                capabilities: caps,
                                cosmeticsMeta: isCosmetics
                                    ? _cosmeticsMetas[product.id]
                                    : null,
                                verticalSpec: !isCosmetics ? activeSpec : null,
                                verticalProductSpecs: !isCosmetics
                                    ? _verticalSpecs[product.id]
                                    : null,
                                onAddStock: product.isService
                                    ? null
                                    : () => _openQuickAddStock(
                                          context,
                                          product,
                                          caps,
                                        ),
                                onTap: () => _pushAndRefresh(
                                  context,
                                  BlocProvider.value(
                                    value: productsBloc,
                                    child: ProductDetailsPage(product: product),
                                  ),
                                ),
                                onEdit: () => _pushAndRefresh(
                                  context,
                                  BlocProvider.value(
                                    value: productsBloc,
                                    child: EditProductPage(product: product),
                                  ),
                                ),
                                onDelete: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => BlocProvider.value(
                                        value: productsBloc,
                                        child: DeleteProductPage(product: product),
                                      ),
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 36),
            ],
          ),
        );
  }

  Widget _buildExpiryAlertBanner(
    BuildContext context,
    ProductsLoadedState state,
  ) {
    final expiredCount = state.expiredCount;
    final soonCount = state.expiringSoonCount - expiredCount;
    final summaryText = [
      if (expiredCount > 0) '$expiredCount expired',
      if (soonCount > 0) '$soonCount expiring within ${state.expiryAlertDays}d',
    ].join(' · ');

    return InkWell(
      key: const ValueKey('products_expiry_alert_banner'),
      onTap: () {
        context.read<ProductsBloc>().add(
              FilterExpiringSoonEvent(!state.onlyExpiringSoon),
            );
      },
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: expiredCount > 0
              ? AppColors.statusOverdueBg
              : AppColors.statusPendingBg,
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(
            color: expiredCount > 0
                ? const Color(0xFFFECACA)
                : const Color(0xFFFDE68A),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.event_busy_outlined,
              size: 18,
              color: expiredCount > 0
                  ? AppColors.statusOverdueText
                  : AppColors.statusPendingText,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                summaryText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: expiredCount > 0
                      ? AppColors.statusOverdueText
                      : AppColors.statusPendingText,
                ),
              ),
            ),
            Text(
              state.onlyExpiringSoon ? 'Show all' : 'Filter',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: expiredCount > 0
                    ? AppColors.statusOverdueText
                    : AppColors.statusPendingText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLowStockAlertBanner(
    BuildContext context,
    ProductsLoadedState state,
  ) {
    final outCount = state.outOfStockCount;
    final lowCount = state.lowStockCount - outCount;
    final summaryText = [
      if (outCount > 0) '$outCount out of stock',
      if (lowCount > 0) '$lowCount low stock',
    ].join(' · ');

    return InkWell(
      key: const ValueKey('products_low_stock_banner'),
      onTap: () {
        context.read<ProductsBloc>().add(
              FilterLowStockEvent(!state.onlyLowStock),
            );
      },
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: outCount > 0
              ? AppColors.statusOverdueBg
              : AppColors.statusPendingBg,
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(
            color: outCount > 0
                ? const Color(0xFFFECACA)
                : const Color(0xFFFDE68A),
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.warning_amber_rounded,
              size: 18,
              color: outCount > 0
                  ? AppColors.statusOverdueText
                  : AppColors.statusPendingText,
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                summaryText,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: outCount > 0
                      ? AppColors.statusOverdueText
                      : AppColors.statusPendingText,
                ),
              ),
            ),
            Text(
              state.onlyLowStock ? 'Show all' : 'Filter',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: outCount > 0
                    ? AppColors.statusOverdueText
                    : AppColors.statusPendingText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
