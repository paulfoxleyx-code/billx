import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Branding footer showing "SM BillX" and "A product of Salesmarker.in · v1.0.0".
class AccountFooter extends StatelessWidget {
  const AccountFooter({super.key});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Text(
          'SM BillX',
          style: AppTextStyles.storeTitle.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w900,
            color: AppColors.primaryBlue,
            letterSpacing: 0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'A product of Salesmarker.in · v1.0.0',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }
}
