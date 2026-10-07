import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Top header for the Billing screen displaying title, subtitle, and user avatar.
class BillingHeader extends StatelessWidget {
  final VoidCallback? onAvatarTap;

  const BillingHeader({
    super.key,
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
                'Billing',
                style: AppTextStyles.storeTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 3),
              Text(
                'All your invoices, in one place',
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
              'AV',
              style: AppTextStyles.avatarText,
            ),
          ),
        ),
      ],
    );
  }
}
