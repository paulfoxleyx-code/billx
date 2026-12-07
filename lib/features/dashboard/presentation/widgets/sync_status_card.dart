import 'package:flutter/material.dart';

import '../../../../core/backup/excel/backup_status.dart';
import '../../../../core/backup/excel/backup_status_formatter.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../account/domain/usecases/save_excel_backup_usecase.dart';
import '../../../account/domain/usecases/upload_backup_to_cloud_usecase.dart';
import '../../../account/presentation/widgets/backup_actions.dart';
import '../../domain/entities/sync_status_info.dart';
import '../pages/sync_page.dart';

/// Dashboard card surfacing real local Excel backup status and compact
/// Save / Cloud actions, opening [SyncPage] on tap.
class SyncStatusCard extends StatelessWidget {
  final SyncStatusInfo? syncStatus;
  final VoidCallback? onSyncTap;
  final VoidCallback? onTap;
  final BackupStatus? initialBackupStatus;
  final Future<BackupStatus> Function()? loadBackupStatus;
  final SaveExcelBackupUseCase? saveUseCase;
  final UploadBackupToCloudUseCase? cloudUploadUseCase;
  final FirstManualSaveNoticeStore? noticeStore;
  final VoidCallback? onUploadToCloud;
  final DateTime Function()? clock;

  const SyncStatusCard({
    super.key,
    this.syncStatus,
    this.onSyncTap,
    this.onTap,
    this.initialBackupStatus,
    this.loadBackupStatus,
    this.saveUseCase,
    this.cloudUploadUseCase,
    this.noticeStore,
    this.onUploadToCloud,
    this.clock,
  });

  @override
  Widget build(BuildContext context) {
    final handleTap = onTap ??
        onSyncTap ??
        () => Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => SyncPage(
                  initialStatus: initialBackupStatus,
                  saveUseCase: saveUseCase,
                  cloudUploadUseCase: cloudUploadUseCase,
                  noticeStore: noticeStore,
                  onUploadToCloud: onUploadToCloud,
                  clock: clock,
                ),
              ),
            );

    return InkWell(
      key: const ValueKey('sync_status_card'),
      onTap: handleTap,
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 12.0),
        decoration: BoxDecoration(
          color: AppColors.background,
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(
            color: AppColors.cardBorder,
            width: 1,
          ),
          boxShadow: const [
            BoxShadow(
              color: AppColors.cardShadow,
              offset: Offset(0, 2),
              blurRadius: 6,
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: const BoxDecoration(
                color: AppColors.iconBgBlue,
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.cloud_outlined,
                color: AppColors.primaryBlue,
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Excel Backup',
                    style: AppTextStyles.cardTitle,
                  ),
                  const SizedBox(height: 2),
                  BackupActions(
                    layout: BackupActionsLayout.compact,
                    initialStatus: initialBackupStatus,
                    loadStatus: loadBackupStatus,
                    saveUseCase: saveUseCase,
                    cloudUploadUseCase: cloudUploadUseCase,
                    noticeStore: noticeStore,
                    onUploadToCloud: onUploadToCloud,
                    clock: clock,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
