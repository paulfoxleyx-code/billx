import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/di/injection_container.dart';
import '../../../dashboard/presentation/pages/main_navigation_shell.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../pages/business_setup_page.dart';
import '../pages/business_tax_location_page.dart';
import '../pages/select_business_type_page.dart';
import '../pages/select_printing_mode_page.dart';
import '../pages/setup_complete_page.dart';
import '../pages/sign_in_page.dart';
import '../pages/welcome_page.dart';

/// Shared post-authentication and startup route resolver for BillX.
/// Ensures resume-at-step, completed-onboarding bypass, and account-switch
/// isolation behave identically across cold start and OTP login.
class OnboardingNavigator {
  const OnboardingNavigator._();

  /// Normalizes two phone strings cleanly across country-code/space variants.
  static bool phonesMatch(String a, String b) {
    final digitsA = a.replaceAll(RegExp(r'\D'), '');
    final digitsB = b.replaceAll(RegExp(r'\D'), '');
    if (digitsA.isEmpty || digitsB.isEmpty) return false;
    if (digitsA == digitsB) return true;
    if (digitsA.length <= 10 || digitsB.length <= 10) {
      return digitsA.endsWith(digitsB) || digitsB.endsWith(digitsA);
    }
    return false;
  }

  /// Resolves which root/onboarding screen should open from persisted state.
  static Widget resolveScreen({
    required OnboardingPreferences preferences,
    required UserProfile profile,
    OnboardingStep? step,
  }) {
    if (preferences.isOnboardingCompleted || step == OnboardingStep.completed) {
      return const MainNavigationShell();
    }

    switch (step) {
      case OnboardingStep.setupComplete:
        return _buildSetupCompletePage(preferences, profile);
      case OnboardingStep.locationTax:
        return _buildLocationTaxPage(preferences, profile);
      case OnboardingStep.businessSetup:
        return BusinessSetupPage(
          initialBillingType: preferences.billingType,
          initialBusinessType: preferences.businessType,
          initialBusinessCategory: preferences.businessCategory,
        );
      case OnboardingStep.printingMode:
        return _buildPrintingModePage(preferences);
      case OnboardingStep.businessType:
        return const SelectBusinessTypePage();
      case OnboardingStep.completed:
        return const MainNavigationShell();
      case null:
        break;
    }

    // Fallback inference when no explicit step key was persisted yet
    if (preferences.country.isNotEmpty &&
        preferences.state.isNotEmpty &&
        preferences.city.isNotEmpty &&
        profile.storeName.isNotEmpty) {
      return _buildSetupCompletePage(preferences, profile);
    }
    if (profile.storeName.isNotEmpty && profile.name.isNotEmpty) {
      return _buildLocationTaxPage(preferences, profile);
    }
    if (preferences.businessCategory.isNotEmpty &&
        preferences.businessCategory != 'Grocery & Supermarket') {
      return _buildPrintingModePage(preferences);
    }
    return const SelectBusinessTypePage();
  }

  /// Completes authenticated session handoff after OTP (or offline release
  /// sign-in), detects same-number resume vs different-number reset, never
  /// overwrites a later step or `isOnboardingCompleted`, and returns the exact
  /// screen to open next.
  static Future<Widget> completeAuthenticatedSignIn({
    required BuildContext context,
    required String verifiedPhoneNumber,
    String? selectedCountry,
    Future<void> Function()? onAccountSwitchCleanup,
  }) async {
    final prefDs = InjectionContainer.preferencesLocalDataSource;
    final profileBefore = await InjectionContainer.getUserProfileUseCase();
    final recordedLastPhone = await prefDs.getLastAuthenticatedPhone();
    // Only treat sign-in as a cross-account switch when a phone number has
    // previously authenticated on this install. Falling back to
    // profileBefore.phoneNumber would wipe a freshly restored database on
    // WelcomePage if the user signs in with a different/updated number.
    final previousPhone = recordedLastPhone?.trim() ?? '';
    final trimmedNewPhone = verifiedPhoneNumber.trim();

    final isDifferentAccount = previousPhone.isNotEmpty &&
        trimmedNewPhone.isNotEmpty &&
        !phonesMatch(previousPhone, trimmedNewPhone);

    if (isDifferentAccount) {
      await prefDs.resetOnboardingStateForAccountSwitch();
      await InjectionContainer.updateUserProfileUseCase(
        UserProfile(
          id: profileBefore.id.isNotEmpty ? profileBefore.id : 'usr_local_1',
          name: '',
          storeName: '',
          initials: '',
          phoneNumber: trimmedNewPhone,
          email: '',
          gstin: '',
          address: '',
          upiId: '',
          domain: '',
        ),
      );
      await InjectionContainer.clearBusinessDataForAccountSwitch();
      await InjectionContainer.pinStorageService.clearAll();
      if (onAccountSwitchCleanup != null) {
        await onAccountSwitchCleanup();
      }
      if (selectedCountry != null && selectedCountry.trim().isNotEmpty) {
        final freshPrefs = await prefDs.getPreferences();
        await prefDs.savePreferences(
          freshPrefs.copyWith(country: selectedCountry.trim()),
        );
      }
    } else {
      final currentPrefs = await prefDs.getPreferences();
      if (!currentPrefs.isOnboardingCompleted &&
          selectedCountry != null &&
          selectedCountry.trim().isNotEmpty &&
          currentPrefs.country != selectedCountry.trim()) {
        await prefDs.savePreferences(
          currentPrefs.copyWith(country: selectedCountry.trim()),
        );
      }
      if (trimmedNewPhone.isNotEmpty &&
          profileBefore.phoneNumber.trim() != trimmedNewPhone) {
        await InjectionContainer.updateUserProfileUseCase(
          profileBefore.copyWith(phoneNumber: trimmedNewPhone),
        );
      }
      await prefDs.setOnboardingStep(OnboardingStep.businessType);
    }

    if (trimmedNewPhone.isNotEmpty) {
      await prefDs.setLastAuthenticatedPhone(trimmedNewPhone);
    }

    await prefDs.setHasSeenWelcome(true);
    await InjectionContainer.setAuthStatusUseCase(true);

    final prefs = await prefDs.getPreferences();
    final profile = await InjectionContainer.getUserProfileUseCase();
    final step = await prefDs.getOnboardingStep();

    if (context.mounted) {
      try {
        final accountBloc = context.read<AccountBloc>();
        if (accountBloc.state is AccountLoadedState) {
          accountBloc.add(const LoadAccountEvent());
        } else {
          accountBloc.add(const SetAuthStatusEvent(true));
        }
      } catch (_) {}
    }

    return resolveScreen(
      preferences: prefs,
      profile: profile,
      step: step,
    );
  }

