import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/usecases/save_excel_backup_usecase.dart';
import '../bloc/account_bloc.dart';
import '../utils/logout_flow_helper.dart';

/// Modal confirmation bottom sheet displayed when tapping "Log out" on
/// [AccountPage]. Dismissing or tapping Cancel hides the sheet without logging
/// out; tapping Log Out runs the app's standard backup + logout flow.
class ConfirmLogoutBottomSheet extends StatefulWidget {
  final String businessName;
  final String email;
  final AccountBloc? accountBloc;
  final VoidCallback? onLogout;
  final SaveExcelBackupUseCase? saveBackupUseCase;
  final bool? runBackupBeforeLogoutOverride;

  const ConfirmLogoutBottomSheet({
    super.key,
    this.businessName = '',
    this.email = '',
    this.accountBloc,
    this.onLogout,
    this.saveBackupUseCase,
    this.runBackupBeforeLogoutOverride,
  });

  static Future<void> show(
    BuildContext context, {
    String businessName = '',
    String email = '',
    VoidCallback? onLogout,
    SaveExcelBackupUseCase? saveBackupUseCase,
    bool? runBackupBeforeLogoutOverride,
  }) {
    AccountBloc? capturedBloc;
    try {
      capturedBloc = context.read<AccountBloc>();
    } catch (_) {}

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ConfirmLogoutBottomSheet(
        businessName: businessName,
        email: email,
        accountBloc: capturedBloc,
        onLogout: onLogout,
        saveBackupUseCase: saveBackupUseCase,
        runBackupBeforeLogoutOverride: runBackupBeforeLogoutOverride,
      ),
    );
  }

  @override
  State<ConfirmLogoutBottomSheet> createState() =>
      _ConfirmLogoutBottomSheetState();
}

class _ConfirmLogoutBottomSheetState extends State<ConfirmLogoutBottomSheet> {
  bool _isLoggingOut = false;

  String get _accountLabel {
    final hasBusiness = widget.businessName.trim().isNotEmpty;
    final hasEmail = widget.email.trim().isNotEmpty;
    if (hasBusiness && hasEmail) {
      return '${widget.businessName.trim()} · ${widget.email.trim()}';
    }
    if (hasBusiness) return widget.businessName.trim();
    if (hasEmail) return widget.email.trim();
    return '';
  }

  Future<void> _handleConfirmLogout() async {
    if (_isLoggingOut) return;
    await LogoutFlowHelper.executeLogout(
      context: context,
      accountBloc: widget.accountBloc,
      onLogout: widget.onLogout,
      saveBackupUseCase: widget.saveBackupUseCase,
      runBackupBeforeLogoutOverride: widget.runBackupBeforeLogoutOverride,
      isMounted: () => mounted,
      onLoadingChanged: (loading) {
        if (mounted) {
          setState(() => _isLoggingOut = loading);
        }
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final accountText = _accountLabel;

    return PopScope(
      canPop: !_isLoggingOut,
      child: SafeArea(
        top: false,
        child: Center(
          heightFactor: 1.0,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxWidth: 520,
              maxHeight: MediaQuery.sizeOf(context).height * 0.85,
            ),
            child: Container(
              key: const ValueKey('confirm_logout_bottom_sheet'),
              width: double.infinity,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: const EdgeInsets.fromLTRB(22, 12, 22, 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: const Color(0xFFCBD5E1),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 18),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFFEF2F2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(
                            Icons.logout_rounded,
                            color: Color(0xFFDC2626),
                            size: 22,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                            'Do you really want to log out?',
                            style: AppTextStyles.sectionHeaderTitle.copyWith(
                              fontSize: 18,
                              fontWeight: FontWeight.w800,
                              color: AppColors.textPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'You can sign back in with your registered mobile number. Your local invoices, inventory, and store settings stay safe on this device.',
                      style: AppTextStyles.cardSubtitle.copyWith(
                        fontSize: 13.5,
                        height: 1.45,
                        color: AppColors.textSecondary,
                      ),
                    ),
                    if (accountText.isNotEmpty) ...[
                      const SizedBox(height: 14),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 11,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF8FAFC),
                          borderRadius: AppDimensions.borderRadiusLarge,
                          border: Border.all(color: AppColors.cardBorder),
                        ),
                        child: Text(
                          accountText,
                          overflow: TextOverflow.ellipsis,
                          style: AppTextStyles.cardTitle.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: OutlinedButton(
                              key: const ValueKey('logout_sheet_cancel_btn'),
                              onPressed: _isLoggingOut
                                  ? null
                                  : () => Navigator.of(context).pop(),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: AppColors.textPrimary,
                                side: const BorderSide(
                                  color: AppColors.cardBorder,
                                  width: 1.5,
                                ),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: Text(
                                'Cancel',
                                style: AppTextStyles.actionButtonText.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 15,
                                ),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: SizedBox(
                            height: 48,
                            child: ElevatedButton(
                              key: const ValueKey('logout_sheet_confirm_btn'),
                              onPressed:
                                  _isLoggingOut ? null : _handleConfirmLogout,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: const Color(0xFFDC2626),
                                foregroundColor: Colors.white,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(24),
                                ),
                              ),
                              child: _isLoggingOut
                                  ? const SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Text(
                                      'Log Out',
                                      style: AppTextStyles.actionButtonText
                                          .copyWith(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: 15,
                                      ),
                                    ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
