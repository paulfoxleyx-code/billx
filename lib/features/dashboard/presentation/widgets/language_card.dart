import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Card showing current language selection and quick toggle option.
class LanguageCard extends StatelessWidget {
  final String activeLanguageDisplay;
  final VoidCallback? onLanguageTap;

  const LanguageCard({
    super.key,
    this.activeLanguageDisplay = 'മലയാളം • English',
    this.onLanguageTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onLanguageTap,
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(
            color: AppColors.cardBorder,
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: AppColors.cardShadow,
              offset: Offset(0, 2),
              blurRadius: 6,
            ),
          ],
        ),
        child: Row(
          children: [
            // Globe Icon inside soft grey circle
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.iconBgLight,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.language,
                color: AppColors.textPrimary,
                size: 22,
              ),
            ),
            const SizedBox(width: 14),

            // Middle Text Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Language',
                    style: AppTextStyles.cardTitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    'Malayalam / English',
                    style: AppTextStyles.cardSubtitle,
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Language Pill Badge
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 7.0),
                decoration: BoxDecoration(
                  color: AppColors.iconBgLight,
                  borderRadius: AppDimensions.borderRadiusPill,
                ),
                child: Text(
                  activeLanguageDisplay,
                  style: AppTextStyles.pillBadgeText.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
