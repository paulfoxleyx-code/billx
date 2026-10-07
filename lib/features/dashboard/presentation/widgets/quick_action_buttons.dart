import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';

/// Two primary call-to-action buttons: "New Sale" and "Repeat last sale".
class QuickActionButtons extends StatelessWidget {
  final VoidCallback? onNewSale;
  final VoidCallback? onRepeatLastSale;

  const QuickActionButtons({
    super.key,
    this.onNewSale,
    this.onRepeatLastSale,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        // New Sale Button
        Expanded(
          child: _buildActionButton(
            label: 'New Sale',
            onTap: onNewSale,
          ),
        ),
        const SizedBox(width: 14),

        // Repeat Last Sale Button
        Expanded(
          child: _buildActionButton(
            label: 'Repeat last sale',
            onTap: onRepeatLastSale,
          ),
        ),
      ],
    );
  }

  Widget _buildActionButton({
    required String label,
    required VoidCallback? onTap,
  }) {
    return SizedBox(
      height: AppDimensions.buttonHeight,
      child: ElevatedButton(
        onPressed: onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.actionAmber,
          foregroundColor: AppColors.textPrimary,
          elevation: 0,
          shadowColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 12),
        ),
        child: Text(
          label,
          style: AppTextStyles.actionButtonText,
          textAlign: TextAlign.center,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
      ),
    );
  }
}
