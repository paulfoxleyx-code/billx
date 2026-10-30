import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/account_page.dart';
import 'package:billx/features/account/presentation/pages/confirm_logout_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onStaySignedIn,
    VoidCallback? onLogout,
    String businessName = 'Ananya Stores',
    String email = 'ananya@example.com',
  }) {
    return MaterialApp(
      home: ConfirmLogoutPage(
        businessName: businessName,
        email: email,
        onStaySignedIn: onStaySignedIn,
        onLogout: onLogout,
      ),
    );
  }

  testWidgets('ConfirmLogoutPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Confirm Logout'), findsOneWidget);
    expect(find.text('Your account session'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Question section
    expect(find.text('Log out of SM BillX?'), findsOneWidget);
    expect(
      find.text('You can sign in again with your registered mobile number. Synced business records will remain in your account.'),
      findsOneWidget,
    );

    // 3. Status chip
    expect(find.text('All changes synced'), findsOneWidget);

    // 4. Account card
    expect(find.text('Ananya Stores · ananya@example.com'), findsOneWidget);

    // 5. Bottom dock
    expect(find.text('Stay Signed In'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);
  });

  testWidgets('ConfirmLogoutPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Confirm Logout'), findsOneWidget);
    expect(find.text('Log out of SM BillX?'), findsOneWidget);
    expect(find.text('Stay Signed In'), findsOneWidget);
    expect(find.text('Log Out'), findsOneWidget);
  });

  testWidgets('Tapping Stay Signed In triggers onStaySignedIn callback', (WidgetTester tester) async {
    bool staySignedInTriggered = false;

    await tester.pumpWidget(
      buildTestWidget(
        onStaySignedIn: () {
          staySignedInTriggered = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stay Signed In'));
    await tester.pumpAndSettle();

    expect(staySignedInTriggered, isTrue);
  });

  testWidgets('Tapping Log Out triggers onLogout callback', (WidgetTester tester) async {
    bool logoutTriggered = false;

    await tester.pumpWidget(
      buildTestWidget(
        onLogout: () {
          logoutTriggered = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();

    expect(logoutTriggered, isTrue);
  });

  testWidgets('AccountPage opens ConfirmLogoutPage on tapping Log out tile', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<AccountBloc>(
        create: (_) => InjectionContainer.createAccountBloc(),
        child: const MaterialApp(home: AccountPage()),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Log out'));
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    // ConfirmLogoutPage should now be visible
    expect(find.byType(ConfirmLogoutPage), findsOneWidget);
    expect(find.text('Log out of SM BillX?'), findsOneWidget);
    expect(find.text('All changes synced'), findsOneWidget);

    // Tapping Stay Signed In returns to AccountPage
    await tester.tap(find.text('Stay Signed In'));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmLogoutPage), findsNothing);
    expect(find.byType(AccountPage), findsOneWidget);
  });
}
