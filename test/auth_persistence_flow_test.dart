import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/presentation/pages/confirm_logout_page.dart';
import 'package:billx/features/account/presentation/pages/setup_complete_page.dart';
import 'package:billx/features/account/presentation/pages/sign_in_page.dart';
import 'package:billx/features/account/presentation/pages/welcome_page.dart';
import 'package:billx/features/dashboard/presentation/pages/main_navigation_shell.dart';
import 'package:billx/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Auth Persistence across Restarts and Logout', () {
    testWidgets('Tapping Open Home persists auth; simulated app restart opens Home directly',
        (tester) async {
      // 1. Initial fresh state in SharedPreferences
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final prefDataSource = PreferencesLocalDataSourceImpl(prefs);

      InjectionContainer.init(
        isAuthenticated: false,
        preferencesDataSource: prefDataSource,
      );

      // Verify initially unauthenticated
      expect(await prefDataSource.isAuthenticated(), isFalse);

      // 2. Pump SetupCompletePage
      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(
        const BillXApp(
          home: SetupCompletePage(
            ownerName: 'Paul',
            businessName: 'My Tech Store',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(SetupCompletePage), findsOneWidget);
      expect(find.text('Open Home'), findsOneWidget);

      // 3. Tap "Open Home"
      await tester.tap(find.text('Open Home'));
      await tester.pumpAndSettle();

      // Navigated to MainNavigationShell
      expect(find.byType(MainNavigationShell), findsOneWidget);

      // Auth is now persisted to SharedPreferences
      expect(await prefDataSource.isAuthenticated(), isTrue);

      // 4. Simulate App Restart (Kill app, restart main())
      final isAuthOnRestart = await prefDataSource.isAuthenticated();
      expect(isAuthOnRestart, isTrue);

      InjectionContainer.init(
        isAuthenticated: isAuthOnRestart,
        preferencesDataSource: prefDataSource,
      );

      await tester.pumpWidget(const BillXApp());
      await tester.pumpAndSettle();

      // App opens directly to MainNavigationShell, NOT WelcomePage!
      expect(find.byType(MainNavigationShell), findsOneWidget);
      expect(find.byType(WelcomePage), findsNothing);
    });

    testWidgets('Logging out resets persistent auth and opens SignInPage; restart opens SignInPage',
        (tester) async {
      // 1. Start authenticated
      SharedPreferences.setMockInitialValues({
        'billx_is_authenticated': true,
        'billx_pref_onboarding_completed': true,
      });
      final prefs = await SharedPreferences.getInstance();
      final prefDataSource = PreferencesLocalDataSourceImpl(prefs);

      InjectionContainer.init(
        isAuthenticated: true,
        preferencesDataSource: prefDataSource,
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BillXApp(home: ConfirmLogoutPage()));
      await tester.pumpAndSettle();

      expect(find.byType(ConfirmLogoutPage), findsOneWidget);
      final logoutBtn = find.text('Log Out');
      expect(logoutBtn, findsOneWidget);

      // 2. Tap Log Out
      await tester.tap(logoutBtn);
      await tester.pumpAndSettle();

      // Navigates directly to SignInPage (NOT WelcomePage)
      expect(find.byType(SignInPage), findsOneWidget);
      expect(find.byType(WelcomePage), findsNothing);
      expect(find.byIcon(Icons.chevron_left), findsNothing);

      // Auth is reset to false, but welcome-seen flag remains persisted
      expect(await prefDataSource.isAuthenticated(), isFalse);
      expect(await prefDataSource.hasSeenWelcome(), isTrue);

      // 3. Simulate App Restart
      final isAuthOnRestart = await prefDataSource.isAuthenticated();
      expect(isAuthOnRestart, isFalse);

      InjectionContainer.init(
        isAuthenticated: isAuthOnRestart,
        preferencesDataSource: prefDataSource,
      );

      await tester.pumpWidget(const BillXApp());
      await tester.pumpAndSettle();

      // Opens SignInPage on restart instead of WelcomePage
      expect(find.byType(SignInPage), findsOneWidget);
      expect(find.byType(WelcomePage), findsNothing);
      expect(find.byType(MainNavigationShell), findsNothing);
    });

    testWidgets('Fresh install or reinstall (empty storage) opens WelcomePage',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final prefDataSource = PreferencesLocalDataSourceImpl(prefs);

      InjectionContainer.init(
        isAuthenticated: false,
        preferencesDataSource: prefDataSource,
      );

      await tester.binding.setSurfaceSize(const Size(390, 844));
      addTearDown(() => tester.binding.setSurfaceSize(null));

      await tester.pumpWidget(const BillXApp());
      await tester.pumpAndSettle();

      expect(find.byType(WelcomePage), findsOneWidget);
      expect(find.byType(SignInPage), findsNothing);
    });
  });
}

