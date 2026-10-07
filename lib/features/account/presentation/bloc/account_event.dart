import 'package:equatable/equatable.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';

abstract class AccountEvent extends Equatable {
  const AccountEvent();

  @override
  List<Object?> get props => [];
}

class LoadAccountEvent extends AccountEvent {
  const LoadAccountEvent();
}

class UpdateProfileEvent extends AccountEvent {
  final UserProfile profile;

  const UpdateProfileEvent(this.profile);

  @override
  List<Object?> get props => [profile];
}

class SavePreferencesEvent extends AccountEvent {
  final OnboardingPreferences preferences;

  const SavePreferencesEvent(this.preferences);

  @override
  List<Object?> get props => [preferences];
}

class LogoutEvent extends AccountEvent {
  const LogoutEvent();
}

class CheckAuthStatusEvent extends AccountEvent {
  const CheckAuthStatusEvent();
}

class SetAuthStatusEvent extends AccountEvent {
  final bool isAuthenticated;

  const SetAuthStatusEvent(this.isAuthenticated);

  @override
  List<Object?> get props => [isAuthenticated];
}
