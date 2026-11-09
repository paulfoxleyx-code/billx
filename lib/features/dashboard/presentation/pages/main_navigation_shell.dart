import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/screen_size.dart';
import 'package:billx/features/billing/presentation/pages/billing_page.dart';
import 'package:billx/features/parties/presentation/pages/parties_page.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/account_page.dart';
import '../widgets/main_navigation_app_bar.dart';
import 'dashboard_page.dart';

import '../../../../core/services/app_permission_service.dart';

/// Navigation shell supporting adaptive bottom dock for mobile
/// and adaptive side navigation rail for tablet/desktop.
class MainNavigationShell extends StatefulWidget {
  final bool showFormatSetupPopup;
  final int initialIndex;

  const MainNavigationShell({
    super.key,
    this.showFormatSetupPopup = false,
    this.initialIndex = 0,
  });

  @override
  State<MainNavigationShell> createState() => _MainNavigationShellState();
}

class _MainNavigationShellState extends State<MainNavigationShell> {
  late int _currentIndex;

  late final List<Widget> _pages;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pages = [
      DashboardPage(
        showHeader: false,
        showFormatPopup: widget.showFormatSetupPopup,
      ),
      const BillingPage(showHeader: false),
      const AddProductsPage(showBackButton: false, showHeader: false),
      const ProductsPage(showHeader: false),
      const PartiesPage(showHeader: false),
    ];

