import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/main.dart';
import 'package:billx/features/account/presentation/pages/welcome_page.dart';
import 'package:billx/features/account/presentation/pages/sign_in_page.dart';
import 'package:billx/features/account/presentation/pages/verify_otp_page.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/account/presentation/pages/select_printing_mode_page.dart';
import 'package:billx/features/account/presentation/pages/business_setup_page.dart';
import 'package:billx/features/account/presentation/pages/business_tax_location_page.dart';
import 'package:billx/features/account/presentation/pages/setup_complete_page.dart';
import 'package:billx/features/dashboard/presentation/pages/main_navigation_shell.dart';
import 'package:billx/features/account/presentation/pages/confirm_logout_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init(isAuthenticated: false);
  });

  group('AppStartupGate & Orderly Initial Flow Tests', () {
    testWidgets('Unauthenticated initial app start opens WelcomePage (Screen 17)', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BillXApp(isAuthenticated: false));
      await tester.pumpAndSettle();

      // Check WelcomePage elements
      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.text('Made for everyday business'), findsOneWidget);
      expect(find.text('Get Started'), findsOneWidget);
    });

    testWidgets('Complete orderly onboarding flow from WelcomePage to MainNavigationShell', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BillXApp(isAuthenticated: false));
      await tester.pumpAndSettle();

      // 1. WelcomePage
      expect(find.byType(WelcomePage), findsOneWidget);
      final getStartedBtn = find.text('Get Started');
      expect(getStartedBtn, findsOneWidget);
      await tester.tap(getStartedBtn);
      await tester.pumpAndSettle();

      // 2. SignInPage (Screen 18) with no back button and WelcomePage cleared
      expect(find.byType(SignInPage), findsOneWidget);
      expect(find.byType(WelcomePage), findsNothing);
      expect(find.byIcon(Icons.chevron_left), findsNothing);
      expect(
        Navigator.of(tester.element(find.byType(SignInPage))).canPop(),
        isFalse,
      );
      expect(find.text('Sign in with your mobile'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '9876543210');
      await tester.pumpAndSettle();
      final sendOtpBtn = find.text('Send OTP');
      expect(sendOtpBtn, findsOneWidget);
      await tester.tap(sendOtpBtn);
      await tester.pumpAndSettle();

      // 3. VerifyOtpPage (Screen 19)
      expect(find.byType(VerifyOtpPage), findsOneWidget);
      expect(find.text('Enter the 6-digit code'), findsOneWidget);
      await tester.enterText(find.byType(TextField), '123456');
      await tester.pumpAndSettle();
      final verifyBtn = find.text('Verify & Continue');
      expect(verifyBtn, findsOneWidget);
      await tester.tap(verifyBtn);
      await tester.pumpAndSettle();

      // 4. SelectBusinessTypePage (Step 1)
      expect(find.byType(SelectBusinessTypePage), findsOneWidget);
      expect(find.text('What type of business do you run?'), findsOneWidget);
      final continueToPrintBtn = find.text('Continue to Printing Setup');
      expect(continueToPrintBtn, findsOneWidget);
      await tester.tap(continueToPrintBtn);
      await tester.pumpAndSettle();

      // 5. SelectPrintingModePage (Step 2)
      expect(find.byType(SelectPrintingModePage), findsOneWidget);
      expect(find.text('Printing & Billing Setup'), findsOneWidget);
      final continueToBusinessBtn = find.text('Continue to Business Details');
      expect(continueToBusinessBtn, findsOneWidget);
      await tester.tap(continueToBusinessBtn);
      await tester.pumpAndSettle();

      // 6. BusinessSetupPage (Step 3)
      expect(find.byType(BusinessSetupPage), findsOneWidget);
      expect(find.text('Business Setup'), findsOneWidget);
      final textFields = find.byType(TextField);
      await tester.enterText(textFields.at(0), 'Ananya Stores');
      await tester.enterText(textFields.at(1), 'Ananya Varghese');
      await tester.pumpAndSettle();
      final continueToLocationBtn = find.text('Continue to Location & Tax');
      expect(continueToLocationBtn, findsOneWidget);
      await tester.tap(continueToLocationBtn);
      await tester.pumpAndSettle();

      // 7. BusinessTaxLocationPage (Step 4)
      expect(find.byType(BusinessTaxLocationPage), findsOneWidget);
      expect(find.text('Location & Tax Setup'), findsOneWidget);

      // User selects State and City from pickers
      await tester.tap(find.text('Select State'));
      await tester.pumpAndSettle();
      final searchStateField = find.widgetWithText(TextField, 'Search state...');
      await tester.enterText(searchStateField, 'Kerala');
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Kerala'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Select City'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(ListTile, 'Kochi'));
      await tester.pumpAndSettle();

      // User selects Unregistered tax registration
      await tester.tap(find.text('Unregistered'));
      await tester.pumpAndSettle();

      final saveContinueBtn = find.text('Save & Continue');
      expect(saveContinueBtn, findsOneWidget);
      await tester.tap(saveContinueBtn);
      await tester.pumpAndSettle();

      // 8. SetupCompletePage (Screen 21)
      expect(find.byType(SetupCompletePage), findsOneWidget);
      expect(find.text('Setup Complete'), findsOneWidget);
      final openHomeBtn = find.text('Open Home');
      expect(openHomeBtn, findsOneWidget);
      await tester.tap(openHomeBtn);
      await tester.pumpAndSettle();

      // 6. MainNavigationShell opens on Create Bill (first screen); Dashboard is last tab
      expect(find.byType(MainNavigationShell), findsOneWidget);
      if (find.text('Got it').evaluate().isNotEmpty) {
        final gotIt = find.text('Got it');
        await tester.ensureVisible(gotIt);
        await tester.pumpAndSettle();
        await tester.tap(gotIt);
        await tester.pumpAndSettle();
      }
      expect(find.text('Add Products'), findsOneWidget);
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('Total sales this month'), findsOneWidget);
    });

    testWidgets('Authenticated user directly opens MainNavigationShell', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BillXApp(isAuthenticated: true));
      await tester.pumpAndSettle();

      expect(find.byType(MainNavigationShell), findsOneWidget);
      expect(find.text('Add Products'), findsOneWidget);
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();
      expect(find.text('Your Store'), findsOneWidget);
    });

    testWidgets('Logging out from ConfirmLogoutPage sets unauthenticated and opens SignInPage directly', (WidgetTester tester) async {
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BillXApp(home: ConfirmLogoutPage()));
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmLogoutPage), findsOneWidget);
      final logoutBtn = find.text('Log Out');
      expect(logoutBtn, findsOneWidget);

      await tester.tap(logoutBtn);
      await tester.pumpAndSettle();

      expect(find.byType(SignInPage), findsOneWidget);
      expect(find.byType(WelcomePage), findsNothing);
      expect(find.byIcon(Icons.chevron_left), findsNothing);
    });
  });
}
