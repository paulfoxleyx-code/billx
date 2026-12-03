import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/business_setup_page.dart';
import 'package:billx/features/account/presentation/pages/business_tax_location_page.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/account/presentation/pages/select_printing_mode_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestSetupPage({
    AccountBloc? bloc,
    VoidCallback? onSaveAndContinue,
    bool showAllStepsInline = true,
  }) {
    final accountBloc = bloc ?? InjectionContainer.createAccountBloc();

    return MaterialApp(
      home: BlocProvider<AccountBloc>.value(
        value: accountBloc,
        child: BusinessSetupPage(
          onSaveAndContinue: onSaveAndContinue,
          showAllStepsInline: showAllStepsInline,
        ),
      ),
    );
  }

  group('Dedicated Screen 1: SelectBusinessTypePage Tests', () {
    testWidgets('SelectBusinessTypePage renders options, categories and handles Other on Mobile', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      bool continued = false;
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: InjectionContainer.createAccountBloc(),
            child: SelectBusinessTypePage(
              onContinue: () {
                continued = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      // Step 1 Header & badge
      expect(find.text('STEP 1 OF 3 • BUSINESS MODEL'), findsOneWidget);
      expect(find.text('What type of business do you run?'), findsOneWidget);

      // Business Model cards
      expect(find.text('Vendor / Retail / Wholesale'), findsOneWidget);
      expect(find.text('Services'), findsOneWidget);
      expect(find.text('Both (Products & Services)'), findsNothing);

      // Default Vendor categories
      expect(find.text('Grocery & Supermarket'), findsOneWidget);

      // Scroll to and switch to Services
      await tester.scrollUntilVisible(
        find.text('Services'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Services'));
      await tester.pumpAndSettle();

      // Scroll to Services categories
      await tester.scrollUntilVisible(
        find.widgetWithText(FilterChip, 'Repair & Maintenance (Auto/Home)'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.widgetWithText(FilterChip, 'Repair & Maintenance (Auto/Home)'), findsOneWidget);
      expect(find.widgetWithText(FilterChip, 'Salon, Spa & Personal Care'), findsOneWidget);

      // Tap Other - reveals custom category input field
      await tester.scrollUntilVisible(
        find.widgetWithText(FilterChip, 'Other'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.widgetWithText(FilterChip, 'Other'));
      await tester.pumpAndSettle();

      // Ensure custom category textfield appears and can receive input
      expect(find.byKey(const Key('custom_category_input')), findsOneWidget);
      await tester.enterText(
        find.byKey(const Key('custom_category_input')),
        'Photography & Studio',
      );
      await tester.pumpAndSettle();
      expect(find.text('Photography & Studio'), findsOneWidget);

      // Tap Continue in bottom navigation bar
      await tester.tap(find.text('Continue to Printing Setup'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(continued, isTrue);
    });

    testWidgets('Tapping continue with Other selected and empty custom category shows error message and does not navigate', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      bool continued = false;
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: InjectionContainer.createAccountBloc(),
            child: SelectBusinessTypePage(
              onContinue: () => continued = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap Other
      await tester.scrollUntilVisible(
        find.widgetWithText(FilterChip, 'Other'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.widgetWithText(FilterChip, 'Other'));
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('custom_category_input')), findsOneWidget);

      // Tap Continue without typing anything
      await tester.tap(find.text('Continue to Printing Setup'));
      await tester.pumpAndSettle();

      // Does NOT navigate and shows error
      expect(continued, isFalse);
      expect(find.text('Please enter your category name'), findsOneWidget);

      // Typing in input clears the error
      await tester.enterText(find.byKey(const Key('custom_category_input')), 'Pet Supplies');
      await tester.pumpAndSettle();
      expect(find.text('Please enter your category name'), findsNothing);

      // Now continue succeeds
      await tester.pump(const Duration(milliseconds: 600));
      await tester.tap(find.text('Continue to Printing Setup'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(continued, isTrue);
    });

    testWidgets('SelectBusinessTypePage renders adaptive layout on Tablet (820 x 1180)', (tester) async {
      tester.view.physicalSize = const Size(820, 1180);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: InjectionContainer.createAccountBloc(),
            child: const SelectBusinessTypePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('STEP 1 OF 3 • BUSINESS MODEL'), findsOneWidget);
      expect(find.text('What type of business do you run?'), findsOneWidget);
      expect(find.text('Continue to Printing Setup'), findsOneWidget);
    });

    testWidgets('Pressing Enter key on keyboard jumps to categories and then continues in SelectBusinessTypePage', (tester) async {
      bool continued = false;
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: InjectionContainer.createAccountBloc(),
            child: SelectBusinessTypePage(
              onContinue: () => continued = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // First Enter: moves focus from Business Model to Category
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(continued, isFalse);

      // Second Enter: confirms current category and continues
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(continued, isTrue);
    });

    testWidgets('Arrow keys navigate business models and categories, and Enter confirms selection and continues', (tester) async {
      bool continued = false;
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: InjectionContainer.createAccountBloc(),
            child: SelectBusinessTypePage(
              onContinue: () => continued = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Initial selection is Vendor
      // Press ArrowDown -> selects Services
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilterChip, 'Repair & Maintenance (Auto/Home)'), findsOneWidget);

      // 2. Press ArrowUp -> switches back to Vendor
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(FilterChip, 'Grocery & Supermarket'), findsOneWidget);

      // 3. Press Enter -> jumps to categories section
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(continued, isFalse);

      // 4. Press ArrowRight -> moves to 'Mobile, Electronics & Computers'
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pumpAndSettle();

      // 5. Press Enter -> selects 'Mobile, Electronics & Computers'
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(continued, isFalse);

      final chipFinder = find.widgetWithText(FilterChip, 'Mobile, Electronics & Computers');
      final chip = tester.widget<FilterChip>(chipFinder);
      expect(chip.selected, isTrue);

      // 6. Press Enter again -> continues to Printing Setup
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(continued, isTrue);
    });
  });

  group('Dedicated Screen 2: SelectPrintingModePage Tests', () {
    testWidgets('SelectPrintingModePage renders billing cards, thermal config and preview', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      bool continued = false;
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: InjectionContainer.createAccountBloc(),
            child: SelectPrintingModePage(
              onContinue: () {
                continued = true;
              },
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      // Header & Badge
      expect(find.text('STEP 2 OF 3 • BILLING & PRINTING'), findsOneWidget);
      expect(find.text('Printing & Billing Setup'), findsOneWidget);

      // Billing modes
      expect(find.text('Standard Invoice (A4 / PDF / Eco)'), findsOneWidget);
      expect(find.text('Thermal Printing (POS Receipts)'), findsOneWidget);
      expect(find.text('Both (Hybrid - Invoice & Thermal)'), findsOneWidget);
      expect(find.text('RECOMMENDED'), findsOneWidget);

      // Scroll to Thermal Roll Paper sizes
      await tester.scrollUntilVisible(
        find.text('58mm (2-inch roll)'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('58mm (2-inch roll)'), findsOneWidget);
      expect(find.text('80mm (3-inch roll)'), findsOneWidget);

      // Connection types (USB / Network POS gated OFF by default)
      expect(find.text('Bluetooth Wireless'), findsOneWidget);
      expect(find.text('USB / Network POS'), findsNothing);

      // Scroll to Thermal Receipt Preview
      await tester.scrollUntilVisible(
        find.text('Receipt Preview (80mm Thermal Roll)'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Receipt Preview (80mm Thermal Roll)'), findsOneWidget);
      expect(find.text('*** ANANYA STORES ***'), findsOneWidget);

      // Tap 58mm paper size
      await tester.scrollUntilVisible(
        find.text('58mm (2-inch roll)'),
        -100,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('58mm (2-inch roll)'));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Receipt Preview (58mm Thermal Roll)'),
        100,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('Receipt Preview (58mm Thermal Roll)'), findsOneWidget);

      // Tap Continue in bottom navigation bar
      await tester.tap(find.text('Continue to Business Details'));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(continued, isTrue);
    });

    testWidgets('Opening Full Preview and setting a layout as default updates selection and keeps only one active border', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: InjectionContainer.createAccountBloc(),
            child: const SelectPrintingModePage(
              initialInvoiceLayout: 'Modern Branded',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Modern Branded is initially selected
      expect(find.text('Selected as Default'), findsOneWidget);

      // Scroll to Compact and tap Full Preview
      final fullPreviewButtons = find.text('Full Preview');
      await tester.scrollUntilVisible(
        fullPreviewButtons.at(1),
        100,
        scrollable: find.byType(Scrollable).last,
      );
      await tester.tap(fullPreviewButtons.at(1));
      await tester.pumpAndSettle();

      // Modal bottom sheet is open
      expect(find.text('Sample Invoice Preview (A4 View)'), findsOneWidget);
      expect(find.text('Apply This Layout'), findsOneWidget);

      // Tap Apply This Layout
      await tester.tap(find.text('Apply This Layout'));
      await tester.pumpAndSettle();

      // Verify Compact is now the single selected default with single ACTIVE badge
      expect(find.text('Selected as Default'), findsOneWidget);
      expect(find.text('ACTIVE'), findsOneWidget);
    });

    testWidgets('SelectPrintingModePage renders adaptive layout on Tablet (820 x 1180)', (tester) async {
      tester.view.physicalSize = const Size(820, 1180);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: InjectionContainer.createAccountBloc(),
            child: const SelectPrintingModePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('STEP 2 OF 3 • BILLING & PRINTING'), findsOneWidget);
      expect(find.text('Printing & Billing Setup'), findsOneWidget);
      expect(find.text('Continue to Business Details'), findsOneWidget);
    });

    testWidgets('SelectPrintingModePage renders 2-column layout in landscape view (1280 x 800)', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: InjectionContainer.createAccountBloc(),
            child: const SelectPrintingModePage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('STEP 2 OF 3 • BILLING & PRINTING'), findsOneWidget);
      expect(find.text('Printing & Billing Setup'), findsOneWidget);
      expect(find.text('How will you bill your customers?'), findsOneWidget);
      expect(find.text('Thermal Printer Configuration'), findsOneWidget);
      expect(find.text('Standard Invoice Options (A4 / PDF)'), findsOneWidget);
      expect(find.text('Continue to Business Details'), findsOneWidget);
    });

    testWidgets('Arrow keys navigate billing mode, layout and paper size, Enter confirms and continues in SelectPrintingModePage', (tester) async {
      bool continued = false;
      await tester.pumpWidget(
        MaterialApp(
          home: BlocProvider<AccountBloc>.value(
            value: InjectionContainer.createAccountBloc(),
            child: SelectPrintingModePage(
              onContinue: () => continued = true,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Default is Both (Hybrid) (index 2)
      // 1. Press ArrowUp -> moves to Thermal Printing (index 1)
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();

      // 2. Press ArrowUp -> moves to Standard Invoice (index 0)
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowUp);
      await tester.pumpAndSettle();

      // 3. Press ArrowDown -> moves back to Thermal Printing
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      // 4. Press ArrowDown -> moves to Both (Hybrid)
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      // 5. Press Enter -> jumps to Default Invoice Layout section
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(continued, isFalse);

      // 6. Press ArrowDown -> moves to 'Compact' layout
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowDown);
      await tester.pumpAndSettle();

      // 7. Press Enter -> selects 'Compact' layout
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(continued, isFalse);

      // 8. Press Enter again -> jumps to Thermal Paper Size (since Both is selected)
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(continued, isFalse);

      // 9. Press ArrowLeft -> selects 58mm paper size
      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pumpAndSettle();

      // 10. Press Enter -> continues to Business Details
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(continued, isTrue);
    });
  });

  group('Step 3: BusinessSetupPage & Summary Overview Tests', () {
    testWidgets('BusinessSetupPage with default summary renders configured preferences overview', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(
        buildTestSetupPage(showAllStepsInline: false),
      );
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('Business Setup'), findsOneWidget);
      expect(find.text('Configured Onboarding Setup'), findsOneWidget);
      expect(find.text('Business Model'), findsOneWidget);
      expect(find.text('Billing & Print'), findsOneWidget);
      expect(find.text('Continue to Location & Tax'), findsOneWidget);
    });

    testWidgets('Renders inline steps when showAllStepsInline is true', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(buildTestSetupPage(showAllStepsInline: true));
      await tester.pumpAndSettle();
      await tester.pump(const Duration(milliseconds: 200));

      expect(find.text('How will you bill your customers?'), findsOneWidget);
      expect(find.text('What type of business do you run?'), findsOneWidget);
      expect(find.text('Continue to Location & Tax'), findsOneWidget);
    });
  });

  group('Step 4: BusinessTaxLocationPage Tests', () {
    testWidgets('BusinessTaxLocationPage renders location & tax fields and handles country selection', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      bool saved = false;
      await tester.pumpWidget(
        MaterialApp(
          home: BusinessTaxLocationPage(
            initialCity: 'Irinjalakuda',
            initialState: 'Kerala',
            initialTaxId: '32ABCDE1234F1Z5',
            onSaveAndContinue: () {
              saved = true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Location & Tax Setup'), findsOneWidget);
      expect(find.text('STEP 4 OF 4 • LOCATION & TAX'), findsOneWidget);
      expect(find.text('Country'), findsOneWidget);
      expect(find.text('India'), findsOneWidget);
      expect(find.text('Save & Continue'), findsOneWidget);

      await tester.tap(find.text('Save & Continue'));
      await tester.pumpAndSettle();
      expect(saved, isTrue);
    });
  });
}
