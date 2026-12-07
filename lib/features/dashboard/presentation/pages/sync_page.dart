import 'package:flutter/material.dart';

import '../../../../core/backup/excel/auto_backup_settings.dart';
import '../../../../core/backup/excel/backup_scheduler.dart';
import '../../../../core/backup/excel/backup_status.dart';
import '../../../../core/backup/excel/backup_status_formatter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../account/domain/usecases/restore_excel_backup_usecase.dart';
import '../../../account/domain/usecases/save_excel_backup_usecase.dart';
import '../../../account/domain/usecases/upload_backup_to_cloud_usecase.dart';
import '../../../account/presentation/pages/backup_and_export_page.dart';
import '../../../account/presentation/widgets/backup_actions.dart';

/// Backup & Sync destination opened from the Dashboard [SyncStatusCard].
///
/// Hosts the full [BackupActions] controls at the top followed by a direct
/// shortcut to auto-save schedule settings & restore in [BackupAndExportPage].
class SyncPage extends StatefulWidget {
  final BackupStatus? initialStatus;
  final SaveExcelBackupUseCase? saveUseCase;
  final UploadBackupToCloudUseCase? cloudUploadUseCase;
  final RestoreExcelBackupUseCase? restoreUseCase;
  final AutoBackupSettingsStore? autoSettingsStore;
  final BackupScheduler? backupScheduler;
  final FirstManualSaveNoticeStore? noticeStore;
  final VoidCallback? onUploadToCloud;
  final DateTime Function()? clock;

  const SyncPage({
    super.key,
    this.initialStatus,
    this.saveUseCase,
    this.cloudUploadUseCase,
    this.restoreUseCase,
    this.autoSettingsStore,
    this.backupScheduler,
    this.noticeStore,
    this.onUploadToCloud,
    this.clock,
  });

  @override
  State<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends State<SyncPage> {
  AutoBackupSettings _settings = const AutoBackupSettings();

  @override
  void initState() {
    super.initState();
    _loadAutoSettings();
  }

  Future<void> _loadAutoSettings() async {
    try {
      final loaded = await (widget.autoSettingsStore ??
              InjectionContainer.autoBackupSettingsStore)
          .load();
      if (mounted) {
        setState(() => _settings = loaded);
      }
    } catch (_) {}
  }

  Future<void> _openBackupAndExport() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BackupAndExportPage(
          excelSaveUseCase: widget.saveUseCase,
          cloudUploadUseCase: widget.cloudUploadUseCase,
          excelRestoreUseCase: widget.restoreUseCase,
          autoSettingsStore: widget.autoSettingsStore,
          backupScheduler: widget.backupScheduler,
        ),
      ),
    );
    await _loadAutoSettings();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CommonAppBar(
        title: 'Backup & Sync',
        subtitle: 'Device snapshot controls',
        showBackButton: true,
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (_) => _buildBody(AppDimensions.screenPaddingMobile),
          tablet: (_) => _buildConstrainedBody(maxWidth: 680),
          desktop: (_) => _buildConstrainedBody(maxWidth: 760),
        ),
      ),
    );
  }

  Widget _buildConstrainedBody({required double maxWidth}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: maxWidth),
        child: _buildBody(const EdgeInsets.all(24)),
      ),
    );
  }

  Widget _buildBody(EdgeInsets padding) {
    return SingleChildScrollView(
      padding: padding,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: AppColors.searchBarBg,
              borderRadius: AppDimensions.borderRadiusLarge,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: BackupActions(
              layout: BackupActionsLayout.full,
              initialStatus: widget.initialStatus,
              saveUseCase: widget.saveUseCase,
              cloudUploadUseCase: widget.cloudUploadUseCase,
              noticeStore: widget.noticeStore,
              onUploadToCloud: widget.onUploadToCloud,
              clock: widget.clock,
            ),
          ),
          const SizedBox(height: 16),
          InkWell(
            key: const ValueKey('sync_page_open_backup_settings_tile'),
            onTap: _openBackupAndExport,
            borderRadius: AppDimensions.borderRadiusLarge,
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.iconBgBlue,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.schedule_outlined,
                      color: AppColors.primaryBlue,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Auto-save & Restore',
                          style: AppTextStyles.cardTitle.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          _settings.enabled
                              ? 'Daily around ${_settings.formattedTime12h()}'
                              : 'Auto-save daily is off',
                          style: AppTextStyles.cardSubtitle,
                        ),
                      ],
                    ),
                  ),
                  const Icon(
                    Icons.chevron_right,
                    color: AppColors.textSecondary,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
