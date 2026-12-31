import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/account_page.dart';

/// Global unified top AppBar used across the app screens and bottom navigation.
/// Dynamically updates title, subtitle, back navigation, and right-hand profile/edit actions.
class CommonAppBar extends StatelessWidget implements PreferredSizeWidget {
  final int? currentIndex;
  final String? title;
  final String? subtitle;
  final bool showBackButton;
  final VoidCallback? onBackTap;
  final VoidCallback? onAvatarTap;
  final VoidCallback? onEditProfile;
  final bool isEditProfileAction;
  final Widget? action;
  final List<Widget>? actions;
  final bool? showAvatar;
  final bool isDesktopTablet;
  final double height;
  final Color? backgroundColor;

  const CommonAppBar({
    super.key,
    this.currentIndex,
    this.title,
    this.subtitle,
    this.showBackButton = false,
    this.onBackTap,
    this.onAvatarTap,
    this.onEditProfile,
    this.isEditProfileAction = false,
    this.action,
    this.actions,
    this.showAvatar,
    this.isDesktopTablet = false,
    this.height = 68.0,
    this.backgroundColor,
  });

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final mediaQuery = MediaQuery.of(context);
    final isDesktopTabletLayout = isDesktopTablet || mediaQuery.size.width >= 600;

    String resolvedTitle = title ?? 'Your Store';
    String resolvedSubtitle = subtitle ?? 'Good morning';
    String avatarInitials = 'YS';
    bool isServices = false;

    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        isServices = accountState.preferences.businessType == BusinessType.services;
        if (title == null && accountState.profile.storeName.isNotEmpty) {
          resolvedTitle = accountState.profile.storeName;
        }
        if (subtitle == null) {
          if (accountState.profile.name.isNotEmpty) {
            resolvedSubtitle = 'Good morning, ${accountState.profile.name}';
          } else {
            resolvedSubtitle = 'Good morning';
          }
        }
        if (accountState.profile.initials.isNotEmpty) {
          avatarInitials = accountState.profile.initials;
        } else if (resolvedTitle != 'Your Store' && resolvedTitle.isNotEmpty) {
          avatarInitials = resolvedTitle.substring(0, 1).toUpperCase();
        }
      }
    } catch (_) {
      // Fallback defaults when AccountBloc is not in tree
    }

    if (currentIndex != null) {
      switch (currentIndex!) {
        case 0:
          resolvedTitle = title ?? (isServices ? 'Add Services' : 'Add Products');
          resolvedSubtitle = subtitle ??
              (isServices
                  ? 'Search or pick favorites to add to this order'
                  : 'Search, scan, or pick favorites to add to this order');
          break;
        case 1:
          resolvedTitle = title ?? 'Billing';
          resolvedSubtitle = subtitle ?? 'All your invoices, in one place';
          break;
        case 2:
          resolvedTitle = title ?? (isServices ? 'Services' : 'Products');
          resolvedSubtitle = subtitle ??
              (isServices
                  ? 'Your service catalogue, always handy'
                  : 'Your catalogue, always handy');
          break;
        case 3:
          resolvedTitle = title ?? 'Parties';
          resolvedSubtitle = subtitle ?? 'Clients & their balances';
          break;
        case 4:
          // Dashboard uses merchant store name & greeting
          break;
      }
    }

    final hasBack = showBackButton || onBackTap != null;

    return AppBar(
      backgroundColor: backgroundColor ?? AppColors.scaffoldBackground,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      automaticallyImplyLeading: false,
      toolbarHeight: height,
      leadingWidth: hasBack ? (isDesktopTabletLayout ? 48.0 : 40.0) : null,
      leading: hasBack
          ? Padding(
              padding: EdgeInsets.only(left: isDesktopTabletLayout ? 16.0 : 8.0),
              child: IconButton(
                icon: const Icon(
                  Icons.chevron_left,
                  size: 28,
                  color: AppColors.textPrimary,
                ),
                padding: EdgeInsets.zero,
                constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
                onPressed: onBackTap ?? () => Navigator.of(context).maybePop(),
                tooltip: 'Back',
              ),
            )
          : null,
      titleSpacing: hasBack ? 6.0 : (isDesktopTabletLayout ? 24.0 : 16.0),
      title: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            resolvedTitle,
            style: AppTextStyles.storeTitle.copyWith(
              fontSize: isDesktopTabletLayout ? 26 : 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.5,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            resolvedSubtitle,
            style: AppTextStyles.greetingSubtitle.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w500,
              color: AppColors.textSecondary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
      actions: _buildActions(context, avatarInitials, isDesktopTabletLayout),
    );
  }

  List<Widget> _buildActions(
    BuildContext context,
    String avatarInitials,
    bool isDesktopTabletLayout,
  ) {
    if (actions != null) {
      return actions!;
    }
    if (action != null) {
      return [
        Padding(
          padding: EdgeInsets.only(right: isDesktopTabletLayout ? 24.0 : 16.0),
          child: action!,
        ),
      ];
    }
    // When on Account / Profile screen, do NOT set the account option.
    // Instead, the profile icon is set to Edit Profile.
    if (isEditProfileAction || onEditProfile != null) {
      return [
        Padding(
          padding: EdgeInsets.only(right: isDesktopTabletLayout ? 24.0 : 16.0),
          child: Tooltip(
            message: 'Edit profile',
            child: InkWell(
              key: const Key('appbar_edit_profile_action'),
              onTap: onEditProfile,
              borderRadius: BorderRadius.circular(999),
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: AppColors.iconBgBlue,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.cardBorder,
                        width: 1,
                      ),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      avatarInitials,
                      style: AppTextStyles.avatarText.copyWith(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: AppColors.primaryBlue,
                      ),
                    ),
                  ),
                  Positioned(
                    right: -1,
                    bottom: -1,
                    child: Container(
                      padding: const EdgeInsets.all(3.5),
                      decoration: BoxDecoration(
                        color: AppColors.primaryBlue,
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white,
                          width: 1.5,
                        ),
                      ),
                      child: const Icon(
                        Icons.edit,
                        size: 11,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ];
    }
    final bool shouldShowAvatar = showAvatar ?? (currentIndex != null);
    if (shouldShowAvatar) {
      return [
        Padding(
          padding: EdgeInsets.only(right: isDesktopTabletLayout ? 24.0 : 16.0),
          child: Tooltip(
            message: 'Account',
            child: InkWell(
              onTap: onAvatarTap ??
                  () {
                    Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => const AccountPage()),
                    );
                  },
              borderRadius: BorderRadius.circular(999),
              child: Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.iconBgBlue,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: AppColors.cardBorder,
                    width: 1,
                  ),
                ),
                alignment: Alignment.center,
                child: Text(
                  avatarInitials,
                  style: AppTextStyles.avatarText.copyWith(
                    fontWeight: FontWeight.w700,
                    fontSize: 14,
                    color: AppColors.primaryBlue,
                  ),
                ),
              ),
            ),
          ),
        ),
      ];
    }
    return const [];
  }
}

/// Backwards compatible MainNavigationAppBar subclass for bottom navigation shell
class MainNavigationAppBar extends CommonAppBar {
  const MainNavigationAppBar({
    super.key,
    required int super.currentIndex,
    super.onAvatarTap,
    super.isDesktopTablet = false,
  }) : super(showAvatar: true);
}

/// Type alias for CommonAppBar
typedef BillXAppBar = CommonAppBar;
