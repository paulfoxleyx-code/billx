import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../billing/domain/entities/payment_transaction_record.dart';
import '../../domain/entities/quick_bill_draft.dart';

/// Interactive payment method selector (Cash, UPI, Credit).
class PaymentMethodSelector extends StatefulWidget {
  final PaymentMethodType selectedMethod;
  final ValueChanged<PaymentMethodType> onMethodChanged;
  final String? paymentReference;
  final ValueChanged<String>? onPaymentReferenceChanged;

  const PaymentMethodSelector({
    super.key,
    required this.selectedMethod,
    required this.onMethodChanged,
    this.paymentReference,
    this.onPaymentReferenceChanged,
  });

  @override
  State<PaymentMethodSelector> createState() => _PaymentMethodSelectorState();
}

class _PaymentMethodSelectorState extends State<PaymentMethodSelector> {
  late final TextEditingController _referenceController;

  @override
  void initState() {
    super.initState();
    _referenceController =
        TextEditingController(text: widget.paymentReference ?? '');
  }

  @override
  void didUpdateWidget(covariant PaymentMethodSelector oldWidget) {
    super.didUpdateWidget(oldWidget);
    final nextText = widget.paymentReference ?? '';
    if (nextText != _referenceController.text) {
      _referenceController.value = TextEditingValue(
        text: nextText,
        selection: TextSelection.collapsed(offset: nextText.length),
      );
    }
  }

  @override
  void dispose() {
    _referenceController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isCredit = widget.selectedMethod == PaymentMethodType.credit;
    final channel = classifyPaymentMethod(widget.selectedMethod.name);
    final isOnline = channel == PaymentChannel.online;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Payment Method',
                overflow: TextOverflow.ellipsis,
                style: AppTextStyles.sectionHeaderTitle.copyWith(
                  fontSize: 16,
                ),
              ),
            ),
            if (!isCredit) ...[
              const SizedBox(width: 8),
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 3,
                  ),
                  decoration: BoxDecoration(
                    color: isOnline
                        ? const Color(0xFFDBEAFE)
                        : const Color(0xFFD1FAE5),
                    borderRadius: AppDimensions.borderRadiusPill,
                  ),
                  child: Text(
                    channel.detailedLabel,
                    overflow: TextOverflow.ellipsis,
                    style: AppTextStyles.pillBadgeText.copyWith(
                      fontSize: 11,
                      color: isOnline
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFF047857),
                    ),
                  ),
                ),
              ),
            ],
          ],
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
        if (!isCredit && widget.onPaymentReferenceChanged != null) ...[
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('quick_bill_reference_input'),
            controller: _referenceController,
            onChanged: widget.onPaymentReferenceChanged,
            textInputAction: TextInputAction.done,
            decoration: InputDecoration(
              labelText: 'Reference ID (optional)',
              hintText: isOnline
                  ? 'UTR / UPI Ref (auto-generated PAY-ONL-... if blank)'
                  : 'Receipt Ref (auto-generated PAY-OFL-... if blank)',
              prefixIcon: const Icon(Icons.qr_code_2_rounded, size: 19),
              filled: true,
              fillColor: AppColors.background,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 11,
              ),
              border: OutlineInputBorder(
                borderRadius: AppDimensions.borderRadiusMedium,
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppDimensions.borderRadiusMedium,
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
        ] else if (isCredit) ...[
          const SizedBox(height: 10),
          Text(
            'Credit sale: Reference ID is assigned when payment is recorded later.',
            style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
          ),
        ],
      ],
    );
  }

  Widget _buildMethodCard({
    required PaymentMethodType type,
    required String label,
    required IconData icon,
  }) {
    final isSelected = widget.selectedMethod == type;

    return InkWell(
      onTap: () => widget.onMethodChanged(type),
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
