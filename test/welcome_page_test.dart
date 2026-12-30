import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/pages/confirm_logout_page.dart';
import 'package:billx/features/account/presentation/pages/sign_in_page.dart';
import 'package:billx/features/account/presentation/pages/welcome_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onGetStarted,
  }) {
    return MaterialApp(
      home: WelcomePage(
        onGetStarted: onGetStarted,
      ),
    );
  }

  testWidgets('WelcomePage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('A product of Salesmarker.in'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsNothing);

    // 2. Hero card
    expect(find.text('SM BillX'), findsOneWidget);
    expect(find.text('Your counter.\nYour business.\nUnder control.'), findsOneWidget);
    expect(
      find.text('Create bills, collect payments and keep your shop organised.'),
      findsOneWidget,
    );

    // 3. Section heading
    expect(find.text('Made for everyday business'), findsOneWidget);

    // 4. Value propositions
    expect(find.text('Create invoices in minutes'), findsOneWidget);
    expect(find.text('Reuse saved products and clients.'), findsOneWidget);

    expect(find.text('Know what you are owed'), findsOneWidget);
    expect(find.text('See received, pending and overdue balances.'), findsOneWidget);

    expect(find.text('Carry your shop with you'), findsOneWidget);
    expect(find.text('Access your catalogue and records on the go.'), findsOneWidget);

    // 5. Bottom dock
    expect(find.text('Get Started'), findsOneWidget);
  });

  testWidgets('WelcomePage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Welcome'), findsOneWidget);
    expect(find.text('SM BillX'), findsOneWidget);
    expect(find.text('Made for everyday business'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);
  });

  testWidgets('Tapping Get Started triggers onGetStarted callback', (WidgetTester tester) async {
    bool getStartedTriggered = false;

    await tester.pumpWidget(
      buildTestWidget(
        onGetStarted: () {
          getStartedTriggered = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(getStartedTriggered, isTrue);
  });

  testWidgets('Pressing Enter on keyboard triggers onGetStarted', (WidgetTester tester) async {
    bool getStartedTriggered = false;

    await tester.pumpWidget(
      buildTestWidget(
        onGetStarted: () {
          getStartedTriggered = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();

    expect(getStartedTriggered, isTrue);
  });

  testWidgets('ConfirmLogoutPage default Log Out navigates to SignInPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: ConfirmLogoutPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmLogoutPage), findsOneWidget);

    // Tap Log Out
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();

    // SignInPage should now be visible directly (WelcomePage skipped on logout)
    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.byType(WelcomePage), findsNothing);
    expect(find.text('Sign In'), findsOneWidget);
    expect(find.text('Sign in with your mobile'), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
  });
}
