import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';

/// Top bar header displaying the store name, greeting, and profile avatar.
class DashboardHeader extends StatelessWidget {
  final String? storeName;
  final String? greeting;
  final String? avatarInitials;
  final VoidCallback? onAvatarTap;

  const DashboardHeader({
    super.key,
    this.storeName,
    this.greeting,
    this.avatarInitials,
    this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    String resolvedStoreName = storeName ?? 'Your Store';
    String resolvedGreeting = greeting ?? 'Good morning';
    String resolvedInitials = avatarInitials ?? 'YS';

    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        if (storeName == null && accountState.profile.storeName.isNotEmpty) {
          resolvedStoreName = accountState.profile.storeName;
        }
        if (greeting == null) {
          if (accountState.profile.name.isNotEmpty) {
            final firstName = accountState.profile.name.trim().split(' ').first;
            resolvedGreeting = 'Good morning, $firstName';
          } else {
            resolvedGreeting = 'Good morning';
          }
        }
        if (avatarInitials == null) {
          if (accountState.profile.initials.isNotEmpty) {
            resolvedInitials = accountState.profile.initials;
          } else if (resolvedStoreName != 'Your Store' && resolvedStoreName.isNotEmpty) {
            resolvedInitials = resolvedStoreName.substring(0, 1).toUpperCase();
          }
        }
      }
    } catch (_) {}

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                resolvedStoreName,
                style: AppTextStyles.storeTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                resolvedGreeting,
                style: AppTextStyles.greetingSubtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),
        InkWell(
          onTap: onAvatarTap,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            width: 48,
            height: 48,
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
              resolvedInitials,
              style: AppTextStyles.avatarText,
            ),
          ),
        ),
      ],
    );
  }
}
