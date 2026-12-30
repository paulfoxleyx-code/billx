import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_event.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../../cosmetics/domain/services/cosmetics_demo_seed_service.dart';
import '../../../dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../../dashboard/presentation/bloc/dashboard_event.dart';
import '../../../parties/presentation/bloc/parties_bloc.dart';
import '../../../parties/presentation/bloc/parties_event.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import '../utils/product_excel_import_coordinator.dart';
import 'add_product_page.dart';

/// Screen displaying the Empty Products view (Screen 23)
/// with full responsive support for Mobile, Tablet, and Desktop.
class EmptyProductsPage extends StatelessWidget {
  final VoidCallback? onAddProduct;
  final VoidCallback? onImportExcel;
  final VoidCallback? onAvatarTap;
  final bool showBottomNav;
  final bool showHeader;

  const EmptyProductsPage({
    super.key,
    this.onAddProduct,
    this.onImportExcel,
    this.onAvatarTap,
    this.showBottomNav = false,
    this.showHeader = true,
  });

  bool _isServices(BuildContext context) {
    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        return accountState.preferences.businessType == BusinessType.services;
      }
    } catch (_) {}
    return false;
  }

  Future<void> _loadCosmeticsDemoData(BuildContext context) async {
    try {
      final accState = context.read<AccountBloc>().state;
      if (accState is AccountLoadedState &&
          !accState.preferences.inventoryCapabilitiesCustomized &&
          CosmeticsFeatureGate.isActiveForPrefs(accState.preferences)) {
        final recommended = InventoryCapabilities.defaultsFor(
          businessType: BusinessType.vendor,
          category: accState.preferences.businessCategory,
        );
        context.read<AccountBloc>().add(
              SavePreferencesEvent(
                accState.preferences.copyWith(
                  expiryAlertsEnabled: true,
                  inventoryCapabilities: recommended,
                ),
              ),
            );
      }
    } catch (_) {}

    final res = await CosmeticsDemoSeedService.seedDemoData(
      productsRepository: InjectionContainer.productsRepository,
      partiesRepository: InjectionContainer.partiesRepository,
      metadataStore: InjectionContainer.cosmeticsMetadataStore,
      dashboardRepository: InjectionContainer.dashboardRepository,
    );

    if (!context.mounted) return;
    try {
      context.read<ProductsBloc>().add(const LoadProductsEvent());
    } catch (_) {}
    try {
      context.read<PartiesBloc>().add(const LoadPartiesEvent());
    } catch (_) {}
    try {
      context.read<DashboardBloc>().add(const LoadDashboardDataEvent());
    } catch (_) {}

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            'Loaded Cosmetics demo (${res.productsAdded} SKUs, ${res.partiesAdded} CRM customers, ${res.tagsAdded} bills)',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildMobileView(context),
          tablet: (context) => _buildTabletView(context),
          desktop: (context) => _buildDesktopView(context),
        ),
      ),
      bottomNavigationBar: showBottomNav ? _buildBottomNav(context) : null,
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: _buildMainColumn(context),
    );
  }

  Widget _buildTabletView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingTablet,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 580,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildDesktopView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingDesktop,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 680,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildMainColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showHeader) ...[
          _buildHeader(context),
          const SizedBox(height: 32),
        ],
        _buildContentSection(context),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    final isServices = _isServices(context);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isServices ? 'Services' : 'Products',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                isServices
                    ? 'Start building your service catalogue'
                    : 'Start building your catalogue',
                style: AppTextStyles.greetingSubtitle.copyWith(fontSize: 14),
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
              onTap: onAvatarTap,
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

  Widget _buildContentSection(BuildContext context) {
    final isServices = _isServices(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isServices ? 'No services yet' : 'No products yet',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          isServices
              ? 'Add your first service with its service rate, duration and tax details.'
              : 'Add your first product with its selling price, unit, tax rate and available stock.',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            height: 1.45,
            color: const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 20),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F4FA),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(
            isServices
                ? 'Save services once to reuse them on every bill.'
                : 'Save products once to reuse them on every bill.',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13.5,
              color: const Color(0xFF334155),
              height: 1.4,
            ),
          ),
        ),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          height: 52,
          child: ElevatedButton(
            onPressed: onAddProduct ??
                () {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AddProductPage(
                        businessType: isServices ? BusinessType.services : BusinessType.vendor,
                      ),
                    ),
                  );
                },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              isServices ? '+ Add Service' : '+ Add Product',
              style: AppTextStyles.actionButtonText.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          height: 50,
          child: OutlinedButton.icon(
            key: const ValueKey('empty_products_import_excel_btn'),
            onPressed: onImportExcel ??
                () {
                  String? category;
                  try {
                    final accountState = context.read<AccountBloc>().state;
                    if (accountState is AccountLoadedState &&
                        accountState.preferences.businessCategory.isNotEmpty) {
                      category = accountState.preferences.businessCategory;
                    }
                  } catch (_) {}
                  ProductExcelImportCoordinator.openImportPage(
                    context,
                    isServiceOverride: isServices,
                    defaultCategoryOverride: category,
                  );
                },
            icon: const Icon(Icons.upload_file_outlined, size: 20),
            label: Text(
              isServices ? 'Import Services from Excel' : 'Import from Excel',
              style: AppTextStyles.actionButtonText.copyWith(
                color: AppColors.primaryBlue,
                fontWeight: FontWeight.w700,
                fontSize: 15,
              ),
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        if (!isServices &&
            CosmeticsFeatureGate.isActiveForContext(context, listen: true)) ...[
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 50,
            child: OutlinedButton.icon(
              key: const ValueKey('empty_products_load_cosmetics_demo_btn'),
              onPressed: () => _loadCosmeticsDemoData(context),
              icon: const Icon(Icons.auto_awesome, size: 19),
              label: Text(
                'Load Cosmetics Demo Data',
                style: AppTextStyles.actionButtonText.copyWith(
                  color: const Color(0xFFBE185D),
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
              style: OutlinedButton.styleFrom(
                foregroundColor: const Color(0xFFBE185D),
                backgroundColor: const Color(0xFFFDF2F8),
                side: const BorderSide(color: Color(0xFFF9A8D4), width: 1.5),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomNav(BuildContext context) {
    final isServices = _isServices(context);
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: _buildNavItem(icon: Icons.home_outlined, label: 'Home', isSelected: false),
            ),
            Expanded(
              child: _buildNavItem(icon: Icons.receipt_outlined, label: 'Billing', isSelected: false),
            ),
            Expanded(
              child: _buildCenterAddButton(context),
            ),
            Expanded(
              child: _buildNavItem(
                icon: isServices ? Icons.business_center_outlined : Icons.inventory_2_outlined,
                label: isServices ? 'Services' : 'Products',
                isSelected: true,
              ),
            ),
            Expanded(
              child: _buildNavItem(icon: Icons.people_outline, label: 'Parties', isSelected: false),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required IconData icon,
    required String label,
    required bool isSelected,
  }) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: isSelected ? const EdgeInsets.symmetric(horizontal: 16, vertical: 4) : EdgeInsets.zero,
          decoration: isSelected
              ? BoxDecoration(
                  color: const Color(0xFFEFF6FF),
                  borderRadius: BorderRadius.circular(16),
                )
              : null,
          child: Icon(
            icon,
            size: 24,
            color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF64748B),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF64748B),
          ),
        ),
      ],
    );
  }

  Widget _buildCenterAddButton(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: AppColors.actionAmber,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.add, color: Colors.white, size: 28),
        ),
        const SizedBox(height: 4),
        const Text(
          'Create Bill',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: Color(0xFF64748B),
          ),
        ),
      ],
    );
  }
}
