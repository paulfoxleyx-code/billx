import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/backup/excel/backup_status.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../domain/usecases/save_excel_backup_usecase.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import 'welcome_page.dart';

/// Screen displaying the Confirm Logout view (Screen 16)
/// with full responsive support for Mobile, Tablet, and Desktop.
class ConfirmLogoutPage extends StatefulWidget {
  final String businessName;
  final String email;
  final bool isSynced;
  final VoidCallback? onStaySignedIn;
  final VoidCallback? onLogout;
  final SaveExcelBackupUseCase? saveBackupUseCase;
  final bool? runBackupBeforeLogoutOverride;

  const ConfirmLogoutPage({
    super.key,
    this.businessName = '',
    this.email = '',
    this.isSynced = true,
    this.onStaySignedIn,
    this.onLogout,
    this.saveBackupUseCase,
    this.runBackupBeforeLogoutOverride,
  });

  @override
  State<ConfirmLogoutPage> createState() => _ConfirmLogoutPageState();
}

class _ConfirmLogoutPageState extends State<ConfirmLogoutPage> {
  bool _isLoggingOut = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildMobileView(context),
          tablet: (context) => _buildTabletView(context),
          desktop: (context) => _buildDesktopView(context),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: _buildMainColumn(context),
    );
  }

  Widget _buildTabletView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingTablet,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 580,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildDesktopView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingDesktop,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 680,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildMainColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context),
        const SizedBox(height: 28),
        _buildQuestionSection(),
        const SizedBox(height: 16),
        _buildDataImpactCard(),
        const SizedBox(height: 18),
        _buildStatusChip(),
        const SizedBox(height: 18),
        _buildAccountCard(),
      ],
    );
  }

  Widget _buildDataImpactCard() {
    return Container(
      key: const ValueKey('logout_erasure_summary_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'What happens when you log out',
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '• Erased now: your active sign-in session and temporary prompt flags. Re-authentication is required to re-open the store.',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13,
              color: AppColors.textPrimary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '• Kept on this device: local invoices, products, parties, store profile, settings, and onboarding progress (resumed if you sign back in with the same mobile number). Signing in with a different mobile number clears prior local business data.',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '• Before logout: an automatic Excel backup snapshot is saved to this device first.',
            style: AppTextStyles.cardSubtitle.copyWith(
              fontSize: 13,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Confirm Logout',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Your account session',
                style: AppTextStyles.greetingSubtitle.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildQuestionSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Log out of SM BillX?',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 20,
            fontWeight: FontWeight.w800,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        Text(
          'You can sign in again with your registered mobile number. Synced business records will remain in your account.',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            height: 1.45,
            color: AppColors.textPrimary,
          ),
        ),
      ],
    );
  }

  Widget _buildStatusChip() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: const BoxDecoration(
              color: Color(0xFF0F3E99),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            widget.isSynced ? 'All changes synced' : 'Sync pending',
            style: AppTextStyles.cardSubtitle.copyWith(
              color: const Color(0xFF1E293B),
              fontSize: 13,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAccountCard() {
    final hasBusiness = widget.businessName.isNotEmpty;
    final hasEmail = widget.email.isNotEmpty;
    final displayText = hasBusiness && hasEmail
        ? '${widget.businessName} · ${widget.email}'
        : (hasBusiness
            ? widget.businessName
            : (hasEmail ? widget.email : 'Business Account'));

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        displayText,
        style: AppTextStyles.cardSubtitle.copyWith(
          fontSize: 14,
          color: const Color(0xFF475569),
          fontWeight: FontWeight.w500,
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: Row(
        children: [
          Expanded(
            child: SizedBox(
              height: 50,
              child: OutlinedButton(
                onPressed: _isLoggingOut
                    ? null
                    : (widget.onStaySignedIn ??
                        () => Navigator.of(context).maybePop()),
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.cardBorder, width: 1.5),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Text(
                  'Stay Signed In',
                  style: AppTextStyles.actionButtonText.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w700,
                    fontSize: 15,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: SizedBox(
              height: 50,
              child: ElevatedButton(
                onPressed: _isLoggingOut ? null : _handleLogoutTap,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(25),
                  ),
                ),
                child: Text(
                  'Log Out',
                  style: AppTextStyles.actionButtonText.copyWith(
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
    );
  }

  Future<void> _handleLogoutTap() async {
    if (_isLoggingOut) return;

    final shouldRunBackup = widget.runBackupBeforeLogoutOverride ??
        (widget.saveBackupUseCase != null ||
            InjectionContainer.shouldRunAutoBackupTriggers);
    if (!shouldRunBackup) {
      _performLogout();
      return;
    }

    setState(() => _isLoggingOut = true);
    final dialogBuilt = Completer<void>();
    BuildContext? progressDialogContext;

    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (dialogCtx) {
          progressDialogContext = dialogCtx;
          if (!dialogBuilt.isCompleted) {
            dialogBuilt.complete();
          }
          return PopScope(
            canPop: false,
            child: AlertDialog(
              key: const ValueKey('logout_backup_progress_dialog'),
              content: Row(
                children: [
                  const SizedBox(
                    width: 24,
                    height: 24,
                    child: CircularProgressIndicator(strokeWidth: 2.5),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      'Backing up your data before logging out...',
                      style: AppTextStyles.cardSubtitle.copyWith(
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );

    try {
      await dialogBuilt.future;
      final useCase = widget.saveBackupUseCase ??
          InjectionContainer.createSaveExcelBackupUseCase();
      await useCase.runAutoBackup(
        trigger: BackupTrigger.logout,
        allowInteractivePermissionPrompt: true,
      );
      if (progressDialogContext != null && progressDialogContext!.mounted) {
        Navigator.of(progressDialogContext!).pop();
      }
      if (!mounted) return;
      _performLogout();
    } catch (error) {
      if (progressDialogContext != null && progressDialogContext!.mounted) {
        Navigator.of(progressDialogContext!).pop();
      }
      if (!mounted) return;
      await _showBackupFailedPrompt(error.toString());
    } finally {
      if (mounted) {
        setState(() => _isLoggingOut = false);
      }
    }
  }

  Future<void> _showBackupFailedPrompt(String errorMessage) async {
    final logOutAnyway = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('logout_backup_failed_dialog'),
        title: const Text('Backup failed. Log out anyway?'),
        content: Text(
          'Your Excel backup snapshot could not be saved ($errorMessage). Your existing data on this device will still be kept if you log out.',
          style: AppTextStyles.cardSubtitle,
        ),
        actions: [
          TextButton(
            key: const ValueKey('logout_backup_failed_cancel_button'),
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            key: const ValueKey('logout_backup_failed_proceed_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
            ),
            child: const Text('Log out anyway'),
          ),
        ],
      ),
    );

    if (logOutAnyway == true && mounted) {
      _performLogout();
    }
  }

  void _performLogout() {
    if (widget.onLogout != null) {
      widget.onLogout!();
      return;
    }
    try {
      context.read<AccountBloc>().add(const LogoutEvent());
    } catch (_) {
      // In case AccountBloc is not in scope
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const WelcomePage(),
      ),
      (route) => false,
    );
  }
}
