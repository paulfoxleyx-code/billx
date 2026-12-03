/// Strict chronological steps of the merchant onboarding wizard.
/// Stored in persistent preferences by enum `.name`.
enum OnboardingStep {
  businessType,
  printingMode,
  businessSetup,
  locationTax,
  setupComplete,
  completed;

  /// Parses [raw] by `.name` (plus legacy snake_case aliases), returning `null`
  /// when empty or unrecognized.
  static OnboardingStep? tryParse(String? raw) {
    final normalized = raw?.trim() ?? '';
    if (normalized.isEmpty) return null;

    for (final step in OnboardingStep.values) {
      if (step.name == normalized) return step;
    }

    switch (normalized) {
      case 'business_type':
        return OnboardingStep.businessType;
      case 'printing_mode':
        return OnboardingStep.printingMode;
      case 'business_setup':
        return OnboardingStep.businessSetup;
      case 'location_tax':
        return OnboardingStep.locationTax;
      case 'setup_complete':
        return OnboardingStep.setupComplete;
      default:
        return null;
    }
  }

  /// Parses [raw] returning [fallback] (`OnboardingStep.businessType`) when
  /// [raw] is unknown or unparseable.
  static OnboardingStep fromStorage(
    String? raw, {
    OnboardingStep fallback = OnboardingStep.businessType,
  }) {
    return tryParse(raw) ?? fallback;
  }

  bool isEarlierThan(OnboardingStep other) => index < other.index;
}
