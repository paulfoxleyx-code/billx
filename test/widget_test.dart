import 'package:flutter_test/flutter_test.dart';
import 'package:billx/main.dart';
import 'package:billx/core/di/injection_container.dart';

import 'package:billx/features/account/data/datasources/account_mock_datasource.dart';
import 'fixtures/user_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      accountDataSourceParam: AccountMockDataSource(initialProfile: testAnanyaProfile),
    );
  });

  testWidgets('BillXApp loads on Create Bill first and Dashboard tab opens last index', (WidgetTester tester) async {
    await tester.pumpWidget(const BillXApp());
    // Advance time for async mock data
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // First screen is Create Bill (Add Products)
    expect(find.text('Add Products'), findsOneWidget);
    expect(find.text('Create Bill'), findsOneWidget);
    expect(find.text('Billing'), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);

    // Navigate to Dashboard (last index)
    await tester.tap(find.text('Dashboard'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify store title is displayed on Dashboard
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('Total sales this month'), findsOneWidget);
    expect(find.text('New Sale'), findsOneWidget);
    expect(find.text('Repeat last sale'), findsOneWidget);
    expect(find.text('Sync status'), findsNothing);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Recent client billing'), findsOneWidget);
  });

  testWidgets('Tapping Language card on dashboard navigates to LanguageRegionPage and back',
      (WidgetTester tester) async {
    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Dashboard'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap on Language card
    final languageFinder = find.text('Language');
    expect(languageFinder, findsOneWidget);
    await tester.tap(languageFinder);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify Language & Region page is rendered
    expect(find.text('Language & Region'), findsOneWidget);
    expect(find.text('Display language'), findsOneWidget);
    expect(find.text('Regional formats'), findsOneWidget);

    // Test back button
    await tester.tap(find.byTooltip('Back'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Language & Region'), findsNothing);
    expect(find.text('Language'), findsOneWidget);
  });
}
