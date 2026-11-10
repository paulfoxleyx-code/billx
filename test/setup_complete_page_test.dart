import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/pages/business_tax_location_page.dart';
import 'package:billx/features/account/presentation/pages/setup_complete_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    String ownerName = 'Ananya',
    String businessName = 'Ananya Stores',
    BusinessType? businessType,
    String? businessCategory,
    VoidCallback? onAddProducts,
    VoidCallback? onAddClient,
    VoidCallback? onCreateFirstBill,
    VoidCallback? onFinishSettings,
    VoidCallback? onOpenHome,
  }) {
    return MaterialApp(
      home: SetupCompletePage(
        ownerName: ownerName,
        businessName: businessName,
        businessType: businessType,
        businessCategory: businessCategory,
        onAddProducts: onAddProducts,
        onAddClient: onAddClient,
        onCreateFirstBill: onCreateFirstBill,
        onFinishSettings: onFinishSettings,
        onOpenHome: onOpenHome,
      ),
    );
  }

  testWidgets('SetupCompletePage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Setup Complete'), findsOneWidget);
    expect(find.text('Your business is ready'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Heading and subtitle
    expect(find.text('Welcome, Ananya'), findsOneWidget);
    expect(find.text('Ananya Stores is ready for its first invoice.'), findsOneWidget);

    // 3. Step list items
    expect(find.text('1. Add your products'), findsOneWidget);
    expect(find.text('Save prices, units and stock'), findsOneWidget);

    expect(find.text('2. Add a client'), findsOneWidget);
    expect(find.text('Save their contact and billing details'), findsOneWidget);

    expect(find.text('3. Create your first bill'), findsOneWidget);
    expect(find.text('Choose items, review and share'), findsOneWidget);

    // 4. Secondary button
    expect(find.text('Finish account settings'), findsOneWidget);

    // 5. Bottom action button
    expect(find.text('Open Home'), findsOneWidget);
  });

  testWidgets('SetupCompletePage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Setup Complete'), findsOneWidget);
    expect(find.text('Welcome, Ananya'), findsOneWidget);
    expect(find.text('Open Home'), findsOneWidget);
  });

  testWidgets('Tapping step items triggers corresponding callbacks', (WidgetTester tester) async {
    bool addProductsTapped = false;
    bool addClientTapped = false;
    bool createBillTapped = false;
    bool finishSettingsTapped = false;
    bool openHomeTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onAddProducts: () => addProductsTapped = true,
        onAddClient: () => addClientTapped = true,
        onCreateFirstBill: () => createBillTapped = true,
        onFinishSettings: () => finishSettingsTapped = true,
        onOpenHome: () => openHomeTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('1. Add your products'));
    await tester.pumpAndSettle();
    expect(addProductsTapped, isTrue);

    await tester.tap(find.text('2. Add a client'));
    await tester.pumpAndSettle();
    expect(addClientTapped, isTrue);

    await tester.tap(find.text('3. Create your first bill'));
    await tester.pumpAndSettle();
    expect(createBillTapped, isTrue);

    await tester.tap(find.text('Finish account settings'));
    await tester.pumpAndSettle();
    expect(finishSettingsTapped, isTrue);

    await tester.tap(find.text('Open Home'));
    await tester.pumpAndSettle();
    expect(openHomeTapped, isTrue);
  });

  testWidgets('BusinessTaxLocationPage default Save & Continue navigates to SetupCompletePage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: BusinessTaxLocationPage(
          ownerName: 'Ananya Varghese',
          businessName: 'Ananya Stores',
          initialCountry: 'India',
          initialState: 'Kerala',
          initialCity: 'Kochi',
          initialTaxId: '32ABCDE1234F1Z5',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(BusinessTaxLocationPage), findsOneWidget);

    // Tap Save & Continue
    await tester.tap(find.text('Save & Continue'));
    await tester.pumpAndSettle();

    // SetupCompletePage should now be shown
    expect(find.byType(SetupCompletePage), findsOneWidget);
    expect(find.text('Setup Complete'), findsOneWidget);
    expect(find.text('Welcome, Ananya'), findsOneWidget);
    expect(find.text('Ananya Stores is ready for its first invoice.'), findsOneWidget);
  });

  testWidgets('SetupCompletePage dynamically displays Services labels when businessType is Services', (WidgetTester tester) async {
    await tester.pumpWidget(
      buildTestWidget(
        businessType: BusinessType.services,
        businessCategory: 'IT, Creative, Freelance & Web',
      ),
    );
    await tester.pumpAndSettle();

    // Verify services-specific title and subtitle
    expect(find.text('1. Add your services'), findsOneWidget);
    expect(find.text('Save service rates, duration and staff'), findsOneWidget);

    // Products label should not be displayed
    expect(find.text('1. Add your products'), findsNothing);
    expect(find.text('Save prices, units and stock'), findsNothing);
  });
}
