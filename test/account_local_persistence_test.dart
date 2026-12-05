import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/models/user_profile_model.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/pages/bank_account_page.dart';
import 'package:billx/features/account/presentation/pages/language_region_page.dart';
import 'package:billx/features/account/presentation/pages/payment_details_page.dart';
import 'package:billx/features/account/presentation/pages/upi_details_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 1 Account & Preferences Persistence', () {
    test('PreferencesLocalDataSourceImpl persists full OnboardingPreferences across restarts',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs1 = await SharedPreferences.getInstance();
      final ds1 = PreferencesLocalDataSourceImpl(prefs1);

      const savedPrefs = OnboardingPreferences(
        billingType: BillingType.thermal,
        businessType: BusinessType.services,
        businessCategory: 'IT, Creative, Freelance & Web',
        isCustomCategory: false,
        isOnboardingCompleted: true,
        paperSize: '58mm',
        printerInterface: 'usb',
        printGstBreakdown: false,
        printQrCode: false,
        receiptFooter: 'Thanks from TechShop',
        printCopies: 2,
        country: 'United Arab Emirates',
        state: 'Dubai',
        city: 'Dubai',
        taxRegistration: 'VAT Registered',
        taxId: '100234567890003',
        invoiceLayout: 'Compact',
        thermalLayout: 'Compact',
        hasSeenFormatSetupPopup: true,
        enableAiVisionAssistant: false,
        logoShowOnInvoice: false,
        logoShowOnThermal: true,
        logoPath: '/tmp/store_logo.png',
        printPhoneOnInvoice: false,
        printEmailOnInvoice: true,
        printAddressOnInvoice: false,
        language: 'മലയാളം',
      );

      await ds1.setOnboardingStep(OnboardingStep.setupComplete);
      await ds1.savePreferences(savedPrefs);

      // Re-create data source from SharedPreferences (simulating cold restart)
      final prefs2 = await SharedPreferences.getInstance();
      final ds2 = PreferencesLocalDataSourceImpl(prefs2);
      final loaded = await ds2.getPreferences();

      expect(loaded, equals(savedPrefs));
      expect(await ds2.getOnboardingStep(), equals(OnboardingStep.setupComplete));
    });

    test('AccountLocalDataSource persists complete UserProfile across restarts', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs1 = await SharedPreferences.getInstance();
      final prefDs1 = PreferencesLocalDataSourceImpl(prefs1);
      final accountDs1 = AccountLocalDataSource(
        sharedPreferences: prefs1,
        preferencesDataSource: prefDs1,
      );

      const profile = UserProfileModel(
        id: 'usr_99',
        name: 'Asha Nair',
        storeName: 'Malabar Traders',
        initials: 'AN',
        phoneNumber: '+91 98765 00001',
        email: 'asha@malabar.in',
        gstin: '32AABCM1234F1Z9',
        address: 'MG Road, Kochi, Kerala',
        upiId: 'malabar@okaxis',
        photoPath: '/tmp/avatar.png',
        domain: 'malabar.in',
        role: 'Managing Partner',
        additionalPhoneNumbers: ['+91 98765 00002'],
      );

      await accountDs1.updateUserProfile(profile);
      await accountDs1.setAuthenticated(true);

      // Simulate restart
      final prefs2 = await SharedPreferences.getInstance();
      final prefDs2 = PreferencesLocalDataSourceImpl(prefs2);
      final accountDs2 = AccountLocalDataSource(
        sharedPreferences: prefs2,
        preferencesDataSource: prefDs2,
      );

      final loaded = await accountDs2.getUserProfile();
      expect(loaded, equals(profile));
      expect(await accountDs2.isAuthenticated(), isTrue);
    });

    testWidgets('BankAccountPage, UpiDetailsPage, and PaymentDetailsPage survive recreation',
        (tester) async {
      tester.view.physicalSize = const Size(820, 1180);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final prefDs = PreferencesLocalDataSourceImpl(prefs);
      InjectionContainer.init(preferencesDataSource: prefDs);

      // 1. Save Bank Details
      await tester.pumpWidget(const MaterialApp(home: BankAccountPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit Bank Details'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'Malabar LLC');
      await tester.enterText(find.byType(TextField).at(1), 'Federal Bank');
      await tester.enterText(find.byType(TextField).at(2), '1234567890');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Bank Details'));
      await tester.pumpAndSettle();

      // Rebuild BankAccountPage from scratch and confirm values loaded
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const MaterialApp(home: BankAccountPage()));
      await tester.pumpAndSettle();
      expect(find.text('Malabar LLC'), findsOneWidget);
      expect(find.text('Federal Bank'), findsOneWidget);

      // 2. Save UPI Details
      await tester.pumpWidget(const MaterialApp(home: UpiDetailsPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit UPI Details'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField).at(0), 'malabar@okicici');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save UPI Details'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const MaterialApp(home: UpiDetailsPage()));
      await tester.pumpAndSettle();
      expect(find.text('malabar@okicici'), findsOneWidget);

      // 3. PaymentDetailsPage toggles persist across recreation
      await tester.pumpWidget(const MaterialApp(home: PaymentDetailsPage()));
      await tester.pumpAndSettle();
      // Last switch is Card (initially false)
      final cardSwitchFinder = find.byType(Switch).last;
      expect(tester.widget<Switch>(cardSwitchFinder).value, isFalse);
      await tester.ensureVisible(cardSwitchFinder);
      await tester.tap(cardSwitchFinder);
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const MaterialApp(home: PaymentDetailsPage()));
      await tester.pumpAndSettle();
      expect(tester.widget<Switch>(find.byType(Switch).last).value, isTrue);

      // 4. LanguageRegionPage persists display language across recreation
      await tester.pumpWidget(const MaterialApp(home: LanguageRegionPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('മലയാളം'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Save Preferences'));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const MaterialApp(home: LanguageRegionPage()));
      await tester.pumpAndSettle();
      final malayalamSaved = await prefDs.getPreferences();
      expect(malayalamSaved.language, equals('മലയാളം'));
      expect(find.text('Selected'), findsOneWidget);
      // Save button is disabled initially (no unsaved changes) and re-enables when switching back to English
      expect(
        tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Preferences')).onPressed,
        isNull,
      );
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();
      expect(
        tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'Save Preferences')).onPressed,
        isNotNull,
      );
    });
  });
}
