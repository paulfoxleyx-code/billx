import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/pages/sign_in_page.dart';
import 'package:billx/features/account/presentation/pages/welcome_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    String initialPhoneNumber = '+91 98765 43210',
    void Function(String)? onSendOtp,
  }) {
    return MaterialApp(
      home: SignInPage(
        initialPhoneNumber: initialPhoneNumber,
        onSendOtp: onSendOtp,
      ),
    );
  }

  testWidgets('SignInPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Welcome to SM BillX'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Headings and text
    expect(find.text('Sign in with your mobile'), findsOneWidget);
    expect(
      find.text('We will send a one-time code to verify your number.'),
      findsOneWidget,
    );

    // 3. Form input
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('+91 98765 43210'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    // 4. Info box and footnote
    expect(
      find.text('Use the number linked to your business account.'),
      findsOneWidget,
    );
    expect(
      find.text('Your mobile number is used to access your business account.'),
      findsOneWidget,
    );

    // 5. Action button
    expect(find.text('Send OTP'), findsOneWidget);
  });

  testWidgets('SignInPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign in with your mobile'), findsOneWidget);
    expect(find.text('Send OTP'), findsOneWidget);
  });

  testWidgets('Editing phone number updates text field', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    final inputFinder = find.byType(TextField);
    await tester.enterText(inputFinder, '+91 99999 88888');
    await tester.pumpAndSettle();

    expect(find.text('+91 99999 88888'), findsOneWidget);
  });

  testWidgets('Tapping Send OTP triggers onSendOtp callback with phone number', (WidgetTester tester) async {
    String? sentPhone;

    await tester.pumpWidget(
      buildTestWidget(
        onSendOtp: (phone) {
          sentPhone = phone;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();

    expect(sentPhone, equals('+91 98765 43210'));
  });

  testWidgets('WelcomePage Get Started navigates to SignInPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: WelcomePage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(WelcomePage), findsOneWidget);

    // Tap Get Started
    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    // SignInPage should now be shown
    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign in with your mobile'), findsOneWidget);
  });
}
