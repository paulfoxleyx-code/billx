import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/pages/sign_in_page.dart';
import 'package:billx/features/account/presentation/pages/verify_otp_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    String phoneNumber = '+91 98765 43210',
    String initialCode = '123456',
    void Function(String)? onVerify,
    VoidCallback? onChangeMobileNumber,
    VoidCallback? onResendOtp,
    int initialCountdownSeconds = 30,
  }) {
    return MaterialApp(
      home: VerifyOtpPage(
        phoneNumber: phoneNumber,
        initialCode: initialCode,
        onVerify: onVerify,
        onChangeMobileNumber: onChangeMobileNumber,
        onResendOtp: onResendOtp,
        initialCountdownSeconds: initialCountdownSeconds,
      ),
    );
  }

  testWidgets('VerifyOtpPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Verify OTP'), findsOneWidget);
    expect(find.text('Verify your mobile number'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Heading and subtitle
    expect(find.text('Enter the 6-digit code'), findsOneWidget);
    expect(find.text('Sent to +91 98765 43210'), findsOneWidget);

    // 3. Verification code field
    expect(find.text('Verification code'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);

    // 4. Timer & Change mobile button
    expect(find.text('Resend code in 00:30'), findsOneWidget);
    expect(find.text('Change mobile number'), findsOneWidget);

    // 5. Warning box
    expect(
      find.text('Never share this code with anyone, including support.'),
      findsOneWidget,
    );

    // 6. Action button
    expect(find.text('Verify & Continue'), findsOneWidget);
  });

  testWidgets('VerifyOtpPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Verify OTP'), findsOneWidget);
    expect(find.text('Enter the 6-digit code'), findsOneWidget);
    expect(find.text('Change mobile number'), findsOneWidget);
    expect(find.text('Verify & Continue'), findsOneWidget);
  });

  testWidgets('Tapping Change mobile number triggers onChangeMobileNumber callback', (WidgetTester tester) async {
    bool changeTriggered = false;

    await tester.pumpWidget(
      buildTestWidget(
        onChangeMobileNumber: () {
          changeTriggered = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Change mobile number'));
    await tester.pumpAndSettle();

    expect(changeTriggered, isTrue);
  });

  testWidgets('Tapping Verify & Continue triggers onVerify callback with code', (WidgetTester tester) async {
    String? verifiedCode;

    await tester.pumpWidget(
      buildTestWidget(
        onVerify: (code) {
          verifiedCode = code;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();

    expect(verifiedCode, equals('123456'));
  });

  testWidgets('Empty OTP code does not navigate and displays Enter valid OTP', (WidgetTester tester) async {
    bool onVerifyCalled = false;

    await tester.pumpWidget(
      buildTestWidget(
        initialCode: '',
        onVerify: (_) => onVerifyCalled = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();

    expect(onVerifyCalled, isFalse);
    expect(find.text('Enter valid OTP'), findsWidgets);
  });

  testWidgets('Incomplete OTP code does not navigate and displays Enter valid OTP', (WidgetTester tester) async {
    bool onVerifyCalled = false;

    await tester.pumpWidget(
      buildTestWidget(
        initialCode: '123',
        onVerify: (_) => onVerifyCalled = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();

    expect(onVerifyCalled, isFalse);
    expect(find.text('Enter valid OTP'), findsWidgets);
  });

  testWidgets('SignInPage default Send OTP navigates to VerifyOtpPage with phone number', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: SignInPage(
          initialPhoneNumber: '+91 91234 56789',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(SignInPage), findsOneWidget);

    // Tap Send OTP
    await tester.tap(find.text('Send OTP'));
    await tester.pumpAndSettle();

    // VerifyOtpPage should now be shown
    expect(find.byType(VerifyOtpPage), findsOneWidget);
    expect(find.text('Verify OTP'), findsOneWidget);
    expect(find.text('Sent to +91 91234 56789'), findsOneWidget);

    // Tap Change mobile number to return to SignInPage
    await tester.tap(find.text('Change mobile number'));
    await tester.pumpAndSettle();

    expect(find.byType(VerifyOtpPage), findsNothing);
    expect(find.byType(SignInPage), findsOneWidget);
  });

  testWidgets('VerifyOtpPage counts down from 30 seconds and shows Resend OTP button when finished', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget(initialCountdownSeconds: 30));
    await tester.pump();

    // Initially at 30 seconds
    expect(find.text('Resend code in 00:30'), findsOneWidget);
    expect(find.text('Resend OTP'), findsNothing);

    // After 10 seconds: 20 seconds remaining
    await tester.pump(const Duration(seconds: 10));
    expect(find.text('Resend code in 00:20'), findsOneWidget);
    expect(find.text('Resend OTP'), findsNothing);

    // After another 20 seconds: countdown finished, Resend OTP button appears
    await tester.pump(const Duration(seconds: 20));
    expect(find.text('Resend OTP'), findsOneWidget);
    expect(find.text('Resend code in 00:00'), findsNothing);
  });

  testWidgets('Tapping Resend OTP restarts countdown from 30 seconds and invokes callback', (WidgetTester tester) async {
    bool resendFired = false;

    await tester.pumpWidget(
      buildTestWidget(
        initialCountdownSeconds: 0,
        onResendOtp: () {
          resendFired = true;
        },
      ),
    );
    await tester.pump();

    // At 0 seconds, Resend OTP button is immediately visible
    expect(find.text('Resend OTP'), findsOneWidget);
    expect(find.text('Resend code in 00:30'), findsNothing);

    // Tap Resend OTP
    await tester.tap(find.text('Resend OTP'));
    await tester.pump();

    // Restarts from 30 seconds countdown
    expect(find.text('Resend code in 00:30'), findsOneWidget);
    expect(find.text('Resend OTP'), findsNothing);
    expect(resendFired, isTrue);

    // Ticks down after 5 seconds
    await tester.pump(const Duration(seconds: 5));
    expect(find.text('Resend code in 00:25'), findsOneWidget);
  });
}
