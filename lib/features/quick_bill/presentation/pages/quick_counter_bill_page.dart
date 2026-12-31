import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import '../../../account/presentation/utils/inventory_capabilities_helper.dart';
import '../../../products/domain/entities/product_item.dart';
import '../../../products/presentation/bloc/products_bloc.dart';
import '../../../products/presentation/bloc/products_event.dart';
import '../../../products/presentation/bloc/products_state.dart';
import '../bloc/quick_bill_bloc.dart';
import '../bloc/quick_bill_event.dart';
import '../bloc/quick_bill_state.dart';
import '../widgets/bill_calculation_summary.dart';
import '../widgets/customer_selection_card.dart';
import '../widgets/decimal_quantity_dialog.dart';
import '../widgets/payment_method_selector.dart';
import '../widgets/products_section_card.dart';
import '../widgets/quick_bill_bottom_bar.dart';
import '../widgets/quick_bill_header.dart';
import '../widgets/quick_bill_preview_dialog.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../../../billing/domain/entities/payment_transaction_record.dart';
import '../../../business_operations/domain/entities/business_domain_models.dart';
import '../../../business_operations/domain/entities/business_vertical_catalog.dart';
import '../../../business_operations/domain/entities/business_vertical_spec.dart';
import '../../../business_operations/presentation/widgets/vertical_bill_context_card.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import 'add_products_page.dart';
import 'bill_discount_page.dart';
import 'payment_collected_page.dart';
import '../../../parties/presentation/pages/select_party_page.dart';
import '../../domain/entities/bill_product_item.dart';
import '../../domain/entities/customer_selection.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../../../../core/di/injection_container.dart';
import '../../../dashboard/domain/entities/recent_bill.dart';
import '../../../dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../../dashboard/presentation/bloc/dashboard_event.dart';

/// Screen representing "Quick Counter Bill" (INV-2026-049 • 17 Sep 2026)
/// supporting Mobile, Tablet, and Desktop responsive layouts.
class QuickCounterBillPage extends StatefulWidget {
  final bool showBackButton;

  const QuickCounterBillPage({super.key, this.showBackButton = false});

  @override
  State<QuickCounterBillPage> createState() => _QuickCounterBillPageState();
}

class _QuickCounterBillPageState extends State<QuickCounterBillPage> {
  List<CosmeticsAdvisor> _cosmeticsAdvisors = const [];
  CosmeticsAdvisor? _selectedAdvisor;
  String? _loadedVerticalKey;
  BusinessOperationsSettings? _verticalSettings;
  final VerticalBillContextDraft _verticalBillDraft = VerticalBillContextDraft();

  @override
  void initState() {
    super.initState();
    _loadCosmeticsAdvisors();
  }

  BusinessVerticalSpec? _resolveActiveVerticalSpec(
    BuildContext context, {
    bool listen = false,
  }) {
    try {
      final accState = listen
          ? context.watch<AccountBloc>().state
          : context.read<AccountBloc>().state;
      if (accState is AccountLoadedState) {
        final prefs = accState.preferences;
        return BusinessVerticalCatalog.resolve(
          businessType: prefs.businessType,
          category: prefs.businessCategory,
          isCustomCategory: prefs.isCustomCategory,
        );
      }
    } catch (_) {}
    return null;
  }

  void _ensureVerticalSettingsLoaded(BusinessVerticalSpec spec) {
    if (_loadedVerticalKey == spec.key) return;
    _loadedVerticalKey = spec.key;
    InjectionContainer.businessOperationsStore.getSettings(spec).then((s) {
      if (!mounted || _loadedVerticalKey != spec.key) return;
      setState(() => _verticalSettings = s);
    }).catchError((_) {});
  }

  Future<void> _loadCosmeticsAdvisors() async {
    try {
      final advisors =
          await InjectionContainer.cosmeticsMetadataStore.getAdvisors();
      if (!mounted) return;
      setState(() => _cosmeticsAdvisors = advisors);
    } catch (_) {}
  }