    WidgetsBinding.instance.addPostFrameCallback((_) {
      AppPermissionService.checkAndPromptFirstLaunchPermissions(context);
    });
  }

  @override
  Widget build(BuildContext context) {
    if (context.isDesktop || context.isTablet) {
      return _buildDesktopTabletLayout(context);
    }
    return _buildMobileLayout(context);
  }

  void _navigateToAccount(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const AccountPage()),
    );
  }

  bool _isServices(BuildContext context) {
    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        return accountState.preferences.businessType == BusinessType.services;
      }
    } catch (_) {}
    return false;
  }

  // Mobile layout with bottom navigation dock
  Widget _buildMobileLayout(BuildContext context) {
    final isServices = _isServices(context);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: MainNavigationAppBar(
        currentIndex: _currentIndex,
        onAvatarTap: () => _navigateToAccount(context),
      ),
      body: _pages[_currentIndex],
      bottomNavigationBar: _buildMobileBottomNav(isServices),
    );
  }

  void _onTabSelected(int index) {
    if (_currentIndex == index) return;
    setState(() {
      _currentIndex = index;
      _pages[0] = const DashboardPage(
        showHeader: false,
        showFormatPopup: false,
      );
    });
  }

  // Tablet & Desktop layout with side navigation rail
  Widget _buildDesktopTabletLayout(BuildContext context) {
    final isServices = _isServices(context);
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
        child: Row(
          children: [
            LayoutBuilder(
              builder: (context, constraints) {
                return SingleChildScrollView(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(minHeight: constraints.maxHeight),
                    child: IntrinsicHeight(
                      child: NavigationRail(
                        selectedIndex: _currentIndex,
                        onDestinationSelected: _onTabSelected,
                        backgroundColor: AppColors.background,
                        labelType: NavigationRailLabelType.all,
                        leading: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20.0),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: AppColors.actionAmber,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.receipt_long,
                              color: Colors.white,
                              size: 24,
                            ),
                          ),
                        ),
                        selectedIconTheme: const IconThemeData(color: AppColors.primaryBlue),
                        unselectedIconTheme: const IconThemeData(color: AppColors.textSecondary),
                        selectedLabelTextStyle: AppTextStyles.navLabel.copyWith(
                          color: AppColors.primaryBlue,
                          fontWeight: FontWeight.w700,
                        ),
                        unselectedLabelTextStyle: AppTextStyles.navLabel.copyWith(
                          color: AppColors.textSecondary,
                        ),
                        destinations: [
                          const NavigationRailDestination(
                            icon: Icon(Icons.home_outlined),
                            selectedIcon: Icon(Icons.home),
                            label: Text('Home'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.receipt_long_outlined),
                            selectedIcon: Icon(Icons.receipt_long),
                            label: Text('Billing'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.add_circle_outline),
                            selectedIcon: Icon(Icons.add_circle),
                            label: Text('Create Bill'),
                          ),
                          NavigationRailDestination(
                            icon: Icon(isServices ? Icons.business_center_outlined : Icons.inventory_2_outlined),
                            selectedIcon: Icon(isServices ? Icons.business_center : Icons.inventory_2),
                            label: Text(isServices ? 'Services' : 'Products'),
                          ),
                          const NavigationRailDestination(
                            icon: Icon(Icons.people_outline),
                            selectedIcon: Icon(Icons.people),
                            label: Text('Parties'),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
            const VerticalDivider(thickness: 1, width: 1, color: AppColors.cardBorder),
            Expanded(
              child: Scaffold(
                backgroundColor: AppColors.scaffoldBackground,
                appBar: MainNavigationAppBar(
                  currentIndex: _currentIndex,
                  isDesktopTablet: true,
                  onAvatarTap: () => _navigateToAccount(context),
                ),
                body: _pages[_currentIndex],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMobileBottomNav(bool isServices) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(
          top: BorderSide(
            color: Color(0xFFE2E8F0),
            width: 1,
          ),
        ),
      ),
      padding: const EdgeInsets.only(top: 8.0, bottom: 12.0),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Home Tab
            Expanded(
              child: _buildNavItem(
                index: 0,
                icon: Icons.home_outlined,
                activeIcon: Icons.home,
                label: 'Home',
                hasPillIndicator: true,
              ),
            ),

            // Billing Tab
            Expanded(
              child: _buildNavItem(
                index: 1,
                icon: Icons.receipt_long_outlined,
                activeIcon: Icons.receipt_long,
                label: 'Billing',
              ),
            ),

            // Create Bill Center Action
            Expanded(
              child: _buildCenterActionButton(),
            ),

            // Products / Services Tab
            Expanded(
              child: _buildNavItem(
                index: 3,
                icon: isServices ? Icons.business_center_outlined : Icons.inventory_2_outlined,
                activeIcon: isServices ? Icons.business_center : Icons.inventory_2,
                label: isServices ? 'Services' : 'Products',
              ),
            ),

            // Parties Tab
            Expanded(
              child: _buildNavItem(
                index: 4,
                icon: Icons.people_outline,
                activeIcon: Icons.people,
                label: 'Parties',
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required IconData icon,
    required IconData activeIcon,
    required String label,
    bool hasPillIndicator = true,
  }) {
    final isSelected = _currentIndex == index;

    return InkWell(
      onTap: () => _onTabSelected(index),
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 2.0, vertical: 4.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isSelected && hasPillIndicator)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueLight,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Icon(
                  activeIcon,
                  color: AppColors.primaryBlue,
                  size: 22,
                ),
              )
            else
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Icon(
                  isSelected ? activeIcon : icon,
                  color: isSelected ? AppColors.primaryBlue : AppColors.textSecondary,
                  size: 24,
                ),
              ),
            const SizedBox(height: 2),
            Text(
              label,
              style: AppTextStyles.navLabel.copyWith(
                color: isSelected ? AppColors.primaryBlue : AppColors.textSecondary,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterActionButton() {
    return InkWell(
      onTap: () => _onTabSelected(2),
      borderRadius: BorderRadius.circular(999),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: const BoxDecoration(
              color: AppColors.actionAmber,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Color(0x330F3E99),
                  offset: Offset(0, 4),
                  blurRadius: 10,
                ),
              ],
            ),
            child: const Icon(
              Icons.add,
              color: Colors.white,
              size: 28,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            'Create Bill',
            style: AppTextStyles.navLabel.copyWith(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
