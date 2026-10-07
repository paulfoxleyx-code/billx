import '../../domain/entities/sync_status_info.dart';

class SyncStatusModel extends SyncStatusInfo {
  const SyncStatusModel({
    required super.offlineQueuedSalesCount,
    required super.isPending,
  });

  factory SyncStatusModel.fromJson(Map<String, dynamic> json) {
    return SyncStatusModel(
      offlineQueuedSalesCount: json['offlineQueuedSalesCount'] as int,
      isPending: json['isPending'] as bool,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'offlineQueuedSalesCount': offlineQueuedSalesCount,
      'isPending': isPending,
    };
  }
}
