import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../bloc/billing_bloc.dart';
import '../bloc/billing_event.dart';
import '../bloc/billing_state.dart';
import '../widgets/billing_filter_chips.dart';
import '../widgets/billing_header.dart';
import '../widgets/billing_hero_amount.dart';
import '../widgets/billing_search_filter_bar.dart';
import '../widgets/billing_sort_bar.dart';
import '../widgets/invoice_group_list.dart';

import 'package:billx/features/invoice_preview/presentation/pages/invoice_details_page.dart';

import '../../../quick_bill/presentation/pages/add_products_page.dart';
import '../../../account/presentation/pages/account_page.dart';
import 'bill_filters_page.dart';
import 'empty_billing_page.dart';
import 'payment_history_page.dart';

/// Full responsive Billing screen for Mobile, Tablet, and Desktop.
class BillingPage extends StatefulWidget {
  final bool isZeroState;
  final bool showHeader;

  const BillingPage({
    super.key,
    this.isZeroState = false,
    this.showHeader = true,
  });

  @override
  State<BillingPage> createState() => _BillingPageState();
}

class _BillingPageState extends State<BillingPage> {
  final TextEditingController _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: BlocBuilder<BillingBloc, BillingState>(
        builder: (context, state) {
          if (state is BillingLoadingState) {
            return const Center(
              child: CircularProgressIndicator(color: AppColors.primaryBlue),
            );
          }

          if (state is BillingErrorState) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.error_outline,
                      color: Colors.redAccent,
                      size: 48,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      state.message,
                      style: AppTextStyles.cardSubtitle,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<BillingBloc>().add(
                          const LoadBillingDataEvent(),
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                      ),
                      child: const Text(
                        'Retry',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          if (state is BillingLoadedState) {
            if (widget.isZeroState || state.summary.totalInvoices == 0) {
              return EmptyBillingPage(
                showHeader: widget.showHeader,
                onAvatarTap: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(builder: (_) => const AccountPage()),
                  );
                },
                onNewBill: () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => const AddProductsPage(showBackButton: true),
                    ),
                  );
                },
              );
            }

            return RefreshIndicator(
              color: AppColors.primaryBlue,
              onRefresh: () async {
                context.read<BillingBloc>().add(const LoadBillingDataEvent());
              },
              child: ResponsiveLayout(
                mobile: (ctx) => _buildMobileView(ctx, state),
                tablet: (ctx) => _buildTabletView(ctx, state),
                desktop: (ctx) => _buildDesktopView(ctx, state),
              ),
            );
          }

          return const SizedBox.shrink();
        },
      ),
    );
  }

  // Mobile View matching the Figma screenshot exactly
  Widget _buildPaymentHistoryButton(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: OutlinedButton.icon(
        key: const ValueKey('billing_payment_history_btn'),
        onPressed: () {
          Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const PaymentHistoryPage()),
          );
        },
        icon: const Icon(Icons.history_rounded, size: 18),
        label: const Text('Payment History & Track ID'),
      ),
    );
  }

  Widget _buildMobileView(BuildContext context, BillingLoadedState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.showHeader) ...[
            const SizedBox(height: 6),
            // Header
            BillingHeader(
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

          // Hero Total Billed Amount
          BillingHeroAmount(summary: state.summary),
          const SizedBox(height: 14),
          _buildPaymentHistoryButton(context),
          const SizedBox(height: 14),

          // Search & Filter Tune Bar
          BillingSearchFilterBar(
            controller: _searchController,
            onSearchChanged: (query) {
              context.read<BillingBloc>().add(SearchInvoicesEvent(query));
            },
            onFilterTap: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const BillFiltersPage()),
              );
            },
          ),
          const SizedBox(height: 16),

          // Status Filter Chips: All, Paid, Pending, Overdue
          BillingFilterChips(
            summary: state.summary,
            activeStatus: state.activeStatusFilter,
            onStatusSelected: (status) {
              context.read<BillingBloc>().add(FilterByStatusEvent(status));
            },
          ),
          const SizedBox(height: 16),

          // Sort By Bar
          BillingSortBar(
            activeSortOption: state.activeSortOption,
            onSortSelected: (option) {
              context.read<BillingBloc>().add(ChangeSortOptionEvent(option));
            },
          ),
          const SizedBox(height: 12),

          // Grouped Invoices
          InvoiceGroupList(
            invoices: state.invoices,
            onInvoiceTap: (invoice) =>
                _openInvoicePreview(context, invoice.invoiceNumber),
          ),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  // Tablet View: Spacious adaptive layout
  Widget _buildTabletView(BuildContext context, BillingLoadedState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingTablet,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showHeader) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: BillingHeader(
                      onAvatarTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AccountPage()),
                        );
                      },
                    ),
                  ),
                  BillingHeroAmount(summary: state.summary),
                ],
              ),
              const SizedBox(height: 24),
            ] else ...[
              BillingHeroAmount(summary: state.summary),
              const SizedBox(height: 16),
            ],
            _buildPaymentHistoryButton(context),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  flex: 6,
                  child: BillingSearchFilterBar(
                    controller: _searchController,
                    onSearchChanged: (query) {
                      context.read<BillingBloc>().add(
                        SearchInvoicesEvent(query),
                      );
                    },
                    onFilterTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const BillFiltersPage(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 4,
                  child: BillingSortBar(
                    activeSortOption: state.activeSortOption,
                    onSortSelected: (option) {
                      context.read<BillingBloc>().add(
                        ChangeSortOptionEvent(option),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            BillingFilterChips(
              summary: state.summary,
              activeStatus: state.activeStatusFilter,
              onStatusSelected: (status) {
                context.read<BillingBloc>().add(FilterByStatusEvent(status));
              },
            ),
            const SizedBox(height: 16),
            InvoiceGroupList(
              invoices: state.invoices,
              onInvoiceTap: (invoice) =>
                  _openInvoicePreview(context, invoice.invoiceNumber),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  // Desktop View: Wide desktop layout with max constraint
  Widget _buildDesktopView(BuildContext context, BillingLoadedState state) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingDesktop,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (widget.showHeader) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Expanded(
                    child: BillingHeader(
                      onAvatarTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(builder: (_) => const AccountPage()),
                        );
                      },
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 20,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.background,
                      borderRadius: AppDimensions.borderRadiusLarge,
                      border: Border.all(color: AppColors.cardBorder),
                    ),
                    child: BillingHeroAmount(summary: state.summary),
                  ),
                ],
              ),
              const SizedBox(height: 28),
            ] else ...[
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 20,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: AppColors.background,
                  borderRadius: AppDimensions.borderRadiusLarge,
                  border: Border.all(color: AppColors.cardBorder),
                ),
                child: BillingHeroAmount(summary: state.summary),
              ),
              const SizedBox(height: 20),
            ],
            const SizedBox(height: 16),
            _buildPaymentHistoryButton(context),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  flex: 5,
                  child: BillingSearchFilterBar(
                    controller: _searchController,
                    onSearchChanged: (query) {
                      context.read<BillingBloc>().add(
                        SearchInvoicesEvent(query),
                      );
                    },
                    onFilterTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const BillFiltersPage(),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  flex: 5,
                  child: BillingFilterChips(
                    summary: state.summary,
                    activeStatus: state.activeStatusFilter,
                    onStatusSelected: (status) {
                      context.read<BillingBloc>().add(
                        FilterByStatusEvent(status),
                      );
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            BillingSortBar(
              activeSortOption: state.activeSortOption,
              onSortSelected: (option) {
                context.read<BillingBloc>().add(ChangeSortOptionEvent(option));
              },
            ),
            const SizedBox(height: 20),
            InvoiceGroupList(
              invoices: state.invoices,
              onInvoiceTap: (invoice) =>
                  _openInvoicePreview(context, invoice.invoiceNumber),
            ),
            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }

  void _openInvoicePreview(BuildContext context, String invoiceNumber) {
    final formatted = invoiceNumber.startsWith('#')
        ? 'INV-2026-${invoiceNumber.replaceAll('#', '')}'
        : invoiceNumber;
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => InvoiceDetailsPage(invoiceNumber: formatted),
      ),
    );
  }
}
