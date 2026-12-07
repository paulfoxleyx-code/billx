import 'package:flutter/material.dart';

import '../../../../core/backup/excel/backup_status.dart';
import '../../../../core/backup/excel/backup_status_formatter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/di/injection_container.dart';
import '../../domain/entities/account_plan.dart';
import '../../domain/usecases/save_excel_backup_usecase.dart';
import '../../domain/usecases/upload_backup_to_cloud_usecase.dart';
import '../utils/excel_restore_coordinator.dart';

/// Display mode for the reusable [BackupActions] widget.
enum BackupActionsLayout {
  /// Compact horizontal bar for Dashboard `SyncStatusCard`: one-line
  /// last-saved text plus Save and Cloud icon buttons.
  compact,

  /// Full controls for `SyncPage` and `Backup & Export`: last-saved line,
  /// primary `"Save to..."` button, and `"Upload to cloud"` icon button.
  full,
}

/// Reusable backup action bar shared across Dashboard (`SyncStatusCard`),
/// `SyncPage`, and `BackupAndExportPage`.
class BackupActions extends StatefulWidget {
  final BackupActionsLayout layout;
  final BackupStatus? initialStatus;
  final Future<BackupStatus> Function()? loadStatus;
  final SaveExcelBackupUseCase? saveUseCase;
  final UploadBackupToCloudUseCase? cloudUploadUseCase;
  final FirstManualSaveNoticeStore? noticeStore;
  final VoidCallback? onUploadToCloud;
  final ValueChanged<BackupStatus>? onStatusChanged;
  final DateTime Function()? clock;
  final bool? showCloudUploadOverride;
  final Key? saveButtonKey;
  final Key? cloudButtonKey;
  final Key? statusLabelKey;

  const BackupActions({
    super.key,
    this.layout = BackupActionsLayout.full,
    this.initialStatus,
    this.loadStatus,
    this.saveUseCase,
    this.cloudUploadUseCase,
    this.noticeStore,
    this.onUploadToCloud,
    this.onStatusChanged,
    this.clock,
    this.showCloudUploadOverride,
    this.saveButtonKey,
    this.cloudButtonKey,
    this.statusLabelKey,
  });

  @override
  State<BackupActions> createState() => _BackupActionsState();
}

class _BackupActionsState extends State<BackupActions> {
  late BackupStatus _status;
  bool _isExporting = false;

  @override
  void initState() {
    super.initState();
    _status = widget.initialStatus ?? BackupStatus.empty;
    BackupStatusStore.revision.addListener(_onRevisionChanged);
    if (widget.initialStatus == null || widget.loadStatus != null) {
      _refreshStatus();
    }
  }

  @override
  void didUpdateWidget(covariant BackupActions oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialStatus != null &&
        widget.initialStatus != oldWidget.initialStatus) {
      _status = widget.initialStatus!;
    }
  }

  @override
  void dispose() {
    BackupStatusStore.revision.removeListener(_onRevisionChanged);
    super.dispose();
  }

  void _onRevisionChanged() {
    if (!mounted || _isExporting) return;
    if (widget.initialStatus != null && widget.loadStatus == null) return;
    _refreshStatus();
  }

  Future<void> _refreshStatus() async {
    try {
      final loaded = await (widget.loadStatus?.call() ??
          (widget.saveUseCase?.loadStatus() ??
              InjectionContainer.backupStatusStore.load()));
      if (!mounted) return;
      setState(() => _status = loaded);
    } catch (_) {}
  }

  Future<void> _handleSaveTo() async {
    if (_isExporting) return;
    setState(() => _isExporting = true);
    try {
      final updated = await ExcelRestoreCoordinator.runInteractiveSaveTo(
        context,
        useCase: widget.saveUseCase,
        noticeStore: widget.noticeStore,
        showProgressDialog: false,
      );
      if (mounted && updated != null) {
        setState(() => _status = updated);
        widget.onStatusChanged?.call(updated);
      }
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  Future<void> _handleUploadToCloud() async {
    if (_isExporting) return;
    if (widget.onUploadToCloud != null) {
      widget.onUploadToCloud!();
      return;
    }
    setState(() => _isExporting = true);
    try {
      await ExcelRestoreCoordinator.runInteractiveCloudUpload(
        context,
        useCase: widget.cloudUploadUseCase,
      );
    } finally {
      if (mounted) {
        setState(() => _isExporting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final display = BackupStatusFormatter.formatLastSaved(
      _status,
      nowLocal: widget.clock?.call(),
    );
    final statusColor = display.isNotSavedYet
        ? const Color(0xFFDC2626)
        : const Color(0xFF475569);

    final statusWidget = Text(
      display.text,
      key: widget.statusLabelKey ?? const ValueKey('backup_actions_last_saved_text'),
      maxLines: 1,
      overflow: TextOverflow.ellipsis,
      style: TextStyle(
        fontSize: 13,
        fontWeight: display.isNotSavedYet ? FontWeight.w600 : FontWeight.w500,
        color: statusColor,
      ),
    );

    final showCloudUpload =
        widget.showCloudUploadOverride ?? AccountPlanProvider.isCloudUploadVisible;

    if (widget.layout == BackupActionsLayout.compact) {
      return Row(
        children: [
          Expanded(child: statusWidget),
          const SizedBox(width: 4),
          _buildSaveIconButton(),
          if (showCloudUpload) _buildCloudIconButton(),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        statusWidget,
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: ElevatedButton.icon(
                key: widget.saveButtonKey ??
                    const ValueKey('backup_actions_save_button'),
                onPressed: _isExporting ? null : _handleSaveTo,
                icon: _isExporting
                    ? const SizedBox(
                        key: ValueKey('backup_actions_export_spinner'),
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white,
                        ),
                      )
                    : const Icon(Icons.save_alt_outlined, size: 18),
                label: Text(_isExporting ? 'Saving...' : 'Save to...'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                  ),
                ),
              ),
            ),
            if (showCloudUpload) ...[
              const SizedBox(width: 8),
              _buildCloudIconButton(outlined: true),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildSaveIconButton() {
    return Semantics(
      label: 'Save to...',
      button: true,
      enabled: !_isExporting,
      child: IconButton(
        key: widget.saveButtonKey ?? const ValueKey('backup_actions_save_button'),
        tooltip: 'Save to...',
        onPressed: _isExporting ? null : _handleSaveTo,
        visualDensity: VisualDensity.compact,
        constraints: const BoxConstraints(minWidth: 36, minHeight: 36),
        icon: _isExporting
            ? const SizedBox(
                key: ValueKey('backup_actions_export_spinner'),
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(
                Icons.save_alt_outlined,
                size: 20,
                color: AppColors.primaryBlue,
              ),
      ),
    );
  }

  Widget _buildCloudIconButton({bool outlined = false}) {
    final button = IconButton(
      key: widget.cloudButtonKey ??
          const ValueKey('backup_actions_cloud_button'),
      tooltip: 'Upload to cloud',
      onPressed: _isExporting ? null : _handleUploadToCloud,
      visualDensity: outlined ? VisualDensity.standard : VisualDensity.compact,
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
      style: outlined
          ? IconButton.styleFrom(
              side: const BorderSide(color: Color(0xFFCBD5E1), width: 1.2),
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
            )
          : null,
      icon: const Icon(
        Icons.cloud_upload_outlined,
        size: 20,
        color: AppColors.primaryBlue,
      ),
    );

    return Semantics(
      label: 'Upload to cloud',
      button: true,
      enabled: !_isExporting,
      child: button,
    );
  }
}
