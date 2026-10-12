import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_scaler.dart';

/// Fixed bottom action bar with 'Preview' and 'Collect Payment' CTA buttons.
class QuickBillBottomBar extends StatelessWidget {
  final bool isSaving;
  final VoidCallback? onPreviewTap;
  final VoidCallback? onSaveAndShareTap;
  final VoidCallback? onCollectPaymentTap;
  final String primaryButtonText;

  const QuickBillBottomBar({
    super.key,
    this.isSaving = false,
    this.onPreviewTap,
    this.onSaveAndShareTap,
    this.onCollectPaymentTap,
    this.primaryButtonText = 'Collect Payment',
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 12,
            offset: const Offset(0, -3),
          ),
        ],
        border: const Border(
          top: BorderSide(color: AppColors.cardBorder, width: 1),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          child: ResponsiveScaler.centeredContainer(
            context: context,
            maxWidth: 600,
            child: Row(
              children: [
              // Preview Button
              Expanded(
                flex: 2,
                child: SizedBox(
                  height: 50,
                  child: OutlinedButton(
                    onPressed: isSaving ? null : onPreviewTap,
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.textPrimary,
                      side: const BorderSide(
                        color: AppColors.cardBorder,
                        width: 1.2,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.visibility_outlined,
                            size: 18,
                            color: AppColors.textPrimary,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            'Preview',
                            style: AppTextStyles.actionButtonText.copyWith(
                              color: AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),

              // Collect Payment Primary Amber Button
              Expanded(
                flex: 3,
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    onPressed: isSaving
                        ? null
                        : (onCollectPaymentTap ?? onSaveAndShareTap),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppColors.actionAmber,
                      foregroundColor: AppColors.textPrimary,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(25),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: isSaving
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.5,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                AppColors.textPrimary,
                              ),
                            ),
                          )
                        : FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Icon(
                                  Icons.payments_outlined,
                                  size: 19,
                                  color: AppColors.textPrimary,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  primaryButtonText,
                                  style: AppTextStyles.actionButtonText.copyWith(
                                    color: AppColors.textPrimary,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                              ],
                            ),
                          ),
                  ),
                ),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}
