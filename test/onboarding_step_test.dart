import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('OnboardingStep enum & persistence', () {
    test('stores and parses by enum name, supports legacy aliases & safe fallback on unknown', () async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final ds = PreferencesLocalDataSourceImpl(sp);

      expect(await ds.getOnboardingStep(), isNull);

      await ds.setOnboardingStep(OnboardingStep.businessSetup);
      expect(
        sp.getString('billx_pref_onboarding_step'),
        OnboardingStep.businessSetup.name,
      );
      expect(await ds.getOnboardingStep(), OnboardingStep.businessSetup);

      // Legacy snake_case alias continues working
      await sp.setString('billx_pref_onboarding_step', 'location_tax');
      expect(await ds.getOnboardingStep(), OnboardingStep.locationTax);

      // Unknown / corrupt step falls back safely without throwing
      await sp.setString('billx_pref_onboarding_step', 'corrupt_unknown_step_v9');
      expect(await ds.getOnboardingStep(), OnboardingStep.businessType);
    });

    test('never overwrites a later step or an already-completed onboarding flag', () async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final ds = PreferencesLocalDataSourceImpl(sp);

      await ds.setOnboardingStep(OnboardingStep.locationTax);
      // Earlier step write must be ignored when !allowDowngrade
      await ds.setOnboardingStep(OnboardingStep.businessType);
      expect(await ds.getOnboardingStep(), OnboardingStep.locationTax);

      // Advancing forward succeeds
      await ds.setOnboardingStep(OnboardingStep.setupComplete);
      expect(await ds.getOnboardingStep(), OnboardingStep.setupComplete);

      // Once isOnboardingCompleted is true, resetting to businessType is ignored
      await ds.savePreferences(
        const OnboardingPreferences(isOnboardingCompleted: true),
      );
      await ds.setOnboardingStep(OnboardingStep.businessType);
      expect(await ds.getOnboardingStep(), OnboardingStep.setupComplete);
    });
  });
}
