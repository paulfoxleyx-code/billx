import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/parties/data/datasources/parties_mock_datasource.dart';
import 'package:billx/features/parties/domain/entities/party_item.dart';
import 'package:billx/features/parties/presentation/bloc/parties_bloc.dart';
import 'package:billx/features/parties/presentation/bloc/parties_event.dart';
import 'package:billx/features/parties/presentation/bloc/parties_state.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      partiesDataSourceParam: PartiesMockDataSource(initialParties: testParties),
    );
  });

  tearDown(() {});

  group('PartiesBloc Tests', () {
    test('initial state is PartiesInitialState', () {
      final bloc = InjectionContainer.createPartiesBloc();
      expect(bloc.state, isA<PartiesInitialState>());
    });

    test('LoadPartiesEvent emits Loading and Loaded with exact Figma ₹41,450 total outstanding', () async {
      final bloc = PartiesBloc(
        getPartiesUseCase: InjectionContainer.getPartiesUseCase,
        getPartiesSummaryUseCase: InjectionContainer.getPartiesSummaryUseCase,
        addPartyUseCase: InjectionContainer.addPartyUseCase,
        deletePartyUseCase: InjectionContainer.deletePartyUseCase,
      );

      bloc.add(const LoadPartiesEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<PartiesLoadingState>(),
          predicate<PartiesLoadedState>((state) {
            final hasSummary = state.summary.totalOutstanding == 41450.0 &&
                state.summary.unpaidInvoicesCount == 8;
            final hasKavya = state.allParties.any((p) => p.name == 'Kavya Traders');
            final hasCityMart = state.allParties.any((p) => p.name == 'City Mart');
            return hasSummary && hasKavya && hasCityMart;
          }),
        ]),
      );
    });

    test('SearchPartiesEvent filters parties by name query', () async {
      final bloc = PartiesBloc(
        getPartiesUseCase: InjectionContainer.getPartiesUseCase,
        getPartiesSummaryUseCase: InjectionContainer.getPartiesSummaryUseCase,
        addPartyUseCase: InjectionContainer.addPartyUseCase,
        deletePartyUseCase: InjectionContainer.deletePartyUseCase,
      );

      bloc.add(const LoadPartiesEvent());
      await bloc.stream.firstWhere((s) => s is PartiesLoadedState);

      bloc.add(const SearchPartiesEvent('Kavya'));

      await expectLater(
        bloc.stream,
        emits(predicate<PartiesLoadedState>((state) {
          return state.filteredParties.length == 1 &&
              state.filteredParties.first.name == 'Kavya Traders';
        })),
      );
    });

    test('SearchPartiesEvent filters parties by phone number query', () async {
      final bloc = PartiesBloc(
        getPartiesUseCase: InjectionContainer.getPartiesUseCase,
        getPartiesSummaryUseCase: InjectionContainer.getPartiesSummaryUseCase,
        addPartyUseCase: InjectionContainer.addPartyUseCase,
        deletePartyUseCase: InjectionContainer.deletePartyUseCase,
      );

      bloc.add(const LoadPartiesEvent());
      await bloc.stream.firstWhere((s) => s is PartiesLoadedState);

      bloc.add(const SearchPartiesEvent('98470'));

      await expectLater(
        bloc.stream,
        emits(predicate<PartiesLoadedState>((state) {
          return state.filteredParties.any((p) => p.name == 'Rahul Menon');
        })),
      );
    });

    test('FilterPartiesByStatusEvent filters parties by status', () async {
      final bloc = PartiesBloc(
        getPartiesUseCase: InjectionContainer.getPartiesUseCase,
        getPartiesSummaryUseCase: InjectionContainer.getPartiesSummaryUseCase,
        addPartyUseCase: InjectionContainer.addPartyUseCase,
        deletePartyUseCase: InjectionContainer.deletePartyUseCase,
      );

      bloc.add(const LoadPartiesEvent());
      await bloc.stream.firstWhere((s) => s is PartiesLoadedState);

      bloc.add(const FilterPartiesByStatusEvent(PartyStatus.settled));

      await expectLater(
        bloc.stream,
        emits(predicate<PartiesLoadedState>((state) {
          return state.filteredParties.every((p) => p.status == PartyStatus.settled) &&
              state.filteredParties.any((p) => p.name == 'Kavya Traders') &&
              state.filteredParties.any((p) => p.name == 'Meera Stores');
        })),
      );
    });

    test('AddPartyEvent prepends party to the list', () async {
      final bloc = PartiesBloc(
        getPartiesUseCase: InjectionContainer.getPartiesUseCase,
        getPartiesSummaryUseCase: InjectionContainer.getPartiesSummaryUseCase,
        addPartyUseCase: InjectionContainer.addPartyUseCase,
        deletePartyUseCase: InjectionContainer.deletePartyUseCase,
      );

      bloc.add(const LoadPartiesEvent());
      await bloc.stream.firstWhere((s) => s is PartiesLoadedState);

      const newParty = PartyItem(
        id: 'party_new_1',
        name: 'Zenith Retail',
        phoneNumber: '+91 99999 88888',
        initials: 'ZR',
        balance: 3500.0,
        status: PartyStatus.owesYou,
      );

      bloc.add(const AddPartyEvent(newParty));

      await expectLater(
        bloc.stream,
        emits(predicate<PartiesLoadedState>((state) {
          return state.allParties.first.name == 'Zenith Retail' &&
              state.userMessage != null;
        })),
      );
    });

    test('DeletePartyEvent removes party from the list', () async {
      final bloc = PartiesBloc(
        getPartiesUseCase: InjectionContainer.getPartiesUseCase,
        getPartiesSummaryUseCase: InjectionContainer.getPartiesSummaryUseCase,
        addPartyUseCase: InjectionContainer.addPartyUseCase,
        deletePartyUseCase: InjectionContainer.deletePartyUseCase,
      );

      bloc.add(const LoadPartiesEvent());
      await bloc.stream.firstWhere((s) => s is PartiesLoadedState);

      bloc.add(const DeletePartyEvent('party_1'));

      await expectLater(
        bloc.stream,
        emits(predicate<PartiesLoadedState>((state) {
          return !state.allParties.any((p) => p.id == 'party_1');
        })),
      );
    });
  });
}
