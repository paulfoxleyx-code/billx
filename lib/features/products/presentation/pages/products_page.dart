import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/services/barcode_scanner_service.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import '../../data/datasources/catalog_json_loader.dart';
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
import 'add_product_page.dart';
import 'barcode_labels_page.dart';
import 'edit_product_page.dart';
import 'product_details_page.dart';
import 'delete_product_page.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/account_page.dart';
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

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController();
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
    final code = parsed.barcode.trim();
    if (code.isEmpty) return;

    setState(() {
      _searchController.text = code;
    });
    context.read<ProductsBloc>().add(SearchProductsEvent(code));
  }

  Widget _buildAddWithOptionalBarcodeMenu(
    BuildContext context, {
    required bool showInlineMenu,
  }) {
    final addButton = AddProductButton(
      label: _isServices(context) ? 'Add Service' : 'Add Product',
      onTap: () {
        final isServices = _isServices(context);
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => BlocProvider.value(
              value: context.read<ProductsBloc>(),
              child: AddProductPage(
                businessType:
                    isServices ? BusinessType.services : BusinessType.vendor,
                category: _businessCategory(context),
                isCustomCategory: _isCustomCategory(context),
              ),
            ),
          ),
        );
      },
    );

    if (!showInlineMenu) return addButton;

    return Row(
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
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem<String>(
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
            ],
          ),
        ),
      ],
    );
  }

  bool _isServices(BuildContext context) {
    try {
      final accState = context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        return accState.preferences.businessType == BusinessType.services;
      }
    } catch (_) {}
    return false;
  }

  String? _businessCategory(BuildContext context) {
    try {
      final accState = context.read<AccountBloc>().state;
      if (accState is AccountLoadedState && accState.preferences.businessCategory.isNotEmpty) {
        return accState.preferences.businessCategory;
      }
    } catch (_) {}
    return null;
  }

  bool _isCustomCategory(BuildContext context) {
    try {
      final accState = context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        return accState.preferences.isCustomCategory;
      }
    } catch (_) {}
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
        child: BlocConsumer<ProductsBloc, ProductsState>(
          listener: (context, state) {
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
    final showBarcodeMenu = _canShowBarcodeMenu(context);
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
            isServices: _isServices(context),
          ),
          const SizedBox(height: 18),

          // + Add Product / Service CTA Button (plus optional Barcode Labels menu when embedded)
          _buildAddWithOptionalBarcodeMenu(
            context,
            showInlineMenu: !widget.showHeader && showBarcodeMenu,
          ),
          const SizedBox(height: 16),

          // Search Bar
          ProductsSearchBar(
            controller: _searchController,
            onSearchChanged: (query) {
              context.read<ProductsBloc>().add(SearchProductsEvent(query));
            },
            onScanBarcode: _isServices(context)
                ? null
                : () => _scanBarcodeToSearch(context),
          ),
          const SizedBox(height: 16),

          // Category Chips (All 24, Stationery, Paper, Other)
          ProductCategoryChips(
            summary: state.summary,
            activeCategory: state.selectedCategory,
            onCategorySelected: (category) {
              context.read<ProductsBloc>().add(FilterCategoryEvent(category));
            },
          ),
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
                return ProductListTile(
                  product: product,
                  hideFallbackIcon: _isCustomCategory(context),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => ProductDetailsPage(product: product)),
                  ),
                  onEdit: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => EditProductPage(product: product),
                      ),
                    );
                  },
                  onDelete: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => DeleteProductPage(product: product)),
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
    final showBarcodeMenu = _canShowBarcodeMenu(context);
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
                                isServices: _isServices(context),
                              ),
                              const SizedBox(height: 18),
                              _buildAddWithOptionalBarcodeMenu(
                                context,
                                showInlineMenu:
                                    !widget.showHeader && showBarcodeMenu,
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
                          onScanBarcode: _isServices(context)
                              ? null
                              : () => _scanBarcodeToSearch(context),
                        ),
                        const SizedBox(height: 16),
                        ProductCategoryChips(
                          summary: state.summary,
                          activeCategory: state.selectedCategory,
                          onCategorySelected: (category) {
                            context.read<ProductsBloc>().add(FilterCategoryEvent(category));
                          },
                        ),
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
                              return ProductListTile(
                                product: product,
                                hideFallbackIcon: _isCustomCategory(context),
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute(builder: (_) => ProductDetailsPage(product: product)),
                                ),
                                onEdit: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => EditProductPage(product: product),
                                    ),
                                  );
                                },
                                onDelete: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute(builder: (_) => DeleteProductPage(product: product)),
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
}
