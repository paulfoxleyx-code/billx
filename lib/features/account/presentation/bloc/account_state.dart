import 'package:equatable/equatable.dart';

import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';

abstract class AccountState extends Equatable {
  const AccountState();

  @override
  List<Object?> get props => [];
}

class AccountInitialState extends AccountState {
  const AccountInitialState();
}

class AccountLoadingState extends AccountState {
  const AccountLoadingState();
}

class AccountLoadedState extends AccountState {
  final UserProfile profile;
  final OnboardingPreferences preferences;
  final String? userMessage;

  const AccountLoadedState({
    required this.profile,
    this.preferences = const OnboardingPreferences(),
    this.userMessage,
  });

  AccountLoadedState copyWith({
    UserProfile? profile,
    OnboardingPreferences? preferences,
    String? userMessage,
  }) {
    return AccountLoadedState(
      profile: profile ?? this.profile,
      preferences: preferences ?? this.preferences,
      userMessage: userMessage,
    );
  }

  @override
  List<Object?> get props => [profile, preferences, userMessage];
}

class AccountLoggedOutState extends AccountState {
  const AccountLoggedOutState();
}

class AccountUnauthenticatedState extends AccountState {
  const AccountUnauthenticatedState();
}

class AccountErrorState extends AccountState {
  final String message;

  const AccountErrorState(this.message);

  @override
  List<Object?> get props => [message];
}
