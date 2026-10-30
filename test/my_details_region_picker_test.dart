import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/country_tax_config.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/my_details_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      preferencesDataSource: PreferencesMockDataSource(
        const OnboardingPreferences(state: 'Kerala', city: 'Irinjalakuda', country: 'India'),
      ),
    );
  });

  const sampleProfile = UserProfile(
    id: 'user_1',
    name: 'Paul Alex',
    storeName: 'Aiden Supermarket',
    initials: 'PA',
    phoneNumber: '+91 98765 43210',
    email: 'contact@aidensupermarket.com',
    gstin: '32ABCDE1234F1Z5',
    address: 'Market Road, Irinjalakuda, Kerala, India',
    upiId: 'aiden@upi',
    domain: 'www.aidensupermarket.com',
  );

  Widget createWidgetUnderTest() {
    return BlocProvider<AccountBloc>.value(
      value: InjectionContainer.createAccountBloc(),
      child: const MaterialApp(
        home: MyDetailsPage(
          profile: sampleProfile,
          preferences: OnboardingPreferences(state: 'Kerala', city: 'Irinjalakuda', country: 'India'),
        ),
      ),
    );
  }

  testWidgets(
    'MyDetailsPage country change dynamically updates state and city selectors',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1024, 1600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(createWidgetUnderTest());
      await tester.pumpAndSettle();

      // Tap Edit Details to enter editing mode
      await tester.tap(find.text('Edit Details'));
      await tester.pumpAndSettle();

      // Initially India: Kerala, Irinjalakuda
      expect(find.text('Kerala'), findsOneWidget);
      expect(find.text('Irinjalakuda'), findsOneWidget);

      // Scroll to ensure Country dropdown is visible
      await tester.ensureVisible(find.byType(DropdownButton<CountryTaxConfig>));
      await tester.pumpAndSettle();

      // Change Country to United States
      await tester.tap(find.byType(DropdownButton<CountryTaxConfig>));
      await tester.pumpAndSettle();

      await tester.tap(find.text('United States').last);
      await tester.pumpAndSettle();

      // State and City should now be updated to US defaults (California, San Francisco)
      expect(find.text('California'), findsOneWidget);
      expect(find.text('San Francisco'), findsOneWidget);

      // Tap State selector to open RegionPickerBottomSheet
      await tester.tap(find.text('California'));
      await tester.pumpAndSettle();

      expect(find.text('Select State'), findsOneWidget);
      expect(find.text('New York'), findsOneWidget);

      // Select New York
      await tester.tap(find.text('New York'));
      await tester.pumpAndSettle();

      expect(find.text('New York'), findsOneWidget);
      // City should update to first city of New York (New York City)
      expect(find.text('New York City'), findsOneWidget);

      // Tap City selector to pick another city
      await tester.tap(find.text('New York City'));
      await tester.pumpAndSettle();

      expect(find.text('Select City'), findsOneWidget);
      expect(find.text('Buffalo'), findsOneWidget);

      // Select Buffalo
      await tester.tap(find.text('Buffalo'));
      await tester.pumpAndSettle();

      expect(find.text('Buffalo'), findsOneWidget);
    },
  );
}
