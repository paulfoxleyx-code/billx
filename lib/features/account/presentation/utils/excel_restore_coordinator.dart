import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';

import '../../../../core/backup/excel/backup_file_picker.dart';
import '../../../../core/backup/excel/backup_status.dart';
import '../../../../core/backup/excel/backup_status_formatter.dart';
import '../../../../core/backup/excel/excel_backup_importer.dart';
import '../../../../core/di/injection_container.dart';
import '../../../billing/presentation/bloc/billing_bloc.dart';
import '../../../billing/presentation/bloc/billing_event.dart';
import '../../../dashboard/presentation/bloc/dashboard_bloc.dart';
import '../../../dashboard/presentation/bloc/dashboard_event.dart';
import '../../../parties/presentation/bloc/parties_bloc.dart';
import '../../../parties/presentation/bloc/parties_event.dart';
import '../../../products/presentation/bloc/products_bloc.dart';
import '../../../products/presentation/bloc/products_event.dart';
import '../../../quick_bill/presentation/bloc/quick_bill_bloc.dart';
import '../../../quick_bill/presentation/bloc/quick_bill_event.dart';
import '../../domain/repositories/cloud_backup_repository.dart';
import '../../domain/usecases/restore_excel_backup_usecase.dart';
import '../../domain/usecases/save_excel_backup_usecase.dart';
import '../../domain/usecases/upload_backup_to_cloud_usecase.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../pages/sign_in_page.dart';
import 'onboarding_navigator.dart';

/// Presentation coordinator for picking, validating, confirming, restoring,
/// refreshing BLoCs, and routing after an Excel (`.xlsx`) backup restore.
///
/// Keeps business & restore orchestration out of widgets while sharing a single
/// path between `WelcomePage` and `BackupAndExportPage`.
class ExcelRestoreCoordinator {
  const ExcelRestoreCoordinator._();

  static RestoreExcelBackupUseCase createDefaultUseCase() {
    return RestoreExcelBackupUseCase(
      filePicker: InjectionContainer.backupFilePicker,
      importer: InjectionContainer.excelBackupImporter,
    );
  }

  /// Exports a full `.xlsx` snapshot and opens the OS `"Save to..."` dialog
  /// via `file_picker` (`SaveExcelBackupUseCase.saveManual`), updating stored
  /// [BackupStatus], showing a one-time notice on the first manual save, and
  /// displaying success / cancelled / failure snackbars.
  static Future<BackupStatus?> runInteractiveSaveTo(
    BuildContext context, {
    SaveExcelBackupUseCase? useCase,
    FirstManualSaveNoticeStore? noticeStore,
    bool showProgressDialog = false,
  }) async {
    final effectiveUseCase =
        useCase ?? InjectionContainer.createSaveExcelBackupUseCase();
    final effectiveNoticeStore = noticeStore ?? FirstManualSaveNoticeStore();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);

