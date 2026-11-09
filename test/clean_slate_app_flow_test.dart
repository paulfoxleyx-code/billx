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
  setUp(() {
    InjectionContainer.init();
    // Verify that demo toggles are FALSE by default for live users
    expect(DashboardMockDataSource.enableDemoRecentBills, isFalse);
    expect(BillingMockDataSource.enableDemoInvoices, isFalse);
    expect(PartiesMockDataSource.enableDemoParties, isFalse);
    expect(ProductsMockDataSource.enableDemoProducts, isFalse);
    expect(QuickBillMockDataSource.enableDemoLastSale, isFalse);
  });

  testWidgets('Live clean-slate mode: Dashboard shows ₹0, synced status, and no recent bills',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify Total sales this month is ₹0 for a new user
    expect(find.text('Total sales this month'), findsOneWidget);
    expect(find.text('₹0'), findsWidgets);

    // Verify sync status says all sales synced
    expect(find.text('Sync status'), findsOneWidget);
    expect(find.text('All sales synced'), findsOneWidget);
    expect(find.text('Synced'), findsOneWidget);

    // Verify recent client billing shows empty placeholder
    expect(find.text('Recent client billing'), findsOneWidget);
    expect(find.text('No recent bills'), findsOneWidget);

    // Verify NO dummy clients are visible on dashboard
    expect(find.text('Kavya Traders'), findsNothing);
    expect(find.text('Rahul Menon'), findsNothing);
    expect(find.text('Meera Stores'), findsNothing);
  });
}
