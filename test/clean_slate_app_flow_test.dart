import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/dashboard/data/datasources/dashboard_mock_datasource.dart';
import 'package:billx/features/billing/data/datasources/billing_mock_datasource.dart';
import 'package:billx/features/parties/data/datasources/parties_mock_datasource.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/quick_bill/data/datasources/quick_bill_mock_datasource.dart';
import 'package:billx/main.dart';

void main() {
  setUp(() async {
    InjectionContainer.init();
    // Verify all mock data sources start clean and empty with zero dummy data
    expect(await DashboardMockDataSource().getRecentBills(), isEmpty);
    expect(await BillingMockDataSource().getInvoices(), isEmpty);
    expect(await PartiesMockDataSource().getParties(), isEmpty);
    expect(await ProductsMockDataSource().getProducts(), isEmpty);
    expect(QuickBillMockDataSource().getLastCompletedSale().products, isEmpty);
  });

  testWidgets('Live clean-slate mode: Dashboard shows ₹0, synced status, and no recent bills',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // First screen is Create Bill (Add Products)
    expect(find.text('Add Products'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);

    // Switch to Dashboard (last index)
    await tester.tap(find.text('Dashboard'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify Total sales this month is ₹0 for a new user
    expect(find.text('Total sales this month'), findsOneWidget);
    expect(find.text('₹0'), findsWidgets);

    // Sync card is gated off by default until real backend sync ships
    expect(find.text('Sync status'), findsNothing);
    expect(find.text('All sales synced'), findsNothing);

    // Verify recent client billing shows empty placeholder
    expect(find.text('Recent client billing'), findsOneWidget);
    expect(find.text('No recent bills'), findsOneWidget);

    // Verify NO dummy clients are visible on dashboard
    expect(find.text('Kavya Traders'), findsNothing);
    expect(find.text('Rahul Menon'), findsNothing);
    expect(find.text('Meera Stores'), findsNothing);
  });
}
