import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../domain/entities/sync_status_info.dart';

/// Card showing offline synchronization state with pending indicator.
class SyncStatusCard extends StatelessWidget {
  final SyncStatusInfo syncStatus;
  final VoidCallback? onSyncTap;

  const SyncStatusCard({
    super.key,
    required this.syncStatus,
    this.onSyncTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onSyncTap,
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 14.0),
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
            // Cloud Icon inside soft blue circle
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

            // Middle Text Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Sync status',
                    style: AppTextStyles.cardTitle,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    syncStatus.offlineQueuedSalesCount > 0
                        ? '${syncStatus.offlineQueuedSalesCount} offline sales queued'
                        : 'All sales synced',
                    style: AppTextStyles.cardSubtitle,
                  ),
                ],
              ),
            ),

            const SizedBox(width: 8),

            // Status Pill (e.g. • Pending or • Synced)
            Flexible(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12.0, vertical: 6.0),
                decoration: BoxDecoration(
                  color: syncStatus.isPending ? AppColors.statusPendingBg : AppColors.statusPaidBg,
                  borderRadius: AppDimensions.borderRadiusPill,
                  border: Border.all(
                    color: syncStatus.isPending ? AppColors.statusPendingBorder : AppColors.statusPaidBorder,
                    width: 1.2,
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      width: 7,
                      height: 7,
                      decoration: BoxDecoration(
                        color: syncStatus.isPending ? AppColors.statusPendingDot : AppColors.statusPaidDot,
                        shape: BoxShape.circle,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        syncStatus.isPending ? 'Pending' : 'Synced',
                        style: AppTextStyles.pillBadgeText.copyWith(
                          color: syncStatus.isPending ? AppColors.statusPendingText : AppColors.statusPaidText,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
