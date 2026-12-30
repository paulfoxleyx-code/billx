import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/account_page.dart';
import 'package:billx/features/account/presentation/pages/confirm_logout_page.dart';
import 'package:billx/features/account/presentation/pages/sign_in_page.dart';
import 'package:billx/features/account/presentation/widgets/confirm_logout_bottom_sheet.dart';
import 'package:billx/main.dart';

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

  testWidgets(
      'AccountPage opens ConfirmLogoutBottomSheet on tapping Log out tile and Cancel hides sheet without logging out',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'billx_is_authenticated': true,
      'billx_pref_onboarding_completed': true,
    });
    final sp = await SharedPreferences.getInstance();
    final prefDs = PreferencesLocalDataSourceImpl(sp);
    InjectionContainer.init(
      isAuthenticated: true,
      preferencesDataSource: prefDs,
    );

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

    // Must stay on AccountPage behind the modal bottom sheet (NOT navigate to ConfirmLogoutPage)
    expect(find.byType(ConfirmLogoutPage), findsNothing);
    expect(find.byType(AccountPage), findsOneWidget);
    expect(find.byType(ConfirmLogoutBottomSheet), findsOneWidget);
    expect(find.text('Do you really want to log out?'), findsOneWidget);

    // Tapping Cancel hides the bottom sheet without logging out
    await tester.tap(find.byKey(const ValueKey('logout_sheet_cancel_btn')));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmLogoutBottomSheet), findsNothing);
    expect(find.byType(AccountPage), findsOneWidget);
    expect(await prefDs.isAuthenticated(), isTrue);
  });

  testWidgets(
      'ConfirmLogoutBottomSheet Log Out executes current logout flow and navigates to SignInPage',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'billx_is_authenticated': true,
      'billx_pref_onboarding_completed': true,
    });
    final sp = await SharedPreferences.getInstance();
    final prefDs = PreferencesLocalDataSourceImpl(sp);
    InjectionContainer.init(
      isAuthenticated: true,
      preferencesDataSource: prefDs,
    );

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp(home: AccountPage()));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Log out'));
    await tester.tap(find.text('Log out'));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmLogoutBottomSheet), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('logout_sheet_confirm_btn')));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmLogoutBottomSheet), findsNothing);
    expect(find.byType(SignInPage), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
    expect(await prefDs.isAuthenticated(), isFalse);
  });

  testWidgets(
      'AccountPage in Tablet/Landscape opens ConfirmLogoutBottomSheet and backdrop tap dismisses without logging out',
      (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({
      'billx_is_authenticated': true,
      'billx_pref_onboarding_completed': true,
    });
    final sp = await SharedPreferences.getInstance();
    final prefDs = PreferencesLocalDataSourceImpl(sp);
    InjectionContainer.init(
      isAuthenticated: true,
      preferencesDataSource: prefDs,
    );

    tester.view.physicalSize = const Size(1024, 768);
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

    expect(find.byType(ConfirmLogoutBottomSheet), findsOneWidget);
    expect(find.byType(ConfirmLogoutPage), findsNothing);

    // Tap dark barrier area at top-left outside bottom sheet -> closes without logout
    await tester.tapAt(const Offset(20, 20));
    await tester.pumpAndSettle();

    expect(find.byType(ConfirmLogoutBottomSheet), findsNothing);
    expect(find.byType(AccountPage), findsOneWidget);
    expect(await prefDs.isAuthenticated(), isTrue);
  });
}
