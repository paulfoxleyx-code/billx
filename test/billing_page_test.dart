import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/main.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/pages/account_page.dart';
import 'package:billx/features/billing/data/datasources/billing_mock_datasource.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      billingDataSourceParam: BillingMockDataSource(
        initialInvoices: testBillingInvoices,
        summaryOverride: testBillingSummary,
      ),
    );
  });

  tearDown(() {});

  testWidgets('Billing screen renders properly on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap the 'Billing' tab in the bottom nav
    await tester.tap(find.text('Billing'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify Billing screen header & hero figures
    expect(find.text('Billing'), findsAtLeast(1));
    expect(find.text('All your invoices, in one place'), findsOneWidget);
    expect(find.text('42 invoices · September 2026'), findsOneWidget);
    expect(find.text('Search name or invoice'), findsOneWidget);

    // Verify filter chips
    expect(find.text('All 42'), findsOneWidget);
    expect(find.text('Paid 34'), findsOneWidget);
    expect(find.text('Pending 6'), findsOneWidget);
    expect(find.text('Overdue 2'), findsOneWidget);

    // Verify sort chips
    expect(find.text('Newest ↓'), findsOneWidget);

    // Verify invoice items from screenshot
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('Meera Stores'), findsOneWidget);
    expect(find.text('City Mart'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.tune));
    await tester.pumpAndSettle();

    expect(find.text('Bill Filters'), findsOneWidget);
    expect(find.text('Find the invoices you need'), findsOneWidget);
    expect(find.text('Invoice status'), findsOneWidget);
    expect(find.text('Status'), findsOneWidget);
    expect(find.text('Date range'), findsOneWidget);
    expect(find.text('From'), findsOneWidget);
    expect(find.text('To'), findsOneWidget);
    expect(find.text('Amount range'), findsOneWidget);
    expect(find.text('Minimum'), findsOneWidget);
    expect(find.text('Maximum'), findsOneWidget);
    expect(find.text('Party'), findsOneWidget);
    expect(find.text('Reset'), findsOneWidget);
    expect(find.text('Apply Filters'), findsOneWidget);
  });

  testWidgets('Billing screen renders properly on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap the 'Billing' tab in NavigationRail
    await tester.tap(find.text('Billing'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('All your invoices, in one place'), findsOneWidget);
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.byType(NavigationRail), findsOneWidget);
  });

  testWidgets('Tapping profile avatar in Billing screen navigates to AccountPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap the 'Billing' tab in the bottom nav
    await tester.tap(find.text('Billing'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap profile avatar
    await tester.tap(find.text('YS'));
    await tester.pumpAndSettle();

    expect(find.byType(AccountPage), findsOneWidget);
  });
}
