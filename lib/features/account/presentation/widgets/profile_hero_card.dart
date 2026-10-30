import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/user_profile.dart';

/// Centered profile hero showing large avatar, user name, store name, and edit action link.
class ProfileHeroCard extends StatelessWidget {
  final UserProfile profile;
  final VoidCallback? onEditProfile;

  const ProfileHeroCard({
    super.key,
    required this.profile,
    this.onEditProfile,
  });

  @override
  Widget build(BuildContext context) {
    final hasPhoto = profile.photoPath != null && profile.photoPath!.isNotEmpty;
    final fileExists = hasPhoto && File(profile.photoPath!).existsSync();
    final displayInitials = profile.initials.isNotEmpty
        ? profile.initials
        : (profile.storeName.isNotEmpty
            ? profile.storeName.substring(0, 1).toUpperCase()
            : (profile.name.isNotEmpty
                ? profile.name.substring(0, 1).toUpperCase()
                : 'YS'));

    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // Large Circular Avatar
          Container(
            width: 76,
            height: 76,
            decoration: const BoxDecoration(
              color: Color(0xFFEEF2F6),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: fileExists
                ? ClipOval(
                    child: Image.file(
                      File(profile.photoPath!),
                      width: 76,
                      height: 76,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Text(
                        displayInitials,
                        style: AppTextStyles.cardTitle.copyWith(
                          fontSize: 22,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  )
                : Text(
                    displayInitials,
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
          ),
          const SizedBox(height: 16),

          // User Full Name
          Text(
            profile.name.isNotEmpty ? profile.name : 'Owner',
            style: AppTextStyles.storeTitle.copyWith(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              color: AppColors.textPrimary,
              letterSpacing: -0.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),

          // Store Name Subtitle
          Text(
            profile.storeName.isNotEmpty ? profile.storeName : 'Your Store',
            style: AppTextStyles.greetingSubtitle.copyWith(
              fontSize: 15,
              color: AppColors.textSecondary,
              fontWeight: FontWeight.w500,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),

          // Edit profile action link
          InkWell(
            onTap: onEditProfile,
            borderRadius: BorderRadius.circular(8),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              child: Text(
                'Edit profile',
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: AppColors.primaryBlue,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
