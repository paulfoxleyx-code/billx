import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';

/// Top header for the Products / Services screen.
class ProductsHeader extends StatelessWidget {
  final VoidCallback? onAvatarTap;

  const ProductsHeader({
    super.key,
    this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    String initials = 'YS';
    bool isServices = false;
    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        isServices = accountState.preferences.businessType == BusinessType.services;
        if (accountState.profile.initials.isNotEmpty) {
          initials = accountState.profile.initials;
        } else if (accountState.profile.storeName.isNotEmpty) {
          initials = accountState.profile.storeName.substring(0, 1).toUpperCase();
        }
      }
    } catch (_) {}

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Title & subtitle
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
                    ? 'Your service catalogue, always handy'
                    : 'Your catalogue, always handy',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),

        // User Avatar AV badge
        InkWell(
          onTap: onAvatarTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            width: 44,
            height: 44,
            decoration: const BoxDecoration(
              color: AppColors.avatarBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: AppTextStyles.avatarText,
            ),
          ),
        ),
      ],
    );
  }
}