  Future<void> _recordCosmeticsSaleMetadata(
    BuildContext context,
    QuickBillDraft draft,
  ) async {
    final catalogProducts = <String, ProductItem>{};
    for (final item in draft.products) {
      final prod = _findCatalogProduct(context, item.id);
      if (prod != null) {
        catalogProducts[item.id] = prod;
      }
    }
    try {
      final store = InjectionContainer.cosmeticsMetadataStore;
      final metas = await store.getAllProductMetas();

      if (_selectedAdvisor != null) {
        final brands = <String>{};
        final categories = <String>{};
        for (final item in draft.products) {
          if (item.effectiveQuantityMilli <= 0) continue;
          final brand = metas[item.id]?.brand.trim() ?? '';
          if (brand.isNotEmpty) brands.add(brand);
          final prod = catalogProducts[item.id];
          final cat = prod?.subCategory?.trim() ?? prod?.category.trim() ?? '';
          if (cat.isNotEmpty) categories.add(cat);
        }
        await store.saveInvoiceTag(
          CosmeticsInvoiceTag(
            invoiceNumber: draft.invoiceNumber,
            advisorName: _selectedAdvisor!.name,
            commissionPercent: _selectedAdvisor!.commissionPercent,
            totalAmount: draft.grandTotal,
            itemBrands: brands.toList(),
            itemCategories: categories.toList(),
            createdAt: draft.date,
          ),
        );
      }

      if (!draft.customer.isWalkIn && draft.customer.id.trim().isNotEmpty) {
        final records = <CosmeticsPurchaseShadeRecord>[];
        for (final item in draft.products) {
          if (item.isService || item.effectiveQuantityMilli <= 0) continue;
          final meta = metas[item.id];
          records.add(
            CosmeticsPurchaseShadeRecord(
              productId: item.id,
              productName: item.name,
              brand: meta?.brand ?? '',
              shadeName: meta?.shadeName ?? '',
              shadeHex: meta?.shadeHex ?? '',
              invoiceNumber: draft.invoiceNumber,
              purchasedAt: draft.date,
            ),
          );
        }
        if (records.isNotEmpty) {
          await store.appendPurchaseShadeRecords(
            partyId: draft.customer.id,
            records: records,
          );
        }
      }
    } catch (_) {}
  }

