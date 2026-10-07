import 'package:flutter_bloc/flutter_bloc.dart';
import '../../domain/entities/parties_summary.dart';
import '../../domain/entities/party_item.dart';
import '../../domain/usecases/add_party_usecase.dart';
import '../../domain/usecases/delete_party_usecase.dart';
import '../../domain/usecases/get_parties_summary_usecase.dart';
import '../../domain/usecases/get_parties_usecase.dart';
import 'parties_event.dart';
import 'parties_state.dart';

class PartiesBloc extends Bloc<PartiesEvent, PartiesState> {
  final GetPartiesUseCase getPartiesUseCase;
  final GetPartiesSummaryUseCase getPartiesSummaryUseCase;
  final AddPartyUseCase addPartyUseCase;
  final DeletePartyUseCase deletePartyUseCase;

  PartiesBloc({
    required this.getPartiesUseCase,
    required this.getPartiesSummaryUseCase,
    required this.addPartyUseCase,
    required this.deletePartyUseCase,
  }) : super(const PartiesInitialState()) {
    on<LoadPartiesEvent>(_onLoadParties);
    on<SearchPartiesEvent>(_onSearchParties);
    on<FilterPartiesByStatusEvent>(_onFilterStatus);
    on<AddPartyEvent>(_onAddParty);
    on<UpdatePartyEvent>(_onUpdateParty);
    on<DeletePartyEvent>(_onDeleteParty);
  }

  Future<void> _onLoadParties(
    LoadPartiesEvent event,
    Emitter<PartiesState> emit,
  ) async {
    emit(const PartiesLoadingState());
    try {
      final parties = await getPartiesUseCase();
      final summary = await getPartiesSummaryUseCase();

      emit(PartiesLoadedState(
        allParties: parties,
        filteredParties: parties,
        summary: summary,
      ));
    } catch (e) {
      emit(PartiesErrorState(e.toString()));
    }
  }

  void _onSearchParties(
    SearchPartiesEvent event,
    Emitter<PartiesState> emit,
  ) {
    if (state is PartiesLoadedState) {
      final currentState = state as PartiesLoadedState;
      final filtered = _filterParties(
        currentState.allParties,
        event.query,
        currentState.selectedStatus,
      );

      emit(currentState.copyWith(
        searchQuery: event.query,
        filteredParties: filtered,
      ));
    }
  }

  void _onFilterStatus(
    FilterPartiesByStatusEvent event,
    Emitter<PartiesState> emit,
  ) {
    if (state is PartiesLoadedState) {
      final currentState = state as PartiesLoadedState;
      final filtered = _filterParties(
        currentState.allParties,
        currentState.searchQuery,
        event.status,
      );

      emit(currentState.copyWith(
        selectedStatus: event.status,
        clearStatus: event.status == null,
        filteredParties: filtered,
      ));
    }
  }

  Future<void> _onAddParty(
    AddPartyEvent event,
    Emitter<PartiesState> emit,
  ) async {
    if (state is PartiesLoadedState) {
      final currentState = state as PartiesLoadedState;
      try {
        await addPartyUseCase(event.party);
        final updatedAll = [event.party, ...currentState.allParties];
        final filtered = _filterParties(
          updatedAll,
          currentState.searchQuery,
          currentState.selectedStatus,
        );
        final updatedSummary = _calculateSummary(updatedAll);

        emit(currentState.copyWith(
          allParties: updatedAll,
          filteredParties: filtered,
          summary: updatedSummary,
          userMessage: 'Party ${event.party.name} added successfully',
        ));
      } catch (e) {
        emit(PartiesErrorState('Failed to add party: $e'));
      }
    }
  }

  void _onUpdateParty(UpdatePartyEvent event, Emitter<PartiesState> emit) {
    if (state is PartiesLoadedState) {
      final currentState = state as PartiesLoadedState;
      final updatedAll = currentState.allParties.map((party) {
        return party.id == event.party.id ? event.party : party;
      }).toList();
      emit(currentState.copyWith(
        allParties: updatedAll,
        filteredParties: _filterParties(updatedAll, currentState.searchQuery, currentState.selectedStatus),
        summary: _calculateSummary(updatedAll),
        userMessage: 'Party ${event.party.name} updated successfully',
      ));
    }
  }

  Future<void> _onDeleteParty(
    DeletePartyEvent event,
    Emitter<PartiesState> emit,
  ) async {
    if (state is PartiesLoadedState) {
      final currentState = state as PartiesLoadedState;
      try {
        await deletePartyUseCase(event.partyId);
        final updatedAll = currentState.allParties
            .where((p) => p.id != event.partyId)
            .toList();
        final filtered = _filterParties(
          updatedAll,
          currentState.searchQuery,
          currentState.selectedStatus,
        );
        final updatedSummary = _calculateSummary(updatedAll);

        emit(currentState.copyWith(
          allParties: updatedAll,
          filteredParties: filtered,
          summary: updatedSummary,
          userMessage: 'Party deleted',
        ));
      } catch (e) {
        emit(PartiesErrorState('Failed to delete party: $e'));
      }
    }
  }

  List<PartyItem> _filterParties(
    List<PartyItem> parties,
    String query,
    PartyStatus? status,
  ) {
    return parties.where((p) {
      final matchesQuery = query.isEmpty ||
          p.name.toLowerCase().contains(query.toLowerCase()) ||
          p.phoneNumber.replaceAll(' ', '').contains(query.replaceAll(' ', ''));

      final matchesStatus = status == null || p.status == status;

      return matchesQuery && matchesStatus;
    }).toList();
  }

  PartiesSummary _calculateSummary(List<PartyItem> parties) {
    final totalOutstanding = parties.fold<double>(
      0.0,
      (sum, p) => sum + (p.balance > 0 ? p.balance : 0.0),
    );
    final unpaidInvoicesCount = parties.where((p) => p.balance > 0).length;

    return PartiesSummary(
      totalOutstanding: totalOutstanding,
      unpaidInvoicesCount: unpaidInvoicesCount,
      totalPartiesCount: parties.length,
    );
  }
}
