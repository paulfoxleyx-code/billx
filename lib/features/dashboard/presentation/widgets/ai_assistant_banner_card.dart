import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Interactive card on Dashboard home screen granting direct access to AI Vision Assistant.
class AiAssistantBannerCard extends StatelessWidget {
  final VoidCallback onTap;

  const AiAssistantBannerCard({
    super.key,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
        decoration: BoxDecoration(
          color: const Color(0xFFFFFDF5), // Subtle amber glow background
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(
            color: AppColors.actionAmberBorder,
            width: 1.2,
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
            // Sparkle AI Icon inside warm amber circle
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: AppColors.actionAmberLight,
                shape: BoxShape.circle,
                border: Border.all(
                  color: AppColors.actionAmberBorder,
                  width: 1,
                ),
              ),
              child: const Icon(
                Icons.auto_awesome,
                color: Color(0xFFD97706),
                size: 22,
              ),
            ),
            const SizedBox(width: 14),

            // Text Info & AI Active Pill
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 6,
                    runSpacing: 4,
                    children: [
                      Text(
                        'AI Vision & Prompt',
                        style: AppTextStyles.cardTitle.copyWith(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFEF3C7),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: const Color(0xFFFCD34D), width: 1),
                        ),
                        child: Text(
                          'AI ACTIVE',
                          style: AppTextStyles.badgeText.copyWith(
                            color: const Color(0xFFB45309),
                            fontWeight: FontWeight.w800,
                            fontSize: 9.5,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    'Upload photo or instruct AI · Multimodal v2.4',
                    style: AppTextStyles.cardSubtitle.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),

            // Trailing Chevron
            const Icon(
              Icons.chevron_right,
              color: Color(0xFFD97706),
              size: 24,
            ),
          ],
        ),
      ),
    );
  }
}
