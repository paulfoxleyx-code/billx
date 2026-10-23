import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/pages/business_setup_page.dart';
import 'package:billx/features/account/presentation/pages/business_tax_location_page.dart';
import 'package:billx/features/account/presentation/pages/select_business_type_page.dart';
import 'package:billx/features/account/presentation/pages/verify_otp_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onSaveAndContinue,
    String initialBusinessName = 'Ananya Stores',
    String initialOwnerName = 'Ananya Varghese',
    String initialBusinessCategory = 'Stationery & office supplies',
  }) {
    return MaterialApp(
      home: BusinessSetupPage(
        onSaveAndContinue: onSaveAndContinue,
        initialBusinessName: initialBusinessName,
        initialOwnerName: initialOwnerName,
        initialBusinessCategory: initialBusinessCategory,
      ),
    );
  }

  Widget buildTaxLocationTestWidget({
    VoidCallback? onSaveAndContinue,
    String initialCountry = 'India',
    String initialCity = 'Irinjalakuda',
    String initialState = 'Kerala',
    String initialGstin = '32ABCDE1234F1Z5',
  }) {
    return MaterialApp(
      home: BusinessTaxLocationPage(
        initialCountry: initialCountry,
        initialCity: initialCity,
        initialState: initialState,
        initialTaxId: initialGstin,
        onSaveAndContinue: onSaveAndContinue,
      ),
    );
  }

  testWidgets('BusinessSetupPage renders shop details and Continue to Location & Tax on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header & Step 3 badge
    expect(find.text('Business Setup'), findsOneWidget);
    expect(find.text('Let us set up your shop'), findsOneWidget);
    expect(find.text('STEP 3'), findsOneWidget);
    expect(find.text('Business Information'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Field labels
    expect(find.text('Business name'), findsOneWidget);
    expect(find.text('Owner name'), findsOneWidget);
    expect(find.text('Business category'), findsOneWidget);

    // 3. Field initial values
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('Ananya Varghese'), findsOneWidget);
    expect(find.text('Stationery & office supplies'), findsOneWidget);

    // 4. Action button
    expect(find.text('Continue to Location & Tax'), findsOneWidget);
  });

  testWidgets('BusinessSetupPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Business Setup'), findsOneWidget);
    expect(find.text('Business name'), findsOneWidget);
    expect(find.text('Continue to Location & Tax'), findsOneWidget);
  });

  testWidgets('Editing a form field updates the text field value', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    final businessNameFinder = find.widgetWithText(TextField, 'Ananya Stores');
    expect(businessNameFinder, findsOneWidget);

    await tester.enterText(businessNameFinder, 'Ananya Supermarket');
    await tester.pumpAndSettle();

    expect(find.text('Ananya Supermarket'), findsOneWidget);
  });

  testWidgets('Tapping Continue to Location & Tax triggers onSaveAndContinue callback', (WidgetTester tester) async {
    bool saved = false;

    await tester.pumpWidget(
      buildTestWidget(
        onSaveAndContinue: () {
          saved = true;
        },
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Continue to Location & Tax'));
    await tester.pumpAndSettle();

    expect(saved, isTrue);
  });

  testWidgets('BusinessTaxLocationPage renders Location & Tax elements and handles country switching', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    bool saved = false;
    await tester.pumpWidget(buildTaxLocationTestWidget(
      onSaveAndContinue: () {
        saved = true;
      },
    ));
    await tester.pumpAndSettle();

    // 1. Header & Step 4 badge
    expect(find.text('Location & Tax Setup'), findsOneWidget);
    expect(find.text('STEP 4 OF 4 • LOCATION & TAX'), findsOneWidget);

    // 2. India default fields
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('India'), findsOneWidget);
    expect(find.text('City'), findsOneWidget);
    expect(find.text('State'), findsOneWidget);
    expect(find.text('GST registration'), findsOneWidget);
    expect(find.text('GSTIN'), findsOneWidget);
    expect(find.text('Irinjalakuda'), findsOneWidget);
    expect(find.text('Kerala'), findsOneWidget);
    expect(find.text('32ABCDE1234F1Z5'), findsOneWidget);

    // 3. Tapping Save & Continue
    expect(find.text('Save & Continue'), findsOneWidget);
    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();
    expect(saved, isTrue);
  });

  testWidgets('BusinessTaxLocationPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTaxLocationTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Location & Tax Setup'), findsOneWidget);
    expect(find.text('Country'), findsOneWidget);
    expect(find.text('Save & Continue'), findsOneWidget);
  });

  testWidgets('VerifyOtpPage default Verify & Continue navigates to SelectBusinessTypePage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: VerifyOtpPage(
          initialCode: '123456',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VerifyOtpPage), findsOneWidget);

    // Tap Verify & Continue
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();

    // SelectBusinessTypePage should now be shown
    expect(find.byType(SelectBusinessTypePage), findsOneWidget);
    expect(find.text('What type of business do you run?'), findsOneWidget);
    expect(find.text('STEP 1 OF 3 • BUSINESS MODEL'), findsOneWidget);
  });

  testWidgets('VerifyOtpPage with nextScreenBuilder navigates directly to BusinessSetupPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      MaterialApp(
        home: VerifyOtpPage(
          initialCode: '123456',
          nextScreenBuilder: (_) => const BusinessSetupPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(VerifyOtpPage), findsOneWidget);

    // Tap Verify & Continue
    await tester.tap(find.text('Verify & Continue'));
    await tester.pumpAndSettle();

    // BusinessSetupPage should now be shown
    expect(find.byType(BusinessSetupPage), findsOneWidget);
    expect(find.text('Business Setup'), findsOneWidget);
    expect(find.text('Let us set up your shop'), findsOneWidget);
    expect(find.text('Business name'), findsOneWidget);
  });
}
