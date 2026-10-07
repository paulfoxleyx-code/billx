import 'package:equatable/equatable.dart';
import '../../domain/entities/party_item.dart';

abstract class PartiesEvent extends Equatable {
  const PartiesEvent();

  @override
  List<Object?> get props => [];
}

class LoadPartiesEvent extends PartiesEvent {
  const LoadPartiesEvent();
}

class SearchPartiesEvent extends PartiesEvent {
  final String query;

  const SearchPartiesEvent(this.query);

  @override
  List<Object?> get props => [query];
}

class FilterPartiesByStatusEvent extends PartiesEvent {
  final PartyStatus? status;

  const FilterPartiesByStatusEvent(this.status);

  @override
  List<Object?> get props => [status];
}

class AddPartyEvent extends PartiesEvent {
  final PartyItem party;

  const AddPartyEvent(this.party);

  @override
  List<Object?> get props => [party];
}

class UpdatePartyEvent extends PartiesEvent {
  final PartyItem party;

  const UpdatePartyEvent(this.party);

  @override
  List<Object?> get props => [party];
}

class DeletePartyEvent extends PartiesEvent {
  final String partyId;

  const DeletePartyEvent(this.partyId);

  @override
  List<Object?> get props => [partyId];
}
