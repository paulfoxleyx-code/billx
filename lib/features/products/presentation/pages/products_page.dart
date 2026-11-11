import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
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

          // + Add Product / Service CTA Button
          AddProductButton(
            label: _isServices(context) ? 'Add Service' : 'Add Product',
            onTap: () {
              final isServices = _isServices(context);
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => BlocProvider.value(
                    value: context.read<ProductsBloc>(),
                    child: AddProductPage(
                      businessType: isServices ? BusinessType.services : BusinessType.vendor,
                      category: _businessCategory(context),
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),

          // Search Bar
          ProductsSearchBar(
            controller: _searchController,
            onSearchChanged: (query) {
              context.read<ProductsBloc>().add(SearchProductsEvent(query));
            },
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
                              AddProductButton(
                                label: _isServices(context) ? 'Add Service' : 'Add Product',
                                onTap: () {
                                  final isServices = _isServices(context);
                                  Navigator.of(context).push(
                                    MaterialPageRoute(
                                      builder: (_) => BlocProvider.value(
                                        value: context.read<ProductsBloc>(),
                                        child: AddProductPage(
                                          businessType: isServices ? BusinessType.services : BusinessType.vendor,
                                          category: _businessCategory(context),
                                        ),
                                      ),
                                    ),
                                  );
                                },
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
