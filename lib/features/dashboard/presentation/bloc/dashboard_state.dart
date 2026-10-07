import 'package:equatable/equatable.dart';
import '../../domain/usecases/get_dashboard_data_usecase.dart';

abstract class DashboardState extends Equatable {
  const DashboardState();

  @override
  List<Object?> get props => [];
}

class DashboardInitialState extends DashboardState {
  const DashboardInitialState();
}

class DashboardLoadingState extends DashboardState {
  const DashboardLoadingState();
}

class DashboardLoadedState extends DashboardState {
  final DashboardData data;
  final bool isSyncing;

  const DashboardLoadedState({
    required this.data,
    this.isSyncing = false,
  });

  DashboardLoadedState copyWith({
    DashboardData? data,
    bool? isSyncing,
  }) {
    return DashboardLoadedState(
      data: data ?? this.data,
      isSyncing: isSyncing ?? this.isSyncing,
    );
  }

  @override
  List<Object?> get props => [data, isSyncing];
}

class DashboardErrorState extends DashboardState {
  final String message;

  const DashboardErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
