import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/backup/excel/backup_status.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../domain/usecases/save_excel_backup_usecase.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../pages/sign_in_page.dart';

/// Shared coordinator for pre-logout automatic Excel backup, failure retry/skip
/// prompting, dispatching [LogoutEvent], and resetting navigation to [SignInPage].
class LogoutFlowHelper {
  const LogoutFlowHelper._();

  static Future<void> executeLogout({
    required BuildContext context,
    required bool Function() isMounted,
    AccountBloc? accountBloc,
    VoidCallback? onLogout,
    SaveExcelBackupUseCase? saveBackupUseCase,
    bool? runBackupBeforeLogoutOverride,
    ValueChanged<bool>? onLoadingChanged,
  }) async {
    final resolvedBloc = accountBloc ?? _tryReadAccountBloc(context);
    final shouldRunBackup = runBackupBeforeLogoutOverride ??
        (saveBackupUseCase != null ||
            InjectionContainer.shouldRunAutoBackupTriggers);

    if (!shouldRunBackup) {
      performLogout(
        context: context,
        accountBloc: resolvedBloc,
        onLogout: onLogout,
      );
      return;
    }

    onLoadingChanged?.call(true);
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
      final useCase = saveBackupUseCase ??
          InjectionContainer.createSaveExcelBackupUseCase();
      await useCase.runAutoBackup(
        trigger: BackupTrigger.logout,
        allowInteractivePermissionPrompt: true,
      );
      if (progressDialogContext != null && progressDialogContext!.mounted) {
        Navigator.of(progressDialogContext!).pop();
      }
      if (!isMounted() || !context.mounted) return;
      performLogout(
        context: context,
        accountBloc: resolvedBloc,
        onLogout: onLogout,
      );
    } catch (error) {
      if (progressDialogContext != null && progressDialogContext!.mounted) {
        Navigator.of(progressDialogContext!).pop();
      }
      if (!isMounted() || !context.mounted) return;
      await _showBackupFailedPrompt(
        context: context,
        errorMessage: error.toString(),
        isMounted: isMounted,
        accountBloc: resolvedBloc,
        onLogout: onLogout,
      );
    } finally {
      if (isMounted()) {
        onLoadingChanged?.call(false);
      }
    }
  }

  static Future<void> _showBackupFailedPrompt({
    required BuildContext context,
    required String errorMessage,
    required bool Function() isMounted,
    AccountBloc? accountBloc,
    VoidCallback? onLogout,
  }) async {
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

    if (logOutAnyway == true && isMounted() && context.mounted) {
      performLogout(
        context: context,
        accountBloc: accountBloc,
        onLogout: onLogout,
      );
    }
  }

  static void performLogout({
    required BuildContext context,
    AccountBloc? accountBloc,
    VoidCallback? onLogout,
  }) {
    if (onLogout != null) {
      onLogout();
      return;
    }
    try {
      unawaited(
        InjectionContainer.preferencesLocalDataSource.setHasSeenWelcome(true),
      );
    } catch (_) {}
    try {
      final bloc = accountBloc ?? context.read<AccountBloc>();
      bloc.add(const LogoutEvent());
    } catch (_) {
      // In case AccountBloc is not in scope
    }
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(
        builder: (_) => const SignInPage(showBackButton: false),
      ),
      (route) => false,
    );
  }

  static AccountBloc? _tryReadAccountBloc(BuildContext context) {
    try {
      return context.read<AccountBloc>();
    } catch (_) {
      return null;
    }
  }
}
