import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Interactive log out action row.
class LogoutTile extends StatelessWidget {
  final VoidCallback? onLogout;

  const LogoutTile({
    super.key,
    this.onLogout,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onLogout,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 4.0),
        child: Row(
          children: [
            const Icon(
              Icons.logout,
              size: 22,
              color: AppColors.textPrimary,
            ),
            const SizedBox(width: 16),
            Text(
              'Log out',
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
