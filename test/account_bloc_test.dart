import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/account_mock_datasource.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/account/presentation/bloc/account_state.dart';
import 'fixtures/user_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      accountDataSourceParam: AccountMockDataSource(initialProfile: testAnanyaProfile),
    );
  });

  group('AccountBloc Tests', () {
    test('initial state is AccountInitialState', () {
      final bloc = InjectionContainer.createAccountBloc();
      expect(bloc.state, isA<AccountInitialState>());
    });

    test('LoadAccountEvent emits Loading and Loaded with exact Ananya Stores profile', () async {
      final bloc = AccountBloc(
        getUserProfileUseCase: InjectionContainer.getUserProfileUseCase,
        updateUserProfileUseCase: InjectionContainer.updateUserProfileUseCase,
        logoutUseCase: InjectionContainer.logoutUseCase,
      );

      bloc.add(const LoadAccountEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<AccountLoadingState>(),
          predicate<AccountLoadedState>((state) {
            return state.profile.name == 'Ananya Varghese' &&
                state.profile.storeName == 'Ananya Stores' &&
                state.profile.initials == 'AV';
          }),
        ]),
      );
    });

    test('UpdateProfileEvent updates name and emits loaded with message', () async {
      final bloc = AccountBloc(
        getUserProfileUseCase: InjectionContainer.getUserProfileUseCase,
        updateUserProfileUseCase: InjectionContainer.updateUserProfileUseCase,
        logoutUseCase: InjectionContainer.logoutUseCase,
      );

      bloc.add(const LoadAccountEvent());
      final loaded = await bloc.stream.firstWhere((s) => s is AccountLoadedState) as AccountLoadedState;

      final updated = loaded.profile.copyWith(name: 'Ananya Varghese Menon');
      bloc.add(UpdateProfileEvent(updated));

      await expectLater(
        bloc.stream,
        emits(predicate<AccountLoadedState>((state) {
          return state.profile.name == 'Ananya Varghese Menon' &&
              state.userMessage == 'Profile updated successfully';
        })),
      );
    });

    test('LogoutEvent emits Loading and LoggedOut state', () async {
      final bloc = AccountBloc(
        getUserProfileUseCase: InjectionContainer.getUserProfileUseCase,
        updateUserProfileUseCase: InjectionContainer.updateUserProfileUseCase,
        logoutUseCase: InjectionContainer.logoutUseCase,
      );

      bloc.add(const LogoutEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<AccountLoadingState>(),
          isA<AccountLoggedOutState>(),
        ]),
      );
    });

    test('CheckAuthStatusEvent emits LoadedState when authenticated', () async {
      final bloc = AccountBloc(
        getUserProfileUseCase: InjectionContainer.getUserProfileUseCase,
        updateUserProfileUseCase: InjectionContainer.updateUserProfileUseCase,
        logoutUseCase: InjectionContainer.logoutUseCase,
        checkAuthStatusUseCase: InjectionContainer.checkAuthStatusUseCase,
        setAuthStatusUseCase: InjectionContainer.setAuthStatusUseCase,
        getOnboardingPreferencesUseCase: InjectionContainer.getOnboardingPreferencesUseCase,
        saveOnboardingPreferencesUseCase: InjectionContainer.saveOnboardingPreferencesUseCase,
      );

      bloc.add(const CheckAuthStatusEvent());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<AccountLoadingState>(),
          isA<AccountLoadedState>(),
        ]),
      );
    });

    test('SetAuthStatusEvent(false) emits AccountUnauthenticatedState', () async {
      final bloc = AccountBloc(
        getUserProfileUseCase: InjectionContainer.getUserProfileUseCase,
        updateUserProfileUseCase: InjectionContainer.updateUserProfileUseCase,
        logoutUseCase: InjectionContainer.logoutUseCase,
        checkAuthStatusUseCase: InjectionContainer.checkAuthStatusUseCase,
        setAuthStatusUseCase: InjectionContainer.setAuthStatusUseCase,
        getOnboardingPreferencesUseCase: InjectionContainer.getOnboardingPreferencesUseCase,
        saveOnboardingPreferencesUseCase: InjectionContainer.saveOnboardingPreferencesUseCase,
      );

      bloc.add(const SetAuthStatusEvent(false));

      await expectLater(
        bloc.stream,
        emitsInOrder([
          isA<AccountLoadingState>(),
          isA<AccountUnauthenticatedState>(),
        ]),
      );
    });
  });
}
