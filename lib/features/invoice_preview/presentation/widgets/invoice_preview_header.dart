import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';

/// App bar header for the Invoice Preview screen.
class InvoicePreviewHeader extends StatelessWidget {
  final String invoiceNumber;
  final VoidCallback? onBackTap;
  final VoidCallback? onAvatarTap;

  const InvoicePreviewHeader({
    super.key,
    required this.invoiceNumber,
    this.onBackTap,
    this.onAvatarTap,
  });

  @override
  Widget build(BuildContext context) {
    String initials = 'AV';
    try {
      final accountState = context.watch<AccountBloc>().state;
      if (accountState is AccountLoadedState && accountState.profile.initials.isNotEmpty) {
        initials = accountState.profile.initials;
      }
    } catch (_) {}

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Back Navigation Button
        InkWell(
          onTap: onBackTap ?? () => Navigator.of(context).maybePop(),
          borderRadius: BorderRadius.circular(10),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 4.0, vertical: 8.0),
            child: Icon(
              Icons.arrow_back_ios_new,
              size: 20,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(width: 8),

        // Title and Invoice Number Subtitle
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Invoice Preview',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 22,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                invoiceNumber,
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),

        // Right User Avatar Badge
        InkWell(
          onTap: onAvatarTap,
          borderRadius: BorderRadius.circular(22),
          child: Container(
            width: 42,
            height: 42,
            decoration: const BoxDecoration(
              color: AppColors.avatarBg,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Text(
              initials,
              style: AppTextStyles.avatarText,
            ),
          ),
        ),
      ],
    );
  }
}