  static SetupCompletePage _buildSetupCompletePage(
    OnboardingPreferences prefs,
    UserProfile profile,
  ) {
    return SetupCompletePage(
      ownerName: profile.name.isNotEmpty
          ? profile.name.split(' ').first
          : 'there',
      businessName:
          profile.storeName.isNotEmpty ? profile.storeName : 'Your Store',
      businessType: prefs.businessType,
      businessCategory: prefs.businessCategory,
    );
  }

  static BusinessTaxLocationPage _buildLocationTaxPage(
    OnboardingPreferences prefs,
    UserProfile profile,
  ) {
    return BusinessTaxLocationPage(
      businessName: profile.storeName,
      ownerName: profile.name,
      businessCategory: prefs.businessCategory,
      initialCountry: prefs.country.isNotEmpty ? prefs.country : 'India',
      initialState: prefs.state,
      initialCity: prefs.city,
      initialTaxRegistration: prefs.taxRegistration.isNotEmpty
          ? prefs.taxRegistration
          : 'Registered',
      initialTaxId: prefs.taxId.isNotEmpty ? prefs.taxId : profile.gstin,
      selectedBillingType: prefs.billingType,
      selectedBusinessType: prefs.businessType,
      isCustomCategory: prefs.isCustomCategory,
    );
  }

  static SelectPrintingModePage _buildPrintingModePage(
    OnboardingPreferences prefs,
  ) {
    return SelectPrintingModePage(
      businessType: prefs.businessType,
      businessCategory: prefs.businessCategory,
      isCustomCategory: prefs.isCustomCategory,
      initialBillingType: prefs.billingType,
      initialPaperSize: prefs.paperSize,
      initialInvoiceLayout: prefs.invoiceLayout,
    );
  }

  /// Resolves the app start destination from stored auth + onboarding state.
  static Widget resolveAppStartScreen({
    required bool isAuthenticated,
    required OnboardingPreferences preferences,
    required UserProfile profile,
    OnboardingStep? step,
    bool hasSeenWelcome = false,
    Widget? unauthenticatedScreen,
  }) {
    if (!isAuthenticated) {
      return unauthenticatedScreen ??
          (hasSeenWelcome
              ? const SignInPage(showBackButton: false)
              : const WelcomePage());
    }
    return resolveScreen(
      preferences: preferences,
      profile: profile,
      step: step,
    );
  }

  /// Reads stored auth + onboarding state from [InjectionContainer] and resolves
  /// the appropriate start screen identically to [AppStartupGate].
  static Future<Widget> resolveCurrentStartScreen() async {
    final isAuthenticated = await InjectionContainer.checkAuthStatusUseCase();
    final hasSeenWelcome =
        await InjectionContainer.preferencesLocalDataSource.hasSeenWelcome();
    if (!isAuthenticated) {
      return hasSeenWelcome
          ? const SignInPage(showBackButton: false)
          : const WelcomePage();
    }
    final preferences =
        await InjectionContainer.getOnboardingPreferencesUseCase();
    final profile = await InjectionContainer.getUserProfileUseCase();
    final step =
        await InjectionContainer.preferencesLocalDataSource.getOnboardingStep();
    return resolveAppStartScreen(
      isAuthenticated: isAuthenticated,
      preferences: preferences,
      profile: profile,
      step: step,
      hasSeenWelcome: hasSeenWelcome,
    );
  }
}