  void _openAddProducts(BuildContext context) {
    BusinessType? businessType;
    String? businessCategory;
    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        businessType = accountState.preferences.businessType;
        businessCategory = accountState.preferences.businessCategory;
      }
    } catch (_) {}

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<QuickBillBloc>()),
            BlocProvider.value(value: context.read<ProductsBloc>()),
          ],
          child: AddProductsPage(
            initialBusinessType: businessType,
            initialCategory: businessCategory,
            showBackButton: true,
            openedFromQuickBill: true,
          ),
        ),
      ),
    );
  }

  ProductItem? _findCatalogProduct(BuildContext context, String productId) {
    try {
      final prodState = context.read<ProductsBloc>().state;
      if (prodState is ProductsLoadedState) {
        for (final p in prodState.allProducts) {
          if (p.id == productId) return p;
        }
      }
    } catch (_) {}
    return null;
  }

  void _handleQuantityMilliChanged(
    BuildContext context,
    QuickBillDraft draft,
    String productId,
    int newQuantityMilli,
  ) {
    final matches = draft.products.where((p) => p.id == productId);
    if (matches.isNotEmpty) {
      final product = matches.first;
      final sanitizedMilli = newQuantityMilli < 0 ? 0 : newQuantityMilli;
      final catalogProduct = _findCatalogProduct(context, productId);
      if (catalogProduct != null &&
          !catalogProduct.isService &&
          sanitizedMilli > catalogProduct.effectiveStockMilli) {
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              catalogProduct.effectiveStockMilli <= 0
                  ? '${catalogProduct.name} is out of stock.'
                  : 'Only ${catalogProduct.formattedStockQuantity} ${catalogProduct.unit} of ${catalogProduct.name} in stock.',
            ),
            backgroundColor: AppColors.statusOverdueText,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }

      context.read<QuickBillBloc>().add(
        ChangeProductQuantityEvent(
          productId: productId,
          quantity: QuantityFormatter.toLegacyInt(
            sanitizedMilli,
            minimumOneIfPositive: true,
          ),
          quantityMilli: sanitizedMilli,
          productName: product.name,
          unitPrice: product.unitPrice,
          isService: product.isService,
          durationMinutes: product.durationMinutes,
          unit: product.unit,
        ),
      );
    }
  }

  Future<void> _promptDecimalQuantity(
    BuildContext context,
    QuickBillDraft draft,
    BillProductItem item,
  ) async {
    final catalogProduct = _findCatalogProduct(context, item.id);
    final caps = resolveInventoryCapabilities(
      context,
      isServiceItem: item.isService,
      listen: false,
    );
    if (!caps.allowFractionalQuantities || item.isService) return;
    final enteredMilli = await showDecimalQuantityDialog(
      context,
      itemName: item.name,
      unit: item.unit ?? catalogProduct?.unit ?? 'pcs',
      currentMilli: item.effectiveQuantityMilli,
      maxAvailableMilli: catalogProduct?.effectiveStockMilli,
      allowFractional: true,
    );
    if (enteredMilli == null || !context.mounted) return;
    _handleQuantityMilliChanged(context, draft, item.id, enteredMilli);
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<QuickBillBloc, QuickBillState>(
      listener: (context, state) {
        if (state is QuickBillErrorState) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${state.message}'),
              backgroundColor: AppColors.statusOverdueText,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (state is QuickBillLoadedState) {
          if (state.stockErrorMessage != null) {
            ScaffoldMessenger.of(context).hideCurrentSnackBar();
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(state.stockErrorMessage!),
                backgroundColor: AppColors.statusOverdueText,
                behavior: SnackBarBehavior.floating,
              ),
            );
          }
          if (state.isSavedSuccessfully) {
            try {
              context.read<ProductsBloc>().add(const LoadProductsEvent());
            } catch (_) {}
          }
        }
      },
      builder: (context, state) {
        if (state is QuickBillLoadingState || state is QuickBillInitialState) {
          return const Scaffold(
            backgroundColor: AppColors.scaffoldBackground,
            body: Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            ),
          );
        }

        if (state is QuickBillErrorState) {
          return Scaffold(
            backgroundColor: AppColors.scaffoldBackground,
            body: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.error_outline,
                    size: 48,
                    color: AppColors.statusOverdueText,
                  ),
                  const SizedBox(height: 16),
                  Text('Failed to load bill: ${state.message}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: () {
                      context.read<QuickBillBloc>().add(
                        const LoadQuickBillEvent(),
                      );
                    },
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }

        if (state is QuickBillLoadedState) {
          return Scaffold(
            backgroundColor: AppColors.scaffoldBackground,
            body: SafeArea(
              child: ResponsiveLayout(
                mobile: (ctx) => _buildMobileView(ctx, state),
                tablet: (ctx) =>
                    _buildTabletDesktopView(ctx, state, isDesktop: false),
                desktop: (ctx) =>
                    _buildTabletDesktopView(ctx, state, isDesktop: true),
              ),
            ),
            bottomNavigationBar: QuickBillBottomBar(
              isSaving: state.isSaving,
              onPreviewTap: () {
                _showPreviewDialog(context, state);
              },
              onCollectPaymentTap: () {
                _navigateToPaymentCollected(context, state);
              },
            ),
          );
        }

        return const SizedBox.shrink();
      },
    );
  }

  // Mobile View matching the Figma screenshot exactly
  Widget _buildMobileView(BuildContext context, QuickBillLoadedState state) {
    final draft = state.draft;
    final dateFormatted = DateFormat('d MMM yyyy').format(draft.date);

    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          // Top Header
          QuickBillHeader(
            invoiceNumber: draft.invoiceNumber,
            dateString: dateFormatted,
            showBackButton: widget.showBackButton,
            onBackTap: () => Navigator.of(context).maybePop(),
            onAvatarTap: () {
              Navigator.of(context)
                  .push(MaterialPageRoute(builder: (_) => const AccountPage()));
            },
          ),
          const SizedBox(height: 20),

          // Customer Selection Card
          CustomerSelectionCard(
            customer: draft.customer,
            onTap: () => _openCustomerSelection(context),
          ),
          _buildCosmeticsAdvisorCard(context),
          _buildVerticalContextSection(context),
          const SizedBox(height: 18),

          // Products Section
          ProductsSectionCard(
            products: draft.products,
            onAddChangeTap: () => _openAddProducts(context),
            onQuantityMilliChanged: (productId, quantityMilli) =>
                _handleQuantityMilliChanged(
                  context,
                  draft,
                  productId,
                  quantityMilli,
                ),
            onQuantityTap:
                resolveInventoryCapabilities(context).allowFractionalQuantities
                    ? (item) => _promptDecimalQuantity(context, draft, item)
                    : null,
          ),
          const SizedBox(height: 18),

          // Payment Method Selector
          PaymentMethodSelector(
            selectedMethod: draft.paymentMethod,
            paymentReference: draft.paymentReference,
            onMethodChanged: (method) {
              context.read<QuickBillBloc>().add(
                SelectPaymentMethodEvent(method),
              );
            },
            onPaymentReferenceChanged: (value) {
              context.read<QuickBillBloc>().add(
                UpdatePaymentDetailsEvent(paymentReference: value),
              );
            },
          ),
          const SizedBox(height: 22),

          // Calculation Summary Breakdown
          BillCalculationSummary(
            draft: draft,
            onAddDiscountTap: () {
              _showAddDiscountDialog(context);
            },
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  // Tablet & Desktop view with balanced 2-column layout
  Widget _buildTabletDesktopView(
    BuildContext context,
    QuickBillLoadedState state, {
    required bool isDesktop,
  }) {
    final draft = state.draft;
    final dateFormatted = DateFormat('d MMM yyyy').format(draft.date);

    return TabletConstrainedBody(
      maxWidth: isDesktop ? 1040 : 800,
      padding: EdgeInsets.symmetric(
        horizontal: isDesktop ? 32 : 24,
        vertical: 20,
      ),
      child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              QuickBillHeader(
                invoiceNumber: draft.invoiceNumber,
                dateString: dateFormatted,
                showBackButton: widget.showBackButton,
                onBackTap: () => Navigator.of(context).maybePop(),
                onAvatarTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AccountPage()),
                  );
                },
              ),
              const SizedBox(height: 24),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Left Column: Customer, Products & Payment Method
                  Expanded(
                    flex: isDesktop ? 6 : 5,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        CustomerSelectionCard(
                          customer: draft.customer,
                          onTap: () => _openCustomerSelection(context),
                        ),
                        _buildCosmeticsAdvisorCard(context),
                        _buildVerticalContextSection(context),
                        const SizedBox(height: 20),
                        ProductsSectionCard(
                          products: draft.products,
                          onAddChangeTap: () => _openAddProducts(context),
                          onQuantityMilliChanged: (productId, quantityMilli) =>
                              _handleQuantityMilliChanged(
                                context,
                                draft,
                                productId,
                                quantityMilli,
                              ),
                          onQuantityTap: resolveInventoryCapabilities(context)
                                  .allowFractionalQuantities
                              ? (item) =>
                                  _promptDecimalQuantity(context, draft, item)
                              : null,
                        ),
                        const SizedBox(height: 20),
                        PaymentMethodSelector(
                          selectedMethod: draft.paymentMethod,
                          paymentReference: draft.paymentReference,
                          onMethodChanged: (method) {
                            context.read<QuickBillBloc>().add(
                              SelectPaymentMethodEvent(method),
                            );
                          },
                          onPaymentReferenceChanged: (value) {
                            context.read<QuickBillBloc>().add(
                              UpdatePaymentDetailsEvent(paymentReference: value),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 24),

                  // Right Column: Summary Breakdown Card
                  Expanded(
                    flex: 4,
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
                          const Text(
                            'Summary & Calculations',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w700,
                              color: AppColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 18),
                          BillCalculationSummary(
                            draft: draft,
                            onAddDiscountTap: () {
                              _showAddDiscountDialog(context);
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 32),
            ],
          ),
        );
  }

  Future<void> _openCustomerSelection(BuildContext context) async {
    final selected = await Navigator.of(context).push<CustomerSelection>(
      MaterialPageRoute(builder: (_) => const SelectPartyPage()),
    );
    if (selected != null && context.mounted) {
      context.read<QuickBillBloc>().add(SelectCustomerEvent(selected));
    }
  }

  void _showAddDiscountDialog(BuildContext context) {
    final state = context.read<QuickBillBloc>().state;
    if (state is QuickBillLoadedState) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => BillDiscountPage(draft: state.draft)),
      );
    }
  }

  Future<void> _navigateToPaymentCollected(
    BuildContext context,
    QuickBillLoadedState state,
  ) async {
    if (state.isSaving || state.isSavedSuccessfully) return;

    final caps = resolveInventoryCapabilities(context, listen: false);
    final activeSpec = _resolveActiveVerticalSpec(context, listen: false);
    final verticalSettings = activeSpec != null
        ? (_verticalSettings ??
            await InjectionContainer.businessOperationsStore
                .getSettings(activeSpec))
        : null;
    if (!context.mounted) return;
    final strictExpiryBlock =
        (caps.trackExpiryAndBatches && caps.trackInventory) ||
            (verticalSettings?.blockExpiredBatchSales == true);

    for (final item in state.draft.products) {
      if (item.isService || item.effectiveQuantityMilli <= 0) continue;
      final catalogProduct = _findCatalogProduct(context, item.id);
      if (catalogProduct != null && !catalogProduct.isService) {
        if (strictExpiryBlock &&
            catalogProduct.hasExpiredBatch &&
            catalogProduct.activeBatchCount <= 1) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                '${catalogProduct.name} batch is expired and cannot be billed.',
              ),
              backgroundColor: AppColors.statusOverdueText,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
        if (item.effectiveQuantityMilli > catalogProduct.effectiveStockMilli) {
          ScaffoldMessenger.of(context).hideCurrentSnackBar();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                catalogProduct.effectiveStockMilli <= 0
                    ? '${catalogProduct.name} is out of stock.'
                    : 'Only ${catalogProduct.formattedStockQuantity} ${catalogProduct.unit} of ${catalogProduct.name} available in stock.',
              ),
              backgroundColor: AppColors.statusOverdueText,
              behavior: SnackBarBehavior.floating,
            ),
          );
          return;
        }
      }
    }

    if (activeSpec != null &&
        verticalSettings != null &&
        verticalSettings.requireRxForControlledItems) {
      final hasRxItem = await _cartHasControlledRxItem(state.draft.products);
      final rxProvided =
          (_verticalBillDraft.contextFields['rx_ref'] ?? '').trim().isNotEmpty ||
              (_verticalBillDraft.contextFields['doctor_name'] ?? '')
                  .trim()
                  .isNotEmpty;
      if (hasRxItem && !rxProvided) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).hideCurrentSnackBar();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text(
              'Doctor & Prescription (Rx) Ref is required for Schedule H / H1 / X items.',
            ),
            backgroundColor: AppColors.statusOverdueText,
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }
    if (!context.mounted) return;

    final resolvedRef = state.draft.paymentMethod == PaymentMethodType.credit
        ? null
        : PaymentReferenceGenerator.resolveOrGenerate(
            explicitReference: state.draft.paymentReference,
            method: state.draft.paymentMethod.name,
            paidAt: state.draft.date,
          );
    final resolvedDraft = resolvedRef != null
        ? state.draft.copyWith(paymentReference: resolvedRef)
        : state.draft;

    context.read<QuickBillBloc>().add(
      SaveAndShareBillEvent(
        paymentReference: resolvedRef,
        paymentNotes: resolvedDraft.paymentNotes,
      ),
    );

    // Save transaction to Recent Client Billing
    final recentBill = RecentBill(
      id: resolvedDraft.invoiceNumber,
      clientName: resolvedDraft.customer.name.trim().isEmpty
          ? 'Walk-in Customer'
          : resolvedDraft.customer.name,
      invoiceNumber: resolvedDraft.invoiceNumber.startsWith('#')
          ? resolvedDraft.invoiceNumber
          : '#${resolvedDraft.invoiceNumber}',
      date: resolvedDraft.date,
      amount: resolvedDraft.grandTotal,
      status: resolvedDraft.paymentMethod == PaymentMethodType.credit
          ? BillPaymentStatus.pending
          : BillPaymentStatus.paid,
    );

    try {
      InjectionContainer.dashboardRepository.addRecentBill(recentBill);
    } catch (_) {}

    try {
      context.read<DashboardBloc>().add(AddRecentBillEvent(recentBill));
    } catch (_) {}

    if (CosmeticsFeatureGate.isActiveForContext(context, listen: false)) {
      _recordCosmeticsSaleMetadata(context, resolvedDraft);
    } else if (activeSpec != null && verticalSettings != null) {
      _recordVerticalBillMetadata(activeSpec, verticalSettings, resolvedDraft);
    }

    BillingType billingType = BillingType.both;
    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        billingType = accountState.preferences.billingType;
      }
    } catch (_) {}

    DashboardBloc? dashboardBloc;
    try {
      dashboardBloc = context.read<DashboardBloc>();
    } catch (_) {}

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => MultiBlocProvider(
          providers: [
            BlocProvider.value(value: context.read<QuickBillBloc>()),
            BlocProvider.value(value: context.read<AccountBloc>()),
            if (dashboardBloc != null) BlocProvider.value(value: dashboardBloc),
          ],
          child: PaymentCollectedPage(
            draft: resolvedDraft,
            billingType: billingType,
          ),
        ),
      ),
    );
  }

  Widget _buildCosmeticsAdvisorCard(BuildContext context) {
    if (!CosmeticsFeatureGate.isActiveForContext(context, listen: true)) {
      return const SizedBox.shrink();
    }
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: Container(
        key: const ValueKey('quick_bill_cosmetics_advisor_card'),
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFFDF2F8),
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(color: const Color(0xFFFBCFE8)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Row(
              children: [
                Icon(
                  Icons.badge_outlined,
                  size: 17,
                  color: Color(0xFFBE185D),
                ),
                SizedBox(width: 6),
                Expanded(
                  child: Text(
                    'Beauty Advisor Attribution',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            if (_cosmeticsAdvisors.isEmpty)
              const Text(
                'No beauty advisors added yet. Add advisors in Cosmetics Manager to tag counter sales.',
                style: TextStyle(
                  fontSize: 12.5,
                  color: AppColors.textSecondary,
                ),
              )
            else
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  ChoiceChip(
                    label: const Text('Counter / None'),
                    selected: _selectedAdvisor == null,
                    onSelected: (_) => setState(() => _selectedAdvisor = null),
                  ),
                  ..._cosmeticsAdvisors.map((advisor) {
                    final selected = _selectedAdvisor?.id == advisor.id;
                    return ChoiceChip(
                      key: ValueKey('cosmetics_advisor_chip_${advisor.id}'),
                      label: Text(advisor.name),
                      selected: selected,
                      selectedColor: const Color(0xFFBE185D).withValues(
                        alpha: 0.14,
                      ),
                      onSelected: (_) => setState(
                        () => _selectedAdvisor = selected ? null : advisor,
                      ),
                    );
                  }),
                ],
              ),
          ],
        ),
      ),
    );
  }

  void _showPreviewDialog(BuildContext context, QuickBillLoadedState state) {
    String? storeName;
    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        storeName = accountState.profile.storeName;
      }
    } catch (_) {}

    showDialog(
      context: context,
      builder: (dialogCtx) => QuickBillPreviewDialog(
        draft: state.draft,
        storeName: storeName,
        onProceedToPay: () => _navigateToPaymentCollected(context, state),
      ),
    );
  }

  Future<bool> _cartHasControlledRxItem(List<BillProductItem> items) async {
    try {
      final allSpecs = await InjectionContainer.businessOperationsStore
          .getAllProductSpecs(verticalKey: 'pharmacy');
      for (final item in items) {
        if (item.effectiveQuantityMilli <= 0) continue;
        final schedule =
            (allSpecs[item.id]?.valueFor('drug_schedule') ?? '').toLowerCase();
        if (schedule.contains('schedule h') || schedule.contains('schedule x')) {
          return true;
        }
      }
    } catch (_) {}
    return false;
  }

  Future<void> _recordVerticalBillMetadata(
    BusinessVerticalSpec spec,
    BusinessOperationsSettings settings,
    QuickBillDraft draft,
  ) async {
    try {
      final fields = Map<String, String>.from(_verticalBillDraft.contextFields);
      if (spec.supportsOrderTokenCounter &&
          spec.tokenFieldKey != null &&
          settings.enableBillJobContext &&
          (fields[spec.tokenFieldKey!] ?? '').trim().isEmpty) {
        final nextNo =
            await InjectionContainer.businessOperationsStore.allocateNextToken(
          spec,
        );
        fields[spec.tokenFieldKey!] =
            spec.key == 'repair' ? 'JC-$nextNo' : '#$nextNo';
        if (mounted) {
          final refreshed = await InjectionContainer.businessOperationsStore
              .getSettings(spec);
          if (mounted) setState(() => _verticalSettings = refreshed);
        }
      }

      final cleanFields = <String, String>{};
      for (final entry in fields.entries) {
        final v = entry.value.trim();
        if (v.isNotEmpty) cleanFields[entry.key] = v;
      }

      final hasTeam = _verticalBillDraft.teamMemberName.trim().isNotEmpty;
      if (!hasTeam && cleanFields.isEmpty) return;

      final tag = VerticalBillTag(
        id: 'vtag_${draft.invoiceNumber}_${DateTime.now().microsecondsSinceEpoch}',
        verticalKey: spec.key,
        invoiceNumber: draft.invoiceNumber,
        partyId: draft.customer.isWalkIn ? null : draft.customer.id,
        customerName:
            draft.customer.isWalkIn ? 'Walk-in' : draft.customer.name,
        teamMemberName: _verticalBillDraft.teamMemberName.trim(),
        commissionPercent: _verticalBillDraft.commissionPercent,
        totalAmount: draft.grandTotal,
        contextFields: cleanFields,
        itemNames: draft.products
            .where((p) => p.effectiveQuantityMilli > 0)
            .map((p) => p.name)
            .toList(),
        createdAt: draft.date,
      );
      await InjectionContainer.businessOperationsStore.saveBillTag(tag);
      _verticalBillDraft.clear();
    } catch (_) {}
  }

  Widget _buildVerticalContextSection(BuildContext context) {
    if (CosmeticsFeatureGate.isActiveForContext(context, listen: true)) {
      return const SizedBox.shrink();
    }
    final spec = _resolveActiveVerticalSpec(context, listen: true);
    if (spec == null || spec.usesSpecializedCosmeticsModule) {
      return const SizedBox.shrink();
    }
    _ensureVerticalSettingsLoaded(spec);
    final settings = _verticalSettings ??
        BusinessOperationsSettings.defaultsForSpec(spec);
    return Padding(
      padding: const EdgeInsets.only(top: 14),
      child: VerticalBillContextCard(
        spec: spec,
        settings: settings,
        draft: _verticalBillDraft,
        onDraftChanged: () {},
      ),
    );
  }
}
