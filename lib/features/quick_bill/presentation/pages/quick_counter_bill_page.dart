import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../products/presentation/bloc/products_bloc.dart';
import '../bloc/quick_bill_bloc.dart';
import '../bloc/quick_bill_event.dart';
import '../bloc/quick_bill_state.dart';
import '../widgets/bill_calculation_summary.dart';
import '../widgets/customer_selection_card.dart';
import '../widgets/payment_method_selector.dart';
import '../widgets/products_section_card.dart';
import '../widgets/quick_bill_bottom_bar.dart';
import '../widgets/quick_bill_header.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/account_page.dart';
import 'add_products_page.dart';
import 'bill_discount_page.dart';
import 'payment_collected_page.dart';
import '../../../parties/presentation/pages/select_party_page.dart';
import '../../domain/entities/customer_selection.dart';
import '../../domain/entities/quick_bill_draft.dart';
import '../../../../core/di/injection_container.dart';
import '../../../dashboard/domain/entities/recent_bill.dart';
import '../../../dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../../dashboard/presentation/bloc/dashboard_event.dart';

/// Screen representing "Quick Counter Bill" (INV-2026-049 • 17 Sep 2026)
/// supporting Mobile, Tablet, and Desktop responsive layouts.
class QuickCounterBillPage extends StatelessWidget {
  final bool showBackButton;

  const QuickCounterBillPage({super.key, this.showBackButton = false});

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

  void _handleQuantityChanged(
    BuildContext context,
    QuickBillDraft draft,
    String productId,
    int newQuantity,
  ) {
    final matches = draft.products.where((p) => p.id == productId);
    if (matches.isNotEmpty) {
      final product = matches.first;
      context.read<QuickBillBloc>().add(
        ChangeProductQuantityEvent(
          productId: productId,
          quantity: newQuantity < 0 ? 0 : newQuantity,
          productName: product.name,
          unitPrice: product.unitPrice,
          isService: product.isService,
          durationMinutes: product.durationMinutes,
          unit: product.unit,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<QuickBillBloc, QuickBillState>(
      listener: (context, state) {
        if (state is QuickBillLoadedState && state.isSavedSuccessfully) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                'Bill saved & shared successfully!',
              ),
              backgroundColor: AppColors.statusPaidText,
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else if (state is QuickBillErrorState) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Error: ${state.message}'),
              backgroundColor: AppColors.statusOverdueText,
              behavior: SnackBarBehavior.floating,
            ),
          );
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
            showBackButton: showBackButton,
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
          const SizedBox(height: 18),

          // Products Section
          ProductsSectionCard(
            products: draft.products,
            onAddChangeTap: () => _openAddProducts(context),
            onQuantityChanged: (productId, quantity) =>
                _handleQuantityChanged(context, draft, productId, quantity),
          ),
          const SizedBox(height: 18),

          // Payment Method Selector
          PaymentMethodSelector(
            selectedMethod: draft.paymentMethod,
            onMethodChanged: (method) {
              context.read<QuickBillBloc>().add(
                SelectPaymentMethodEvent(method),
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

    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 1040 : 800),
        child: SingleChildScrollView(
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
                showBackButton: showBackButton,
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
                        const SizedBox(height: 20),
                        ProductsSectionCard(
                          products: draft.products,
                          onAddChangeTap: () => _openAddProducts(context),
                          onQuantityChanged: (productId, quantity) =>
                              _handleQuantityChanged(
                                context,
                                draft,
                                productId,
                                quantity,
                              ),
                        ),
                        const SizedBox(height: 20),
                        PaymentMethodSelector(
                          selectedMethod: draft.paymentMethod,
                          onMethodChanged: (method) {
                            context.read<QuickBillBloc>().add(
                              SelectPaymentMethodEvent(method),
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
        ),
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

  void _navigateToPaymentCollected(
    BuildContext context,
    QuickBillLoadedState state,
  ) {
    context.read<QuickBillBloc>().add(const SaveAndShareBillEvent());

    // Save transaction to Recent Client Billing
    final recentBill = RecentBill(
      id: state.draft.invoiceNumber,
      clientName: state.draft.customer.name.trim().isEmpty
          ? 'Walk-in Customer'
          : state.draft.customer.name,
      invoiceNumber: state.draft.invoiceNumber.startsWith('#')
          ? state.draft.invoiceNumber
          : '#${state.draft.invoiceNumber}',
      date: state.draft.date,
      amount: state.draft.grandTotal,
      status: state.draft.paymentMethod == PaymentMethodType.credit
          ? BillPaymentStatus.pending
          : BillPaymentStatus.paid,
    );

    try {
      InjectionContainer.dashboardRepository.addRecentBill(recentBill);
    } catch (_) {}

    try {
      context.read<DashboardBloc>().add(AddRecentBillEvent(recentBill));
    } catch (_) {}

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
            draft: state.draft,
            billingType: billingType,
          ),
        ),
      ),
    );
  }

  void _showPreviewDialog(BuildContext context, QuickBillLoadedState state) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: Text('Preview: ${state.draft.invoiceNumber}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Customer: ${state.draft.customer.name}'),
            const SizedBox(height: 8),
            Text('Items: ${state.draft.products.length}'),
            const SizedBox(height: 8),
            Text('Payment: ${state.draft.paymentMethod.name.toUpperCase()}'),
            const SizedBox(height: 8),
            Text(
              'Grand Total: ₹${state.draft.grandTotal.toStringAsFixed(2)}',
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogCtx).pop(),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}
