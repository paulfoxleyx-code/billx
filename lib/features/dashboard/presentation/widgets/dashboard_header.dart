import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Top bar header displaying the store name, greeting, and profile avatar.
class DashboardHeader extends StatelessWidget {
  final String storeName;
  final String greeting;
  final String avatarInitials;
  final VoidCallback? onAvatarTap;

  const DashboardHeader({
    super.key,
    this.storeName = 'Ananya Stores',
    this.greeting = 'Good morning, Ananya',
    this.avatarInitials = 'AV',
    this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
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
                storeName,
                style: AppTextStyles.storeTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                greeting,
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
              avatarInitials,
              style: AppTextStyles.avatarText,
            ),
          ),
        ),
      ],
    );
  }
}
