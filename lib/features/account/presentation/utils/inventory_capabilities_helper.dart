import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_state.dart';

/// Safely resolves the active [OnboardingPreferences] from [AccountBloc] when present,
/// returning `null` inside isolated widget tests that omit [AccountBloc].
OnboardingPreferences? tryReadOnboardingPreferences(
  BuildContext context, {
  bool listen = true,
}) {
  try {
    final bloc = listen
        ? context.watch<AccountBloc>()
        : context.read<AccountBloc>();
    final state = bloc.state;
    if (state is AccountLoadedState) {
      return state.preferences;
    }
  } catch (_) {}
  return null;
}

/// Resolves active [InventoryCapabilities] for the current business & context.
///
/// Precedence:
/// 1. If the widget represents a service item (`isServiceItem == true`),
///    returns all inventory/perishables toggles disabled so service screens stay clean.
/// 2. If [AccountBloc] has customized or explicitly chosen inventory settings,
///    honors the user's explicit selections.
/// 3. If explicit [fallbackBusinessType] or non-empty [fallbackCategory] is provided
///    (and settings are not customized), derives minimal baseline via
///    [InventoryCapabilities.minimalFor].
/// 4. Otherwise uses [AccountBloc] preferences (or minimal baseline if absent).
InventoryCapabilities resolveInventoryCapabilities(
  BuildContext context, {
  BusinessType? fallbackBusinessType,
  String? fallbackCategory,
  bool isServiceItem = false,
  bool listen = true,
}) {
  if (isServiceItem) {
    return InventoryCapabilities.minimalFor(
      businessType: BusinessType.services,
      category: fallbackCategory ?? '',
    );
  }

  final prefs = tryReadOnboardingPreferences(context, listen: listen);
  if (prefs != null) {
    if (prefs.inventoryCapabilitiesCustomized ||
        prefs.inventoryCapabilities != null) {
      return prefs.effectiveInventoryCapabilities;
    }
    if (fallbackBusinessType != null ||
        (fallbackCategory != null && fallbackCategory.trim().isNotEmpty)) {
      return InventoryCapabilities.minimalFor(
        businessType: fallbackBusinessType ?? prefs.businessType,
        category: (fallbackCategory != null && fallbackCategory.trim().isNotEmpty)
            ? fallbackCategory
            : prefs.businessCategory,
      );
    }
    return prefs.effectiveInventoryCapabilities;
  }

  return InventoryCapabilities.minimalFor(
    businessType: fallbackBusinessType ?? BusinessType.vendor,
    category: fallbackCategory ?? '',
  );
}
