import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/account/presentation/pages/app_settings_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestApp(AccountBloc accountBloc) {
    return MaterialApp(
      home: BlocProvider<AccountBloc>.value(
        value: accountBloc,
        child: const AppSettingsPage(),
      ),
    );
  }

  group('AppSettingsPage & Thermal Printer Settings Tests', () {
    testWidgets(
        'When onboarding selected Standard Invoice only, displays Invoice settings and HIDES Thermal printer settings',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();
      accountBloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(
            billingType: BillingType.invoice,
            invoiceLayout: 'Classic',
          ),
        ),
      );

      await tester.pumpWidget(buildTestApp(accountBloc));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('Billing preferences'), findsOneWidget);
      expect(find.text('Invoice settings'), findsOneWidget);
      expect(find.text('Thermal printer settings'), findsNothing);
    });

    testWidgets(
        'When onboarding selected Thermal Printing only, displays Thermal printer settings and HIDES Invoice settings',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();
      accountBloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(
            billingType: BillingType.thermal,
            thermalLayout: 'Standard',
          ),
        ),
      );

      await tester.pumpWidget(buildTestApp(accountBloc));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('Billing preferences'), findsOneWidget);
      expect(find.text('Thermal printer settings'), findsOneWidget);
      expect(find.text('Invoice settings'), findsNothing);
    });

    testWidgets(
        'When onboarding selected Both (Hybrid), displays BOTH Invoice settings and Thermal printer settings',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();
      accountBloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(
            billingType: BillingType.both,
            invoiceLayout: 'Classic',
            thermalLayout: 'Standard',
          ),
        ),
      );

      await tester.pumpWidget(buildTestApp(accountBloc));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('Billing preferences'), findsOneWidget);
      expect(find.text('Invoice settings'), findsOneWidget);
      expect(find.text('Thermal printer settings'), findsOneWidget);
    });

    testWidgets(
        'Tapping Thermal printer settings navigates to ThermalPrinterSettingsPage with full format & printer options',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();
      accountBloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(
            billingType: BillingType.both,
            thermalLayout: 'Standard',
            paperSize: '80mm',
          ),
        ),
      );

      await tester.pumpWidget(buildTestApp(accountBloc));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Tap Thermal printer settings
      final thermalRow = find.text('Thermal printer settings');
      expect(thermalRow, findsOneWidget);
      await tester.tap(thermalRow);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Assert on ThermalPrinterSettingsPage
      expect(find.text('Thermal Printer Settings'), findsOneWidget);
      expect(find.text('Receipt Bill Format'), findsOneWidget);
      expect(find.text('Standard Retail'), findsOneWidget);
      expect(find.text('Compact (Paper-Saver)'), findsOneWidget);
      expect(find.text('Detailed Tax / GST POS'), findsOneWidget);

      // Verify Paper Width Options
      expect(find.text('Thermal Roll Paper Width'), findsOneWidget);
      expect(find.text('58mm (2-inch)'), findsOneWidget);
      expect(find.text('80mm (3-inch)'), findsOneWidget);

      // Verify Printer Interface Options (USB gated OFF by default)
      expect(find.text('Printer Connection Interface'), findsOneWidget);
      expect(find.text('Bluetooth Wireless'), findsOneWidget);
      expect(find.text('USB / Network POS'), findsNothing);

      // Tap Compact format
      await tester.scrollUntilVisible(
        find.text('Compact (Paper-Saver)'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Compact (Paper-Saver)'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Tap 58mm paper width
      await tester.scrollUntilVisible(
        find.text('58mm (2-inch)'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('58mm (2-inch)'));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Scroll and Tap Preview Receipt
      await tester.scrollUntilVisible(
        find.text('Preview Receipt'),
        150,
        scrollable: find.byType(Scrollable).first,
      );
      final previewBtn = find.text('Preview Receipt');
      await tester.tap(previewBtn);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Verify Receipt Preview dialog opens with monospace text
      expect(find.text('YOUR STORE'), findsOneWidget);
      expect(find.text('Item 1 x 1'), findsOneWidget);

      // Close preview
      final closeBtn = find.byIcon(Icons.close);
      await tester.tap(closeBtn);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Tap back button (preferences auto-saved)
      final backBtn = find.byTooltip('Back').first;
      await tester.tap(backBtn);
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      // Returned to App Settings
      expect(find.text('App Settings'), findsOneWidget);
    });

    testWidgets(
        'When invoice only, tapping "+ Add thermal printer" enables thermal printing and shows both settings',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();
      accountBloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(
            billingType: BillingType.invoice,
            invoiceLayout: 'Classic',
          ),
        ),
      );

      await tester.pumpWidget(buildTestApp(accountBloc));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('+ Add thermal printer'), findsOneWidget);
      expect(find.text('Thermal printer settings'), findsNothing);

      // Tap + Add thermal printer
      await tester.tap(find.text('+ Add thermal printer'));
      await tester.pumpAndSettle();

      expect(find.text('Enable Thermal POS Printing?'), findsOneWidget);

      // Confirm enable
      await tester.tap(find.text('Enable Thermal'));
      await tester.pumpAndSettle();

      // Now both settings should be visible!
      expect(find.text('Thermal printer settings'), findsOneWidget);
      expect(find.text('Invoice settings'), findsOneWidget);
    });

    testWidgets(
        'When thermal only, tapping "+ Add standard invoice" enables standard invoices and shows both settings',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();
      accountBloc.add(
        const SavePreferencesEvent(
          OnboardingPreferences(
            billingType: BillingType.thermal,
            thermalLayout: 'Standard',
          ),
        ),
      );

      await tester.pumpWidget(buildTestApp(accountBloc));
      await tester.pump(const Duration(milliseconds: 200));
      await tester.pumpAndSettle();

      expect(find.text('+ Add standard invoice'), findsOneWidget);
      expect(find.text('Invoice settings'), findsNothing);

      // Tap + Add standard invoice
      await tester.tap(find.text('+ Add standard invoice'));
      await tester.pumpAndSettle();

      expect(find.text('Enable Standard Invoices?'), findsOneWidget);

      // Confirm enable
      await tester.tap(find.text('Enable Invoice'));
      await tester.pumpAndSettle();

      // Now both settings should be visible!
      expect(find.text('Invoice settings'), findsOneWidget);
      expect(find.text('Thermal printer settings'), findsOneWidget);
    });
  });
}
