import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';

/// App bar header for the Quick Counter Bill screen.
class QuickBillHeader extends StatelessWidget {
  final String invoiceNumber;
  final String dateString;
  final bool showBackButton;
  final VoidCallback? onBackTap;
  final VoidCallback? onAvatarTap;

  const QuickBillHeader({
    super.key,
    required this.invoiceNumber,
    required this.dateString,
    this.showBackButton = false,
    this.onBackTap,
    this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    String initials = 'YS';
    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        if (accountState.profile.initials.isNotEmpty) {
          initials = accountState.profile.initials;
        } else if (accountState.profile.storeName.isNotEmpty) {
          initials = accountState.profile.storeName.substring(0, 1).toUpperCase();
        }
      }
    } catch (_) {}

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Back Button
        if (showBackButton) ...[
          InkWell(
            onTap: onBackTap ?? () => Navigator.of(context).maybePop(),
            borderRadius: BorderRadius.circular(10),
            child: const Padding(
              padding: EdgeInsets.symmetric(horizontal: 4.0, vertical: 8.0),
              child: Icon(
                Icons.arrow_back_ios_new,
                size: 20,
                color: AppColors.textPrimary,
              ),
            ),
          ),
          const SizedBox(width: 8),
        ],

        // Title and Invoice Meta
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Quick Counter Bill',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 22,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                '$invoiceNumber • $dateString',
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        const SizedBox(width: 12),

        // Avatar
        InkWell(
          onTap: onAvatarTap,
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
              initials,
              style: AppTextStyles.avatarText,
            ),
          ),
        ),
      ],
    );
  }
}
