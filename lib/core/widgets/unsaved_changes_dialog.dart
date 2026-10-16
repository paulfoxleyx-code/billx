import 'package:flutter/material.dart';
import '../constants/app_colors.dart';
import '../constants/app_dimensions.dart';
import '../constants/app_text_styles.dart';

/// Standard confirmation dialog displayed when a user attempts to leave a screen
/// with unsaved modifications.
class UnsavedChangesDialog extends StatelessWidget {
  final String title;
  final String message;
  final String discardButtonText;
  final String keepEditingButtonText;

  const UnsavedChangesDialog({
    super.key,
    this.title = 'Discard unsaved changes?',
    this.message = 'You have unsaved changes. Are you sure you want to discard them and leave?',
    this.discardButtonText = 'Discard',
    this.keepEditingButtonText = 'Keep Editing',
  });

  /// Displays the dialog and returns `true` if the user confirmed discard, or `false` to stay.
  static Future<bool> show(
    BuildContext context, {
    String title = 'Discard unsaved changes?',
    String message = 'You have unsaved changes. Are you sure you want to discard them and leave?',
    String discardButtonText = 'Discard',
    String keepEditingButtonText = 'Keep Editing',
  }) async {
    final result = await showDialog<bool>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => UnsavedChangesDialog(
        title: title,
        message: message,
        discardButtonText: discardButtonText,
        keepEditingButtonText: keepEditingButtonText,
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      backgroundColor: AppColors.background,
      shape: RoundedRectangleBorder(
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
      contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      title: Text(
        title,
        style: AppTextStyles.cardTitle.copyWith(
          fontSize: 18,
          fontWeight: FontWeight.w700,
          color: AppColors.textPrimary,
        ),
      ),
      content: Text(
        message,
        style: AppTextStyles.cardSubtitle.copyWith(
          fontSize: 14,
          height: 1.45,
          color: AppColors.textSecondary,
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: () => Navigator.of(context).pop(false),
          style: OutlinedButton.styleFrom(
            foregroundColor: AppColors.textPrimary,
            side: const BorderSide(color: AppColors.cardBorder),
            shape: RoundedRectangleBorder(
              borderRadius: AppDimensions.borderRadiusMedium,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          child: Text(
            keepEditingButtonText,
            style: AppTextStyles.actionButtonText.copyWith(
              fontSize: 14,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        ElevatedButton(
          onPressed: () => Navigator.of(context).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.statusOverdueText,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: AppDimensions.borderRadiusMedium,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          ),
          child: Text(
            discardButtonText,
            style: AppTextStyles.actionButtonText.copyWith(
              fontSize: 14,
              color: Colors.white,
            ),
          ),
        ),
      ],
    );
  }
}
