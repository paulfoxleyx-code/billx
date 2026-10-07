import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/usecases/check_auth_status_usecase.dart';
import '../../domain/usecases/get_onboarding_preferences_usecase.dart';
import '../../domain/usecases/get_user_profile_usecase.dart';
import '../../domain/usecases/logout_usecase.dart';
import '../../domain/usecases/save_onboarding_preferences_usecase.dart';
import '../../domain/usecases/set_auth_status_usecase.dart';
import '../../domain/usecases/update_user_profile_usecase.dart';
import 'account_event.dart';
import 'account_state.dart';

class AccountBloc extends Bloc<AccountEvent, AccountState> {
  final GetUserProfileUseCase getUserProfileUseCase;
  final UpdateUserProfileUseCase updateUserProfileUseCase;
  final LogoutUseCase logoutUseCase;
  final CheckAuthStatusUseCase? checkAuthStatusUseCase;
  final SetAuthStatusUseCase? setAuthStatusUseCase;
  final GetOnboardingPreferencesUseCase? getOnboardingPreferencesUseCase;
  final SaveOnboardingPreferencesUseCase? saveOnboardingPreferencesUseCase;

  AccountBloc({
    required this.getUserProfileUseCase,
    required this.updateUserProfileUseCase,
    required this.logoutUseCase,
    this.checkAuthStatusUseCase,
    this.setAuthStatusUseCase,
    this.getOnboardingPreferencesUseCase,
    this.saveOnboardingPreferencesUseCase,
  }) : super(const AccountInitialState()) {
    on<LoadAccountEvent>(_onLoadAccount);
    on<UpdateProfileEvent>(_onUpdateProfile);
    on<SavePreferencesEvent>(_onSavePreferences);
    on<LogoutEvent>(_onLogout);
    on<CheckAuthStatusEvent>(_onCheckAuthStatus);
    on<SetAuthStatusEvent>(_onSetAuthStatus);
  }

  Future<void> _onCheckAuthStatus(
    CheckAuthStatusEvent event,
    Emitter<AccountState> emit,
  ) async {
    emit(const AccountLoadingState());
    try {
      final isAuth = checkAuthStatusUseCase != null
          ? await checkAuthStatusUseCase!()
          : true;
      if (isAuth) {
        final profile = await getUserProfileUseCase();
        final preferences = getOnboardingPreferencesUseCase != null
            ? await getOnboardingPreferencesUseCase!()
            : const OnboardingPreferences();
        emit(AccountLoadedState(profile: profile, preferences: preferences));
      } else {
        emit(const AccountUnauthenticatedState());
      }
    } catch (e) {
      emit(AccountErrorState(e.toString()));
    }
  }

  Future<void> _onSetAuthStatus(
    SetAuthStatusEvent event,
    Emitter<AccountState> emit,
  ) async {
    emit(const AccountLoadingState());
    try {
      if (setAuthStatusUseCase != null) {
        await setAuthStatusUseCase!(event.isAuthenticated);
      }
      if (event.isAuthenticated) {
        final profile = await getUserProfileUseCase();
        final preferences = getOnboardingPreferencesUseCase != null
            ? await getOnboardingPreferencesUseCase!()
            : const OnboardingPreferences();
        emit(AccountLoadedState(profile: profile, preferences: preferences));
      } else {
        emit(const AccountUnauthenticatedState());
      }
    } catch (e) {
      emit(AccountErrorState(e.toString()));
    }
  }

  Future<void> _onLoadAccount(
    LoadAccountEvent event,
    Emitter<AccountState> emit,
  ) async {
    emit(const AccountLoadingState());
    try {
      final profile = await getUserProfileUseCase();
      final preferences = getOnboardingPreferencesUseCase != null
          ? await getOnboardingPreferencesUseCase!()
          : const OnboardingPreferences();
      emit(AccountLoadedState(profile: profile, preferences: preferences));
    } catch (e) {
      emit(AccountErrorState(e.toString()));
    }
  }

  Future<void> _onSavePreferences(
    SavePreferencesEvent event,
    Emitter<AccountState> emit,
  ) async {
    try {
      if (saveOnboardingPreferencesUseCase != null) {
        await saveOnboardingPreferencesUseCase!(event.preferences);
      }
      if (state is AccountLoadedState) {
        final current = state as AccountLoadedState;
        emit(
          current.copyWith(
            preferences: event.preferences,
            userMessage: 'Preferences updated successfully',
          ),
        );
      } else {
        final profile = await getUserProfileUseCase();
        emit(
          AccountLoadedState(
            profile: profile,
            preferences: event.preferences,
            userMessage: 'Preferences updated successfully',
          ),
        );
      }
    } catch (e) {
      emit(AccountErrorState('Failed to save preferences: $e'));
    }
  }

  Future<void> _onUpdateProfile(
    UpdateProfileEvent event,
    Emitter<AccountState> emit,
  ) async {
    try {
      await updateUserProfileUseCase(event.profile);
      final currentPrefs = state is AccountLoadedState
          ? (state as AccountLoadedState).preferences
          : const OnboardingPreferences();
      emit(
        AccountLoadedState(
          profile: event.profile,
          preferences: currentPrefs,
          userMessage: 'Profile updated successfully',
        ),
      );
    } catch (e) {
      emit(AccountErrorState('Failed to update profile: $e'));
    }
  }

  Future<void> _onLogout(LogoutEvent event, Emitter<AccountState> emit) async {
    emit(const AccountLoadingState());
    try {
      await logoutUseCase();
      if (getOnboardingPreferencesUseCase != null &&
          saveOnboardingPreferencesUseCase != null) {
        final prefs = await getOnboardingPreferencesUseCase!();
        await saveOnboardingPreferencesUseCase!(
          prefs.copyWith(hasSeenFormatSetupPopup: false),
        );
      }
      emit(const AccountLoggedOutState());
    } catch (e) {
      emit(AccountErrorState('Failed to logout: $e'));
    }
  }
}
