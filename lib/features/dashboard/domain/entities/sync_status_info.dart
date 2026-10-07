import 'package:equatable/equatable.dart';

/// Domain entity representing offline synchronization state.
class SyncStatusInfo extends Equatable {
  final int offlineQueuedSalesCount;
  final bool isPending;

  const SyncStatusInfo({
    required this.offlineQueuedSalesCount,
    required this.isPending,
  });

  @override
  List<Object?> get props => [offlineQueuedSalesCount, isPending];
}
