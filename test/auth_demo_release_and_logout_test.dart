import 'package:billx/core/config/auth_config.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/models/user_profile_model.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/pages/confirm_logout_page.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/account/presentation/pages/sign_in_page.dart';
import 'package:billx/features/account/presentation/pages/verify_otp_page.dart';
import 'package:billx/features/account/presentation/pages/welcome_page.dart';
import 'package:billx/features/dashboard/presentation/pages/main_navigation_shell.dart';
import 'package:billx/features/products/data/datasources/products_local_datasource.dart';
import 'package:billx/main.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(AuthConfig.resetTestOverrides);

  group('Phase 3 Dummy OTP, Release Auth Flow & ConfirmLogoutPage', () {
    test(
        'AccountLocalDataSource accepts 123456 by default in debug and release when no backend is wired, and disables dummy OTP when DEMO_AUTH=false or HAS_BACKEND_AUTH=true',
        () async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final prefDs = PreferencesLocalDataSourceImpl(sp);
      final accountDs = AccountLocalDataSource(
        sharedPreferences: sp,
        preferencesDataSource: prefDs,
      );

      // Debug default (DEMO_AUTH defaults to true) accepts 123456 only
      expect(AuthConfig.demoAuthFlag, isTrue);
      expect(AuthConfig.isDemoAuthEnabled, isTrue);
      expect(AuthConfig.shouldSkipOtpInOfflineRelease, isFalse);
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '123456'),
        isTrue,
      );
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '999999'),
        isFalse,
      );

      // Explicit DEMO_AUTH=false without backend rejects 123456 & random 6 digits
      AuthConfig.setTestOverrides(isReleaseOverride: false, demoAuth: false);
      expect(AuthConfig.isDemoAuthEnabled, isFalse);
      expect(AuthConfig.shouldDisableOtpVerification, isTrue);
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '123456'),
        isFalse,
      );
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '999999'),
        isFalse,
      );

      // When real backend auth is active, dummy OTP is suppressed even in debug
      AuthConfig.setTestOverrides(
        isReleaseOverride: false,
        demoAuth: true,
        hasBackendAuth: true,
      );
      expect(AuthConfig.isDemoAuthEnabled, isFalse);
      expect(AuthConfig.shouldDisableOtpVerification, isFalse);

      // Release build without backend still routes through dummy OTP 123456
      AuthConfig.setTestOverrides(
        isReleaseOverride: true,
        demoAuth: true,
        hasBackendAuth: false,
      );
      expect(AuthConfig.isDemoAuthEnabled, isTrue);
      expect(AuthConfig.shouldSkipOtpInOfflineRelease, isFalse);
      expect(AuthConfig.shouldDisableOtpVerification, isFalse);
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '123456'),
        isTrue,
      );
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '654321'),
        isFalse,
      );

      // Release build with DEMO_AUTH=false and no backend disables verification
      AuthConfig.setTestOverrides(
        isReleaseOverride: true,
        demoAuth: false,
        hasBackendAuth: false,
      );
      expect(AuthConfig.isDemoAuthEnabled, isFalse);
      expect(AuthConfig.shouldDisableOtpVerification, isTrue);
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '123456'),
        isFalse,
      );
    });

    testWidgets(
        'VerifyOtpPage hides dummy OTP banner when DEMO_AUTH=false and disables submit without backend',
        (tester) async {
      InjectionContainer.init(isAuthenticated: false);
      AuthConfig.setTestOverrides(
        isReleaseOverride: true,
        demoAuth: false,
        hasBackendAuth: false,
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: VerifyOtpPage(phoneNumber: '+91 9876543210'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dummy OTP: 123456'), findsNothing);
      expect(
        find.text(
          'OTP verification is disabled because no backend or dummy OTP is enabled.',
        ),
        findsOneWidget,
      );
      final verifyBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Verify & Continue'),
      );
      expect(verifyBtn.onPressed, isNull);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, isEmpty);
    });

    testWidgets(
        'VerifyOtpPage starts empty and shows Dummy OTP banner by default, respecting explicit initialCode',
        (tester) async {
      InjectionContainer.init(isAuthenticated: false);

      await tester.pumpWidget(
        const MaterialApp(
          home: VerifyOtpPage(phoneNumber: '+91 9876543210'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Dummy OTP: 123456'), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, isEmpty);

      await tester.pumpWidget(
        MaterialApp(
          home: VerifyOtpPage(
            key: UniqueKey(),
            phoneNumber: '+91 9876543210',
            initialCode: '123456',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final prefilledField = tester.widget<TextField>(find.byType(TextField));
      expect(prefilledField.controller?.text, '123456');
    });

    testWidgets(
        'Release build without backend: logout -> mobile number -> OTP required -> existing user goes to Home',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final prefDs = PreferencesLocalDataSourceImpl(sp);
      final accountDs = AccountLocalDataSource(
        sharedPreferences: sp,
        preferencesDataSource: prefDs,
      );
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      InjectionContainer.init(
        db: db,
        isAuthenticated: true,
        preferencesDataSource: prefDs,
        accountDataSourceParam: accountDs,
        productsDataSourceParam: ProductsLocalDataSource(database: db),
      );
      await prefDs.setAuthenticated(true);
      await prefDs.savePreferences(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          isOnboardingCompleted: true,
        ),
      );
      await prefDs.setOnboardingStep(OnboardingStep.completed);
      await prefDs.setLastAuthenticatedPhone('+91 9876543210');
      await accountDs.updateUserProfile(
        const UserProfileModel(
          id: 'u1',
          name: 'Paul',
          storeName: 'Sunrise Store',
          initials: 'PS',
          phoneNumber: '+91 9876543210',
          email: '',
          gstin: '',
          address: '',
          upiId: '',
          domain: '',
        ),
      );

      AuthConfig.setTestOverrides(
        isReleaseOverride: true,
        demoAuth: true,
        hasBackendAuth: false,
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // 1. User logs out
      await tester.pumpWidget(const BillXApp(home: ConfirmLogoutPage()));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Log Out'));
      await tester.pumpAndSettle();
      expect(find.byType(WelcomePage), findsOneWidget);

      // 2. Tap Get Started -> SignInPage
      await tester.tap(find.text('Get Started'));
      await tester.pumpAndSettle();
      expect(find.byType(SignInPage), findsOneWidget);
      expect(find.text('Send OTP'), findsOneWidget);

      // 3. Enter existing mobile number -> must go to VerifyOtpPage (NOT Home directly)
      await tester.enterText(find.byType(TextField), '9876543210');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();

      expect(find.byType(VerifyOtpPage), findsOneWidget);
      expect(find.byType(MainNavigationShell), findsNothing);
      expect(find.text('Dummy OTP: 123456'), findsOneWidget);

      // 4. Submitting without OTP does not log in
      await tester.tap(find.text('Verify & Continue'));
      await tester.pumpAndSettle();
      expect(find.byType(VerifyOtpPage), findsOneWidget);
      expect(find.byType(MainNavigationShell), findsNothing);

      // 5. Enter dummy OTP 123456 -> logs in to Home
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify & Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigationShell), findsOneWidget);
    });

    testWidgets(
        'Release build without backend: logout -> new mobile number -> OTP required -> continues onboarding',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final prefDs = PreferencesLocalDataSourceImpl(sp);
      final accountDs = AccountLocalDataSource(
        sharedPreferences: sp,
        preferencesDataSource: prefDs,
      );
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      InjectionContainer.init(
        db: db,
        isAuthenticated: false,
        preferencesDataSource: prefDs,
        accountDataSourceParam: accountDs,
        productsDataSourceParam: ProductsLocalDataSource(database: db),
      );
      await prefDs.savePreferences(
        const OnboardingPreferences(
          businessType: BusinessType.vendor,
          businessCategory: 'Grocery & Supermarket',
          isOnboardingCompleted: true,
        ),
      );
      await prefDs.setOnboardingStep(OnboardingStep.completed);
      await prefDs.setLastAuthenticatedPhone('+91 9876543210');

      AuthConfig.setTestOverrides(
        isReleaseOverride: true,
        demoAuth: true,
        hasBackendAuth: false,
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        BillXApp(
          key: UniqueKey(),
          home: const SignInPage(initialPhoneNumber: '9111122222'),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Send OTP'));
      await tester.pumpAndSettle();

      expect(find.byType(VerifyOtpPage), findsOneWidget);
      expect(find.byType(SelectBusinessTypePage), findsNothing);

      await tester.enterText(find.byType(TextField), '123456');
      await tester.pumpAndSettle();
      await tester.tap(find.text('Verify & Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(SelectBusinessTypePage), findsOneWidget);
    });

    testWidgets('ConfirmLogoutPage clearly discloses what is erased and what stays on device',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const MaterialApp(
          home: ConfirmLogoutPage(
            businessName: 'Sunrise Mart',
            email: 'owner@sunrise.in',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('logout_erasure_summary_card')),
        findsOneWidget,
      );
      expect(find.text('What happens when you log out'), findsOneWidget);
      expect(find.textContaining('Erased now:'), findsOneWidget);
      expect(find.textContaining('Kept on this device:'), findsOneWidget);
    });
  });
}
