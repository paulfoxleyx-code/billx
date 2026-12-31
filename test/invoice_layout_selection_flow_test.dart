import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:shared_preferences/shared_preferences.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/domain/entities/user_profile.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/account/presentation/bloc/account_state.dart';
import 'package:billx/features/account/presentation/pages/select_invoice_layout_page.dart';
import 'package:billx/features/dashboard/presentation/widgets/active_invoice_layout_card.dart';
import 'package:billx/features/dashboard/presentation/widgets/configured_format_setup_popup.dart';
import 'package:billx/features/dashboard/presentation/pages/main_navigation_shell.dart';
import 'package:billx/features/invoice_preview/presentation/bloc/invoice_preview_bloc.dart';
import 'package:billx/features/invoice_preview/presentation/pages/invoice_preview_page.dart';

const testProfile = UserProfile(
  id: 'usr_1',
  name: 'Ananya Varghese',
  storeName: 'Ananya Stores',
  initials: 'AV',
  phoneNumber: '+91 98765 43210',
  email: 'ananya@gmail.com',
  gstin: '32AABCA1234A1Z5',
  address: 'Kochi, Kerala',
  upiId: 'ananya@upi',
);

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    InjectionContainer.init();
    ConfiguredFormatSetupPopup.resetSessionState();
  });

  group('SelectInvoiceLayoutPage & Invoice Layout Flow Tests', () {
    testWidgets('SelectInvoiceLayoutPage renders 3 free layout templates with previews',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>(
            create: (_) => InjectionContainer.createAccountBloc(),
            child: const SelectInvoiceLayoutPage(isStandalone: true),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      // Verify Header
      expect(find.text('Choose Invoice Layout'), findsOneWidget);
      expect(find.text('INVOICE TEMPLATES'), findsOneWidget);

      // Verify all 3 templates
      expect(find.text('Classic (Recommended)'), findsOneWidget);
      expect(find.text('Compact'), findsOneWidget);
      expect(find.text('Modern Branded'), findsOneWidget);

      // Verify 3 FREE badges
      expect(find.text('FREE'), findsNWidgets(3));

      // Verify Default CTA button
      expect(find.text('Set as Default & Continue'), findsOneWidget);
    });

    testWidgets('SelectInvoiceLayoutPage allows selecting Compact and saving default layout',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      bool continued = false;
      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: accountBloc,
            child: SelectInvoiceLayoutPage(
              initialLayout: 'Classic',
              onContinue: () {
                continued = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      // Tap Compact template
      final compactCard = find.text('Compact');
      await tester.ensureVisible(compactCard);
      await tester.tap(compactCard);
      await tester.pumpAndSettle();

      // Tap 'Set as Default & Continue'
      final submitBtn = find.text('Set as Default & Continue');
      await tester.ensureVisible(submitBtn);
      await tester.tap(submitBtn);
      await tester.pumpAndSettle();

      expect(continued, isTrue);
      expect(find.text('Default invoice layout set to "Compact"'), findsOneWidget);
    });

    testWidgets('ActiveInvoiceLayoutCard displays current active layout and handles custom callback',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      bool tappedChange = false;
      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<AccountBloc>.value(
              value: accountBloc,
              child: ActiveInvoiceLayoutCard(
                onChangeLayout: () {
                  tappedChange = true;
                },
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      accountBloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(
            invoiceLayout: 'Modern Branded',
            billingType: BillingType.both,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Invoice Layout: Modern Branded'), findsOneWidget);
      expect(find.text('Change'), findsOneWidget);

      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();

      expect(tappedChange, isTrue);
    });

    testWidgets('ActiveInvoiceLayoutCard hides when billingType is thermal only',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<AccountBloc>.value(
              value: accountBloc,
              child: const ActiveInvoiceLayoutCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      accountBloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(
            invoiceLayout: 'Classic',
            billingType: BillingType.thermal,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Invoice Layout: Classic'), findsNothing);
      expect(find.textContaining('Thermal Format'), findsOneWidget);
      expect(find.byType(ActiveInvoiceLayoutCard), findsOneWidget);
    });

    testWidgets('ActiveInvoiceLayoutCard shows both features when billingType is both',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<AccountBloc>.value(
              value: accountBloc,
              child: const ActiveInvoiceLayoutCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      accountBloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(
            invoiceLayout: 'Compact',
            billingType: BillingType.both,
            paperSize: '80mm',
            thermalLayout: 'Detailed Tax',
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Configured Format Setup'), findsOneWidget);
      expect(find.text('Invoice Layout: Compact'), findsOneWidget);
      expect(find.text('Thermal Format: 80mm'), findsOneWidget);
    });

    testWidgets('ActiveInvoiceLayoutCard shows only invoice when billingType is invoice only',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: BlocProvider<AccountBloc>.value(
              value: accountBloc,
              child: const ActiveInvoiceLayoutCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      accountBloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(
            invoiceLayout: 'Classic',
            billingType: BillingType.invoice,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Configured Format Setup'), findsOneWidget);
      expect(find.text('Invoice Layout: Classic'), findsOneWidget);
      expect(find.textContaining('Thermal Format'), findsNothing);
    });

    testWidgets('InvoicePreviewPage renders Classic layout with signatory box',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final invoiceBloc = InjectionContainer.createInvoicePreviewBloc('INV-2026-048');
      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<InvoicePreviewBloc>.value(value: invoiceBloc),
            BlocProvider<AccountBloc>.value(value: accountBloc),
          ],
          child: const MaterialApp(
            home: InvoicePreviewPage(layout: 'Classic'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('Invoice Preview'), findsOneWidget);
      expect(find.text('Classic'), findsAtLeastNWidgets(1));
      expect(find.text('Authorized Signatory'), findsOneWidget);
      expect(find.text('Terms & Conditions'), findsOneWidget);
    });

    testWidgets('InvoicePreviewPage renders Compact layout with high-density format',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final invoiceBloc = InjectionContainer.createInvoicePreviewBloc('INV-2026-048');
      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<InvoicePreviewBloc>.value(value: invoiceBloc),
            BlocProvider<AccountBloc>.value(value: accountBloc),
          ],
          child: const MaterialApp(
            home: InvoicePreviewPage(layout: 'Compact'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('Invoice Preview'), findsOneWidget);
      expect(find.text('Compact'), findsAtLeastNWidgets(1));
      expect(find.text('COMPACT INVOICE'), findsOneWidget);
      expect(find.text('Thank you for your business!'), findsOneWidget);
    });

    testWidgets('InvoicePreviewPage renders Modern Branded layout with UPI Scan & Pay card',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final invoiceBloc = InjectionContainer.createInvoicePreviewBloc('INV-2026-048');
      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<InvoicePreviewBloc>.value(value: invoiceBloc),
            BlocProvider<AccountBloc>.value(value: accountBloc),
          ],
          child: const MaterialApp(
            home: InvoicePreviewPage(layout: 'Modern Branded'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('Invoice Preview'), findsOneWidget);
      expect(find.text('Modern Branded'), findsAtLeastNWidgets(1));
      expect(find.text('TAX INVOICE'), findsOneWidget);
      expect(find.text('UPI Scan & Pay'), findsOneWidget);
      expect(find.text('SETTLED'), findsOneWidget);
    });

    testWidgets('InvoicePreviewPage allows switching format on the fly via Change Format button',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final invoiceBloc = InjectionContainer.createInvoicePreviewBloc('INV-2026-048');
      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<InvoicePreviewBloc>.value(value: invoiceBloc),
            BlocProvider<AccountBloc>.value(value: accountBloc),
          ],
          child: const MaterialApp(
            home: InvoicePreviewPage(layout: 'Classic'),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('Change Format'), findsOneWidget);
      await tester.tap(find.text('Change Format'));
      await tester.pumpAndSettle();

      // Modal bottom sheet opens
      expect(find.text('Choose Invoice Layout'), findsOneWidget);
      expect(find.text('Compact'), findsOneWidget);

      // Tap Compact
      await tester.tap(find.text('Compact'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Expect Compact layout now visible
      expect(find.text('COMPACT INVOICE'), findsOneWidget);
    });

    testWidgets('ConfiguredFormatSetupPopup renders as modal popup screen with Got it action',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: accountBloc,
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showConfiguredFormatSetupPopup(context),
                    child: const Text('Open Popup'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Open Popup
      await tester.tap(find.text('Open Popup'));
      await tester.pumpAndSettle();

      // Popup screen is now visible
      expect(find.byType(ConfiguredFormatSetupPopup), findsOneWidget);
      expect(find.text('Configured Format Setup'), findsOneWidget);
      expect(find.text('Active billing format configured for your store'), findsOneWidget);
      expect(find.text('Got it'), findsOneWidget);
      expect(find.text('Customize all formats in Settings'), findsOneWidget);

      // Dismiss popup
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      expect(find.byType(ConfiguredFormatSetupPopup), findsNothing);
    });

    testWidgets('Tapping Got it persists hasSeenFormatSetupPopup and prevents showing again', (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      ConfiguredFormatSetupPopup.resetSessionState();
      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: accountBloc,
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () => showConfiguredFormatSetupPopup(context),
                    child: const Text('Open Popup'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Popup'));
      await tester.pumpAndSettle();

      expect(find.byType(ConfiguredFormatSetupPopup), findsOneWidget);

      // Tap Got it
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      // Popup dismissed
      expect(find.byType(ConfiguredFormatSetupPopup), findsNothing);
      expect(ConfiguredFormatSetupPopup.hasDismissedSession, isTrue);

      final state = accountBloc.state;
      if (state is AccountLoadedState) {
        expect(state.preferences.hasSeenFormatSetupPopup, isTrue);
      }
    });

    testWidgets('Duplicate calls to showConfiguredFormatSetupPopup only render one popup',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      ConfiguredFormatSetupPopup.resetSessionState();
      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: accountBloc,
            child: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () {
                      showConfiguredFormatSetupPopup(context);
                      showConfiguredFormatSetupPopup(context);
                    },
                    child: const Text('Open Multiple'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Open Multiple'));
      await tester.pumpAndSettle();

      // Only one popup exists
      expect(find.byType(ConfiguredFormatSetupPopup), findsOneWidget);

      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      // Completely gone - no second popup stacked beneath it
      expect(find.byType(ConfiguredFormatSetupPopup), findsNothing);
    });

    testWidgets(
        'MainNavigationShell shows popup once after login and does not repeat when switching tabs',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      ConfiguredFormatSetupPopup.resetSessionState();
      final accountBloc = InjectionContainer.createAccountBloc();

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AccountBloc>.value(value: accountBloc),
              BlocProvider(create: (_) => InjectionContainer.createDashboardBloc()),
              BlocProvider(create: (_) => InjectionContainer.createBillingBloc()),
              BlocProvider(create: (_) => InjectionContainer.createQuickBillBloc()),
              BlocProvider(create: (_) => InjectionContainer.createInvoicePreviewBloc()),
              BlocProvider(create: (_) => InjectionContainer.createProductsBloc()),
              BlocProvider(create: (_) => InjectionContainer.createPartiesBloc()),
            ],
            child: const MainNavigationShell(showFormatSetupPopup: true),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Popup is shown once after login
      expect(find.byType(ConfiguredFormatSetupPopup), findsOneWidget);

      // Tap Got it
      await tester.tap(find.text('Got it'));
      await tester.pumpAndSettle();

      expect(find.byType(ConfiguredFormatSetupPopup), findsNothing);

      // Switch to Billing tab
      await tester.tap(find.text('Billing'));
      await tester.pumpAndSettle();

      // Switch to Dashboard tab (last index)
      await tester.tap(find.text('Dashboard'));
      await tester.pumpAndSettle();

      // Switch back to Create Bill tab (first index)
      await tester.tap(find.text('Create Bill'));
      await tester.pumpAndSettle();

      // Popup DOES NOT repeat
      expect(find.byType(ConfiguredFormatSetupPopup), findsNothing);
    });
  });
}
