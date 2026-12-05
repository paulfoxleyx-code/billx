import 'package:billx/core/config/auth_config.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/presentation/pages/confirm_logout_page.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/account/presentation/pages/sign_in_page.dart';
import 'package:billx/features/account/presentation/pages/verify_otp_page.dart';
import 'package:billx/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  tearDown(AuthConfig.resetTestOverrides);

  group('Phase 3 Demo OTP, Release Auth Safety & ConfirmLogoutPage', () {
    test('AccountLocalDataSource accepts 123456 by default in debug and disables demo OTP in release or backend mode',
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
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '123456'),
        isFalse,
      );
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '999999'),
        isFalse,
      );

      // When real backend auth is active, demo OTP is suppressed even in debug
      AuthConfig.setTestOverrides(
        isReleaseOverride: false,
        demoAuth: true,
        hasBackendAuth: true,
      );
      expect(AuthConfig.isDemoAuthEnabled, isFalse);

      // Release build without backend must NEVER fake auth even if demoAuth override is true
      AuthConfig.setTestOverrides(
        isReleaseOverride: true,
        demoAuth: true,
        hasBackendAuth: false,
      );
      expect(AuthConfig.isDemoAuthEnabled, isFalse);
      expect(AuthConfig.shouldSkipOtpInOfflineRelease, isTrue);
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '123456'),
        isFalse,
      );

      // Debug build with DEMO_AUTH=true accepts 123456 only
      AuthConfig.setTestOverrides(
        isReleaseOverride: false,
        demoAuth: true,
        hasBackendAuth: false,
      );
      expect(AuthConfig.isDemoAuthEnabled, isTrue);
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '123456'),
        isTrue,
      );
      expect(
        await accountDs.verifyOtp(phoneNumber: '+91 9876543210', otp: '654321'),
        isFalse,
      );
    });

    testWidgets('VerifyOtpPage hides demo OTP pre-fill and banner when DEMO_AUTH=false',
        (tester) async {
      InjectionContainer.init(isAuthenticated: false);
      AuthConfig.setTestOverrides(isReleaseOverride: false, demoAuth: false);

      await tester.pumpWidget(
        const MaterialApp(
          home: VerifyOtpPage(phoneNumber: '+91 9876543210'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Demo OTP pre-filled: 123456'), findsNothing);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, isEmpty);
    });

    testWidgets('VerifyOtpPage pre-fills 123456 and shows banner by default in debug, respecting explicit empty initialCode',
        (tester) async {
      InjectionContainer.init(isAuthenticated: false);

      await tester.pumpWidget(
        const MaterialApp(
          home: VerifyOtpPage(phoneNumber: '+91 9876543210'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Demo OTP pre-filled: 123456'), findsOneWidget);
      final field = tester.widget<TextField>(find.byType(TextField));
      expect(field.controller?.text, '123456');

      await tester.pumpWidget(
        MaterialApp(
          home: VerifyOtpPage(
            key: UniqueKey(),
            phoneNumber: '+91 9876543210',
            initialCode: '',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final emptyField = tester.widget<TextField>(find.byType(TextField));
      expect(emptyField.controller?.text, isEmpty);
    });

    testWidgets(
        'Offline release build without backend skips fake OTP step from SignInPage and disables VerifyOtpPage submit',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final sp = await SharedPreferences.getInstance();
      final prefDs = PreferencesLocalDataSourceImpl(sp);
      final accountDs = AccountLocalDataSource(
        sharedPreferences: sp,
        preferencesDataSource: prefDs,
      );
      InjectionContainer.init(
        isAuthenticated: false,
        preferencesDataSource: prefDs,
        accountDataSourceParam: accountDs,
      );
      AuthConfig.setTestOverrides(
        isReleaseOverride: true,
        demoAuth: true,
        hasBackendAuth: false,
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      // VerifyOtpPage disables verify CTA if reached in offline release build
      await tester.pumpWidget(
        const MaterialApp(
          home: VerifyOtpPage(phoneNumber: '+91 9876543210'),
        ),
      );
      await tester.pumpAndSettle();
      expect(
        find.text(
          'OTP verification is disabled in offline release builds without a backend.',
        ),
        findsOneWidget,
      );
      final verifyBtn = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Verify & Continue'),
      );
      expect(verifyBtn.onPressed, isNull);

      // SignInPage skips OTP and goes straight to onboarding without faking OTP
      await tester.pumpWidget(
        BillXApp(
          key: UniqueKey(),
          home: const SignInPage(initialPhoneNumber: '9876543210'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Continue'), findsOneWidget);
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();

      expect(find.byType(VerifyOtpPage), findsNothing);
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
