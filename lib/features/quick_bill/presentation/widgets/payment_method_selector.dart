import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/quick_bill_draft.dart';

/// Interactive payment method selector (Cash, UPI, Credit).
class PaymentMethodSelector extends StatelessWidget {
  final PaymentMethodType selectedMethod;
  final ValueChanged<PaymentMethodType> onMethodChanged;

  const PaymentMethodSelector({
    super.key,
    required this.selectedMethod,
    required this.onMethodChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Payment Method',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 16,
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            // Cash Option
            Expanded(
              child: _buildMethodCard(
                type: PaymentMethodType.cash,
                label: 'Cash',
                icon: Icons.account_balance_wallet_outlined,
              ),
            ),
            const SizedBox(width: 12),

            // UPI Option
            Expanded(
              child: _buildMethodCard(
                type: PaymentMethodType.upi,
                label: 'UPI',
                icon: Icons.phone_android_outlined,
              ),
            ),
            const SizedBox(width: 12),

            // Credit Option
            Expanded(
              child: _buildMethodCard(
                type: PaymentMethodType.credit,
                label: 'Credit',
                icon: Icons.credit_card_outlined,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildMethodCard({
    required PaymentMethodType type,
    required String label,
    required IconData icon,
  }) {
    final isSelected = selectedMethod == type;

    return InkWell(
      onTap: () => onMethodChanged(type),
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 16.0),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.primaryBlueLight : AppColors.background,
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(
            color: isSelected ? AppColors.primaryBlueBorder : AppColors.cardBorder,
            width: isSelected ? 1.5 : 1.0,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 26,
              color: isSelected ? AppColors.primaryBlue : AppColors.textSecondary,
            ),
            const SizedBox(height: 8),
            Text(
              label,
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? AppColors.primaryBlue : AppColors.textPrimary,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
