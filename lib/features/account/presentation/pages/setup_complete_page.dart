import 'package:flutter/material.dart';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../quick_bill/presentation/pages/add_products_page.dart';
import '../../../products/presentation/pages/add_product_page.dart';
import '../../../products/presentation/utils/product_excel_import_coordinator.dart';
import '../../../dashboard/presentation/pages/main_navigation_shell.dart';
import '../../../parties/presentation/pages/add_party_page.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../../domain/entities/onboarding_preferences.dart';

/// Screen displaying the Setup Complete view (Screen 21)
/// with full responsive support for Mobile, Tablet, and Desktop.
class SetupCompletePage extends StatelessWidget {
  final String ownerName;
  final String businessName;
  final BusinessType? businessType;
  final String? businessCategory;
  final VoidCallback? onAddProducts;
  final VoidCallback? onAddClient;
  final VoidCallback? onCreateFirstBill;
  final VoidCallback? onOpenHome;

  const SetupCompletePage({
    super.key,
    this.ownerName = '',
    this.businessName = '',
    this.businessType,
    this.businessCategory,
    this.onAddProducts,
    this.onAddClient,
    this.onCreateFirstBill,
    this.onOpenHome,
  });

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
      bottomNavigationBar: _buildBottomBar(context),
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
    BusinessType resolvedBusinessType = businessType ?? BusinessType.vendor;
    String resolvedCategory = businessCategory ?? '';
    bool resolvedIsCustom = false;

    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        resolvedBusinessType =
            businessType ?? accountState.preferences.businessType;
        resolvedCategory =
            businessCategory ?? accountState.preferences.businessCategory;
        resolvedIsCustom = accountState.preferences.isCustomCategory;
      }
    } catch (_) {
      // In standalone tests where AccountBloc may not be in tree
    }

    final isServices = resolvedBusinessType == BusinessType.services;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context),
        const SizedBox(height: 28),
        _buildWelcomeHeading(),
        const SizedBox(height: 28),
        _buildStepItem(
          title: isServices ? '1. Add your services' : '1. Add your products',
          subtitle: isServices
              ? 'Save service rates, duration and staff'
              : 'Save prices, units and stock',
          onTap: onAddProducts ??
              () async {
                final product = await Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AddProductPage(
                      businessType: resolvedBusinessType,
                      category: resolvedCategory.isNotEmpty
                          ? resolvedCategory
                          : null,
                      isCustomCategory: resolvedIsCustom,
                    ),
                  ),
                );
                if (product != null && context.mounted) {
                  Navigator.of(context).push(
                    MaterialPageRoute(
                      builder: (_) => AddProductsPage(
                        showBackButton: true,
                        initialBusinessType: resolvedBusinessType,
                        initialCategory: resolvedCategory.isNotEmpty
                            ? resolvedCategory
                            : null,
                        isCustomCategory: resolvedIsCustom,
                      ),
                    ),
                  );
                }
              },
        ),
        const SizedBox(height: 10),
        Align(
          alignment: Alignment.centerLeft,
          child: TextButton.icon(
            key: const ValueKey('setup_complete_import_excel_btn'),
            onPressed: () {
              ProductExcelImportCoordinator.openImportPage(
                context,
                isServiceOverride: isServices,
                defaultCategoryOverride: resolvedCategory.isNotEmpty
                    ? resolvedCategory
                    : null,
              );
            },
            icon: const Icon(Icons.upload_file_outlined, size: 18),
            label: Text(
              isServices
                  ? 'Or import services from Excel (.xlsx / .csv)'
                  : 'Or import product list from Excel (.xlsx / .csv)',
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
            style: TextButton.styleFrom(
              foregroundColor: AppColors.primaryBlue,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              backgroundColor: const Color(0xFFEFF6FF),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
        const SizedBox(height: 16),
        _buildStepItem(
          title: '2. Add a client',
          subtitle: 'Save their contact and billing details',
          onTap: onAddClient ??
              () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddPartyPage()),
                );
              },
        ),
        const SizedBox(height: 16),
        const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
        const SizedBox(height: 16),
        _buildStepItem(
          title: '3. Create your first bill',
          subtitle: 'Choose items, review and share',
          onTap: onCreateFirstBill ??
              () {
                Navigator.of(context).push(
                  MaterialPageRoute(
                    builder: (_) => AddProductsPage(
                      showBackButton: true,
                      initialBusinessType: resolvedBusinessType,
                      initialCategory: resolvedCategory.isNotEmpty
                          ? resolvedCategory
                          : null,
                      isCustomCategory: resolvedIsCustom,
                    ),
                  ),
                );
              },
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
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
                'Setup Complete',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Your business is ready',
                style: AppTextStyles.greetingSubtitle.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildWelcomeHeading() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ownerName.isNotEmpty ? 'Welcome, $ownerName' : 'Welcome',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          businessName.isNotEmpty
              ? '$businessName is ready for its first invoice.'
              : 'Your business is ready for its first invoice.',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            color: const Color(0xFF334155),
          ),
        ),
      ],
    );
  }

  Widget _buildStepItem({
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: AppTextStyles.cardSubtitle.copyWith(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const Icon(
            Icons.chevron_right,
            color: Color(0xFF64748B),
            size: 22,
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SafeArea(
        top: false,
        child: ResponsiveScaler.centeredContainer(
          context: context,
          maxWidth: context.isDesktop ? 700 : 580,
          child: SizedBox(
            width: double.infinity,
            height: 50,
            child: ElevatedButton(
              onPressed: onOpenHome ??
                  () {
                    try {
                      InjectionContainer.preferencesLocalDataSource
                          .setOnboardingStep(OnboardingStep.completed);
                    } catch (_) {}
                    try {
                      final bloc = context.read<AccountBloc>();
                      bloc.add(const SetAuthStatusEvent(true));
                      final accountState = bloc.state;
                      if (accountState is AccountLoadedState) {
                        bloc.add(
                          SavePreferencesEvent(
                            accountState.preferences.copyWith(
                              isOnboardingCompleted: true,
                            ),
                          ),
                        );
                      } else {
                        InjectionContainer.preferencesLocalDataSource
                            .getPreferences()
                            .then((prefs) {
                          bloc.add(
                            SavePreferencesEvent(
                              prefs.copyWith(isOnboardingCompleted: true),
                            ),
                          );
                        });
                      }
                    } catch (_) {
                      // In case AccountBloc is not in scope during tests
                    }
                    Navigator.of(context).pushAndRemoveUntil(
                      MaterialPageRoute(
                        builder: (_) => const MainNavigationShell(
                          showFormatSetupPopup: true,
                        ),
                      ),
                      (route) => false,
                    );
                  },
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Text(
                'Open Home',
                style: AppTextStyles.actionButtonText.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 15,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