    var progressOpen = false;
    if (showProgressDialog) {
      progressOpen = true;
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => const PopScope(
          canPop: false,
          child: AlertDialog(
            content: Row(
              children: [
                CircularProgressIndicator(),
                SizedBox(width: 20),
                Expanded(child: Text('Preparing Excel backup (.xlsx)...')),
              ],
            ),
          ),
        ),
      );
    }

    void closeProgressDialog() {
      if (!progressOpen) return;
      progressOpen = false;
      if (context.mounted && navigator.canPop()) {
        navigator.pop();
      }
    }

    try {
      final outcome = await effectiveUseCase.saveManual(
        onBeforePrompt: closeProgressDialog,
      );
      closeProgressDialog();
      if (!context.mounted) return outcome.status;

      if (outcome.saved) {
        final isFirstSave = await effectiveNoticeStore.consumeIfFirstSave();
        final location = outcome.status.lastLocationLabel ?? 'selected folder';
        messenger?.hideCurrentSnackBar();
        messenger?.showSnackBar(
          SnackBar(
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Saved to $location'),
                if (isFirstSave) ...[
                  const SizedBox(height: 4),
                  const Text(
                    FirstManualSaveNoticeStore.noticeText,
                    style: TextStyle(fontSize: 12),
                  ),
                ],
              ],
            ),
            backgroundColor: const Color(0xFF16A34A),
            behavior: SnackBarBehavior.floating,
          ),
        );
      } else if (outcome.cancelled) {
        messenger?.hideCurrentSnackBar();
        messenger?.showSnackBar(
          const SnackBar(
            content: Text('Backup cancelled'),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return outcome.status;
    } catch (e) {
      closeProgressDialog();
      final failedStatus = await effectiveUseCase.loadStatus();
      if (context.mounted) {
        messenger?.hideCurrentSnackBar();
        messenger?.showSnackBar(
          SnackBar(
            content: Text(BackupStatusFormatter.formatFailureReason(e)),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return failedStatus;
    }
  }

  /// Exports a full `.xlsx` snapshot and uploads it via
  /// [UploadBackupToCloudUseCase] while showing a cancellable progress dialog
  /// and concise SnackBar feedback.
  static Future<UploadBackupToCloudOutcome?> runInteractiveCloudUpload(
    BuildContext context, {
    UploadBackupToCloudUseCase? useCase,
  }) async {
    final effectiveUseCase =
        useCase ?? InjectionContainer.createUploadBackupToCloudUseCase();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final cancelToken = CloudBackupCancellationToken();
    final progressNotifier = ValueNotifier<(double, String)>(
      (0.05, 'Preparing Excel snapshot...'),
    );
    final dialogBuilt = Completer<void>();
    BuildContext? dialogContext;

    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) {
          dialogContext = ctx;
          if (!dialogBuilt.isCompleted) {
            dialogBuilt.complete();
          }
          return PopScope(
            canPop: false,
            child: AlertDialog(
              key: const ValueKey('cloud_upload_progress_dialog'),
              title: const Text('Uploading backup'),
              content: ValueListenableBuilder<(double, String)>(
                valueListenable: progressNotifier,
                builder: (_, state, _) {
                  final (progress, stage) = state;
                  return Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      LinearProgressIndicator(
                        value: progress.clamp(0.0, 1.0),
                      ),
                      const SizedBox(height: 12),
                      Text(
                        stage,
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  );
                },
              ),
              actions: [
                TextButton(
                  key: const ValueKey('cloud_upload_cancel_button'),
                  onPressed: cancelToken.isCancelled
                      ? null
                      : () {
                          cancelToken.cancel();
                          progressNotifier.value = (
                            progressNotifier.value.$1,
                            'Cancelling upload...',
                          );
                        },
                  child: const Text('Cancel'),
                ),
              ],
            ),
          );
        },
      ),
    );

    void closeProgressDialog() {
      if (dialogContext != null && dialogContext!.mounted) {
        Navigator.of(dialogContext!).pop();
        dialogContext = null;
      }
    }

    try {
      await dialogBuilt.future;
      final outcome = await effectiveUseCase(
        cancelToken: cancelToken,
        onProgress: (progress, stage) {
          progressNotifier.value = (progress, stage);
        },
      );
      closeProgressDialog();

      if (!context.mounted) return outcome;
      messenger?.hideCurrentSnackBar();
      messenger?.showSnackBar(
        SnackBar(
          content: Text(outcome.userMessage()),
          backgroundColor: outcome.isSuccess
              ? const Color(0xFF16A34A)
              : (outcome.cancelled ? null : const Color(0xFFDC2626)),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return outcome;
    } catch (e) {
      closeProgressDialog();
      if (context.mounted) {
        messenger?.hideCurrentSnackBar();
        messenger?.showSnackBar(
          SnackBar(
            content: Text('Could not upload backup: $e'),
            backgroundColor: const Color(0xFFDC2626),
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
      return null;
    }
  }

  /// Runs the end-to-end interactive Excel restore flow.
  ///
  /// When [forceAnyFileType] is `false` and the user cancels on a device where
  /// the document picker greys out `.xlsx` files, offers a one-tap `"Browse all"`
  /// SnackBar action that retries with `FileType.any`.
  static Future<bool> runInteractiveRestore(
    BuildContext context, {
    RestoreExcelBackupUseCase? useCase,
    bool forceAnyFileType = false,
    bool navigateToSignInIfUnauthenticated = true,
  }) async {
    final effectiveUseCase = useCase ?? createDefaultUseCase();
    final messenger = ScaffoldMessenger.maybeOf(context);
    final navigator = Navigator.of(context);

    final ExcelRestoreSelection? selection;
    try {
      selection = await effectiveUseCase.pickAndInspect(
        forceAnyFileType: forceAnyFileType,
      );
    } on BackupFilePickerException catch (e) {
      if (context.mounted) {
        await _showErrorDialog(
          context,
          title: 'Invalid backup file',
          message: e.message,
          offerBrowseAllFallback: !forceAnyFileType,
          onBrowseAllFallback: () => runInteractiveRestore(
            context,
            useCase: effectiveUseCase,
            forceAnyFileType: true,
            navigateToSignInIfUnauthenticated:
                navigateToSignInIfUnauthenticated,
          ),
        );
      }
      return false;
    } on ExcelBackupValidationException catch (e) {
      if (context.mounted) {
        await _showErrorDialog(
          context,
          title: 'Backup check failed',
          message: e.message,
        );
      }
      return false;
    } catch (e) {
      if (context.mounted) {
        await _showErrorDialog(
          context,
          title: 'Could not read backup',
          message: 'An unexpected error occurred while reading the file: $e',
        );
      }
      return false;
    }

    if (!context.mounted) return false;

    if (selection == null) {
      if (!forceAnyFileType && messenger != null) {
        messenger.hideCurrentSnackBar();
        messenger.showSnackBar(
          SnackBar(
            content: const Text("Couldn't pick .xlsx?"),
            action: SnackBarAction(
              label: 'Browse all files',
              onPressed: () {
                if (!context.mounted) return;
                runInteractiveRestore(
                  context,
                  useCase: effectiveUseCase,
                  forceAnyFileType: true,
                  navigateToSignInIfUnauthenticated:
                      navigateToSignInIfUnauthenticated,
                );
              },
            ),
          ),
        );
      }
      return false;
    }

    if (selection.requiresDestructiveConfirmation) {
      final confirmed = await _showDestructiveConfirmDialog(
        context,
        selection: selection,
      );
      if (!confirmed || !context.mounted) return false;
    }

    // Show non-dismissible progress modal while restoring in transaction.
    var progressOpen = true;
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const PopScope(
        canPop: false,
        child: AlertDialog(
          content: Row(
            children: [
              CircularProgressIndicator(),
              SizedBox(width: 20),
              Expanded(child: Text('Restoring business data...')),
            ],
          ),
        ),
      ),
    );

    void closeProgressDialog() {
      if (!progressOpen) return;
      progressOpen = false;
      if (context.mounted && navigator.canPop()) {
        navigator.pop();
      }
    }

    final ExcelBackupRestoreResult result;
    try {
      result = await effectiveUseCase.restore(selection);
    } on ExcelBackupValidationException catch (e) {
      closeProgressDialog();
      if (context.mounted) {
        await _showErrorDialog(
          context,
          title: 'Restore failed',
          message: e.message,
        );
      }
      return false;
    } catch (e) {
      closeProgressDialog();
      if (context.mounted) {
        await _showErrorDialog(
          context,
          title: 'Restore failed',
          message: 'Your existing data was left untouched.\n\nDetails: $e',
        );
      }
      return false;
    }

    closeProgressDialog();
    if (!context.mounted) return true;

    _refreshLiveBlocs(context);

    final isAuthenticated = await InjectionContainer.checkAuthStatusUseCase();
    if (!context.mounted) return true;

    if (isAuthenticated) {
      final target = await OnboardingNavigator.resolveCurrentStartScreen();
      if (!context.mounted) return true;
      messenger?.showSnackBar(
        SnackBar(
          content: Text(
            'Restored "${result.inspected.businessName}" (${result.totalRowsRestored} records).',
          ),
          backgroundColor: const Color(0xFF16A34A),
          behavior: SnackBarBehavior.floating,
        ),
      );
      await navigator.pushAndRemoveUntil(
        MaterialPageRoute(builder: (_) => target),
        (_) => false,
      );
      return true;
    }

    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          'Restored "${result.inspected.businessName}". Sign in to open your store.',
        ),
        backgroundColor: const Color(0xFF16A34A),
        behavior: SnackBarBehavior.floating,
      ),
    );

    if (navigateToSignInIfUnauthenticated) {
      try {
        await InjectionContainer.preferencesLocalDataSource.setHasSeenWelcome(
          true,
        );
      } catch (_) {}
      if (!context.mounted) return true;
      await navigator.pushAndRemoveUntil(
        MaterialPageRoute(
          builder: (_) => const SignInPage(showBackButton: false),
        ),
        (route) => false,
      );
    }
    return true;
  }

  static void _refreshLiveBlocs(BuildContext context) {
    try {
      context.read<AccountBloc>().add(const CheckAuthStatusEvent());
    } catch (_) {}
    try {
      context.read<DashboardBloc>().add(const LoadDashboardDataEvent());
    } catch (_) {}
    try {
      context.read<BillingBloc>().add(const LoadBillingDataEvent());
    } catch (_) {}
    try {
      context.read<QuickBillBloc>().add(const LoadQuickBillEvent());
    } catch (_) {}
    try {
      context.read<ProductsBloc>().add(const LoadProductsEvent());
    } catch (_) {}
    try {
      context.read<PartiesBloc>().add(const LoadPartiesEvent());
    } catch (_) {}
  }

  static Future<bool> _showDestructiveConfirmDialog(
    BuildContext context, {
    required ExcelRestoreSelection selection,
  }) async {
    final inspected = selection.inspected;
    final exportedLocal =
        DateFormat('d MMM yyyy, hh:mm a').format(inspected.exportedAtUtc.toLocal());
    final productsCount = inspected.actualSheetRowCounts['Products'] ?? 0;
    final partiesCount = inspected.actualSheetRowCounts['Parties'] ?? 0;
    final invoicesCount = inspected.actualSheetRowCounts['Invoices'] ?? 0;
    final quotesCount = inspected.actualSheetRowCounts['Quotes'] ?? 0;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const ValueKey('excel_restore_confirm_dialog'),
          title: const Text('Replace existing data?'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'File: ${selection.file.fileName}',
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 6),
                Text('Business: ${inspected.businessName}'),
                Text('Exported: $exportedLocal'),
                const SizedBox(height: 8),
                Text(
                  'Records: $productsCount products, $partiesCount parties, $invoicesCount invoices, $quotesCount quotes.',
                ),
                if (inspected.warnings.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Text(
                      'Notes:\n• ${inspected.warnings.take(3).join('\n• ')}',
                      style: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF92400E),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                const Text(
                  'Restoring will replace all current business records on this device. A safety backup of your current data will be saved first.',
                  style: TextStyle(fontSize: 13, color: Color(0xFF475569)),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              key: const ValueKey('confirm_excel_restore_button'),
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFDC2626),
                foregroundColor: Colors.white,
              ),
              child: const Text('Replace & Restore'),
            ),
          ],
        );
      },
    );
    return confirmed == true;
  }

  static Future<void> _showErrorDialog(
    BuildContext context, {
    required String title,
    required String message,
    bool offerBrowseAllFallback = false,
    VoidCallback? onBrowseAllFallback,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        key: const ValueKey('excel_restore_error_dialog'),
        title: Text(title),
        content: SingleChildScrollView(child: Text(message)),
        actions: [
          if (offerBrowseAllFallback && onBrowseAllFallback != null)
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                onBrowseAllFallback();
              },
              child: const Text('Browse all files'),
            ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
}
