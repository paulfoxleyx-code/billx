import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../widgets/account_footer.dart';
import '../widgets/account_menu_item_tile.dart';
import '../widgets/logout_tile.dart';
import '../widgets/profile_hero_card.dart';
import 'edit_profile_page.dart';
import 'app_settings_page.dart';
import 'confirm_logout_page.dart';
import 'my_details_page.dart';
import 'my_logo_page.dart';
import 'payment_details_page.dart';
import 'quote_generation_page.dart';

/// Fully responsive Account & Settings screen for Mobile, Tablet, and Desktop.
class AccountPage extends StatelessWidget {
  const AccountPage({super.key});

  void _openEditProfile(BuildContext context, UserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<AccountBloc>(),
          child: EditProfilePage(profile: profile),
        ),
      ),
    );
  }

  void _openMyDetails(BuildContext context, UserProfile profile) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<AccountBloc>(),
          child: MyDetailsPage(profile: profile),
        ),
      ),
    );
  }

  void _openPaymentDetails(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const PaymentDetailsPage()),
    );
  }

  void _openQuoteGeneration(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const QuoteGenerationPage()),
    );
  }

  void _openMyLogo(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(builder: (_) => const MyLogoPage()),
    );
  }

  void _openAppSettings(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<AccountBloc>(),
          child: const AppSettingsPage(),
        ),
      ),
    );
  }

  void _openConfirmLogout(BuildContext context, {UserProfile? profile}) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BlocProvider.value(
          value: context.read<AccountBloc>(),
          child: ConfirmLogoutPage(
            businessName: profile?.storeName ?? 'Ananya Stores',
            email: profile?.email ?? 'ananya@example.com',
          ),
        ),
      ),
    );
  }

  void _showInfoSnackBar(BuildContext context, String title) {
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('$title settings coming soon'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    UserProfile? currentProfile;
    try {
      final state = context.watch<AccountBloc>().state;
      if (state is AccountLoadedState) {
        currentProfile = state.profile;
      }
    } catch (_) {}

    final activeProfile = currentProfile;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: CommonAppBar(
        title: 'Account',
        subtitle: 'Your business, your way',
        showBackButton: true,
        onBackTap: () => Navigator.of(context).maybePop(),
        isEditProfileAction: true,
        onEditProfile: activeProfile != null
            ? () => _openEditProfile(context, activeProfile)
            : null,
      ),
      body: SafeArea(
        top: false,
        child: BlocConsumer<AccountBloc, AccountState>(
          listener: (context, state) {
            if (state is AccountLoadedState && state.userMessage != null) {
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
            if (state is AccountLoadingState || state is AccountInitialState) {
              return const Center(
                child: CircularProgressIndicator(color: AppColors.primaryBlue),
              );
            }

            if (state is AccountErrorState) {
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
                    Text('Failed to load account: ${state.message}'),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: () {
                        context.read<AccountBloc>().add(
                              const LoadAccountEvent(),
                            );
                      },
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              );
            }

            if (state is AccountLoadedState) {
              final profile = state.profile;
              return RefreshIndicator(
                color: AppColors.primaryBlue,
                onRefresh: () async {
                  context.read<AccountBloc>().add(const LoadAccountEvent());
                },
                child: ResponsiveLayout(
                  mobile: (ctx) => _buildMobileView(ctx, profile),
                  tablet: (ctx) => _buildTabletDesktopView(ctx, profile, isDesktop: false),
                  desktop: (ctx) => _buildTabletDesktopView(ctx, profile, isDesktop: true),
                ),
              );
            }

            return const SizedBox.shrink();
          },
        ),
      ),
    );
  }

  // Mobile View matching the Figma screenshot 1:1
  Widget _buildMobileView(BuildContext context, UserProfile profile) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          // Profile Hero Avatar, Name & Edit
          ProfileHeroCard(
            profile: profile,
            onEditProfile: () => _openEditProfile(context, profile),
          ),
          const SizedBox(height: 32),

          // Settings Menu Items
          AccountMenuItemTile(
            icon: Icons.person_outline,
            title: 'My Details',
            onTap: () => _openMyDetails(context, profile),
          ),
          AccountMenuItemTile(
            icon: Icons.phone_outlined,
            title: 'My Contact Details',
            onTap: () => _showInfoSnackBar(context, 'My Contact Details'),
          ),
          AccountMenuItemTile(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Payment Details',
            onTap: () => _openPaymentDetails(context),
          ),
          AccountMenuItemTile(
            icon: Icons.bookmark_border,
            title: 'Quote Generation',
            onTap: () => _openQuoteGeneration(context),
          ),
          AccountMenuItemTile(
            icon: Icons.image_outlined,
            title: 'My Logo',
            onTap: () => _openMyLogo(context),
          ),
          AccountMenuItemTile(
            icon: Icons.settings_outlined,
            title: 'App Settings',
            onTap: () => _openAppSettings(context),
          ),
          const SizedBox(height: 12),

          // Log out Tile
          LogoutTile(
            onLogout: () => _openConfirmLogout(context, profile: profile),
          ),
          const SizedBox(height: 48),

          // SM BillX Footer Branding
          const Center(child: AccountFooter()),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  // Tablet & Desktop 2-column balanced layout (following PartiesPage and ProductsPage pattern)
  Widget _buildTabletDesktopView(
    BuildContext context,
    UserProfile profile, {
    required bool isDesktop,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 1040 : 820,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Profile Hero Card & Logout Tile
              Expanded(
                flex: isDesktop ? 5 : 5,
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
                      ProfileHeroCard(
                        profile: profile,
                        onEditProfile: () => _openEditProfile(context, profile),
                      ),
                      const SizedBox(height: 24),
                      const Divider(color: AppColors.cardBorder),
                      const SizedBox(height: 12),
                      LogoutTile(
                        onLogout: () => _openConfirmLogout(context, profile: profile),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 24),

              // Right Column: Settings Menu Items & Footer
              Expanded(
                flex: isDesktop ? 6 : 6,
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
                      Text(
                        'Settings & Preferences',
                        style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 18),
                      ),
                      const SizedBox(height: 16),
                      AccountMenuItemTile(
                        icon: Icons.person_outline,
                        title: 'My Details',
                        onTap: () => _openMyDetails(context, profile),
                      ),
                      AccountMenuItemTile(
                        icon: Icons.phone_outlined,
                        title: 'My Contact Details',
                        onTap: () => _showInfoSnackBar(context, 'My Contact Details'),
                      ),
                      AccountMenuItemTile(
                        icon: Icons.account_balance_wallet_outlined,
                        title: 'Payment Details',
                        onTap: () => _openPaymentDetails(context),
                      ),
                      AccountMenuItemTile(
                        icon: Icons.bookmark_border,
                        title: 'Quote Generation',
                        onTap: () => _openQuoteGeneration(context),
                      ),
                      AccountMenuItemTile(
                        icon: Icons.image_outlined,
                        title: 'My Logo',
                        onTap: () => _openMyLogo(context),
                      ),
                      AccountMenuItemTile(
                        icon: Icons.settings_outlined,
                        title: 'App Settings',
                        onTap: () => _openAppSettings(context),
                      ),
                      const SizedBox(height: 24),
                      const Center(child: AccountFooter()),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
