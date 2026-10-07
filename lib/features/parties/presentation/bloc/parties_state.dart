import 'package:equatable/equatable.dart';
import '../../domain/entities/parties_summary.dart';
import '../../domain/entities/party_item.dart';

abstract class PartiesState extends Equatable {
  const PartiesState();

  @override
  List<Object?> get props => [];
}

class PartiesInitialState extends PartiesState {
  const PartiesInitialState();
}

class PartiesLoadingState extends PartiesState {
  const PartiesLoadingState();
}

class PartiesLoadedState extends PartiesState {
  final List<PartyItem> allParties;
  final List<PartyItem> filteredParties;
  final PartiesSummary summary;
  final String searchQuery;
  final PartyStatus? selectedStatus;
  final String? userMessage;

  const PartiesLoadedState({
    required this.allParties,
    required this.filteredParties,
    required this.summary,
    this.searchQuery = '',
    this.selectedStatus,
    this.userMessage,
  });

  PartiesLoadedState copyWith({
    List<PartyItem>? allParties,
    List<PartyItem>? filteredParties,
    PartiesSummary? summary,
    String? searchQuery,
    PartyStatus? selectedStatus,
    bool clearStatus = false,
    String? userMessage,
  }) {
    return PartiesLoadedState(
      allParties: allParties ?? this.allParties,
      filteredParties: filteredParties ?? this.filteredParties,
      summary: summary ?? this.summary,
      searchQuery: searchQuery ?? this.searchQuery,
      selectedStatus:
          clearStatus ? null : (selectedStatus ?? this.selectedStatus),
      userMessage: userMessage,
    );
  }

  @override
  List<Object?> get props => [
        allParties,
        filteredParties,
        summary,
        searchQuery,
        selectedStatus,
        userMessage,
      ];
}

class PartiesErrorState extends PartiesState {
  final String message;

  const PartiesErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
