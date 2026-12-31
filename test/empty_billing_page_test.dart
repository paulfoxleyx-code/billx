import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/billing/presentation/bloc/billing_bloc.dart';
import 'package:billx/features/billing/presentation/pages/billing_page.dart';
import 'package:billx/features/billing/presentation/pages/empty_billing_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onNewBill,
    bool showBottomNav = false,
  }) {
    return MaterialApp(
      home: EmptyBillingPage(
        onNewBill: onNewBill,
        showBottomNav: showBottomNav,
      ),
    );
  }

  testWidgets('EmptyBillingPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Billing'), findsOneWidget);
    expect(find.text('Your invoices will appear here'), findsOneWidget);
    expect(find.text('YS'), findsOneWidget);

    // 2. Hero figure
    expect(find.text('₹0'), findsOneWidget);
    expect(find.text('No sales recorded yet'), findsOneWidget);

    // 3. Create invoice section
    expect(find.text('Create your first invoice'), findsOneWidget);
    expect(
      find.text('Choose a client, add your products and share a professional bill in a few steps.'),
      findsOneWidget,
    );

    // 4. Hint box
    expect(
      find.text('Saved invoices appear here with paid, pending or overdue labels.'),
      findsOneWidget,
    );

    // 5. Action button
    expect(find.text('+ New Bill'), findsOneWidget);
  });

  testWidgets('EmptyBillingPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Billing'), findsOneWidget);
    expect(find.text('₹0'), findsOneWidget);
    expect(find.text('Create your first invoice'), findsOneWidget);
    expect(find.text('+ New Bill'), findsOneWidget);
  });

  testWidgets('Tapping + New Bill triggers onNewBill callback', (WidgetTester tester) async {
    bool newBillTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onNewBill: () => newBillTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ New Bill'));
    await tester.pumpAndSettle();

    expect(newBillTapped, isTrue);
  });

  testWidgets('EmptyBillingPage renders bottom navigation bar when showBottomNav is true', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget(showBottomNav: true));
    await tester.pumpAndSettle();

    expect(find.text('Create Bill'), findsOneWidget);
    expect(find.text('Billing'), findsNWidgets(2)); // Header and bottom nav item
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
  });

  testWidgets('BillingPage with isZeroState: true renders EmptyBillingPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<BillingBloc>(
        create: (_) => InjectionContainer.createBillingBloc(),
        child: const MaterialApp(
          home: BillingPage(isZeroState: true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byType(EmptyBillingPage), findsOneWidget);
    expect(find.text('Your invoices will appear here'), findsOneWidget);
    expect(find.text('₹0'), findsOneWidget);
    expect(find.text('No sales recorded yet'), findsOneWidget);
    expect(find.text('Create your first invoice'), findsOneWidget);
    expect(find.text('+ New Bill'), findsOneWidget);
  });
}
