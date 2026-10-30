import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/billing/presentation/pages/filtered_billing_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/invoice_details_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  const sampleInvoices = [
    FilteredInvoiceModel(
      id: 'inv_047',
      clientName: 'Rahul Menon',
      invoiceNumber: 'INV-047',
      subtitle: 'INV-047 · Due 24 Sep',
      amount: 2150.0,
    ),
    FilteredInvoiceModel(
      id: 'inv_043',
      clientName: 'City Mart',
      invoiceNumber: 'INV-043',
      subtitle: 'INV-043 · Overdue',
      amount: 8400.0,
      isOverdue: true,
    ),
    FilteredInvoiceModel(
      id: 'inv_044',
      clientName: 'Arun Kumar',
      invoiceNumber: 'INV-044',
      subtitle: 'INV-044 · Due 22 Sep',
      amount: 6900.0,
    ),
    FilteredInvoiceModel(
      id: 'inv_042',
      clientName: 'Apex Logistics',
      invoiceNumber: 'INV-042',
      subtitle: 'INV-042 · Overdue',
      amount: 12500.0,
      isOverdue: true,
    ),
    FilteredInvoiceModel(
      id: 'inv_041',
      clientName: 'Greenline Traders',
      invoiceNumber: 'INV-041',
      subtitle: 'INV-041 · Due 28 Sep',
      amount: 5500.0,
    ),
    FilteredInvoiceModel(
      id: 'inv_039',
      clientName: 'Sunrise Bakers',
      invoiceNumber: 'INV-039',
      subtitle: 'INV-039 · Due 29 Sep',
      amount: 2800.0,
    ),
    FilteredInvoiceModel(
      id: 'inv_038',
      clientName: 'National Stationery',
      invoiceNumber: 'INV-038',
      subtitle: 'INV-038 · Overdue',
      amount: 1800.0,
      isOverdue: true,
    ),
    FilteredInvoiceModel(
      id: 'inv_037',
      clientName: 'Metro General Store',
      invoiceNumber: 'INV-037',
      subtitle: 'INV-037 · Due 30 Sep',
      amount: 1400.0,
    ),
  ];

  Widget buildTestWidget() {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => InjectionContainer.createInvoicePreviewBloc()),
        BlocProvider(create: (_) => InjectionContainer.createBillingBloc()),
      ],
      child: const MaterialApp(
        home: FilteredBillingPage(invoices: sampleInvoices),
      ),
    );
  }

  testWidgets('FilteredBillingPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header elements
    expect(find.text('Filtered Billing'), findsOneWidget);
    expect(find.text('Pending & overdue · September'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Hero metrics
    expect(find.text('₹41,450'), findsOneWidget);
    expect(find.text('8 matching unpaid invoices'), findsOneWidget);
    expect(find.text('Pending + Overdue'), findsOneWidget);

    // 3. Invoices list items
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('INV-047 · Due 24 Sep'), findsOneWidget);
    expect(find.text('₹2,150'), findsOneWidget);

    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('INV-043 · Overdue'), findsOneWidget);
    expect(find.text('₹8,400'), findsOneWidget);

    expect(find.text('Arun Kumar'), findsOneWidget);
    expect(find.text('INV-044 · Due 22 Sep'), findsOneWidget);
    expect(find.text('₹6,900'), findsOneWidget);

    // 4. Notice Banner
    expect(
      find.text('Showing unpaid invoices dated 01–30 Sep 2026, sorted newest first.'),
      findsOneWidget,
    );

    // 5. Bottom action dock
    expect(find.text('Edit Filters'), findsOneWidget);
    expect(find.text('Clear Filters'), findsOneWidget);
  });

  testWidgets('FilteredBillingPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Filtered Billing'), findsOneWidget);
    expect(find.text('₹41,450'), findsOneWidget);
    expect(find.text('8 matching unpaid invoices'), findsOneWidget);
    expect(find.text('Pending + Overdue'), findsOneWidget);
    expect(find.text('Edit Filters'), findsOneWidget);
    expect(find.text('Clear Filters'), findsOneWidget);
  });

  testWidgets('Tapping invoice item navigates to InvoiceDetailsPage', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // Tap on Rahul Menon
    await tester.tap(find.text('Rahul Menon'));
    await tester.pumpAndSettle();

    expect(find.byType(InvoiceDetailsPage), findsOneWidget);
  });

  testWidgets('Tapping Edit Filters pops screen', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FilteredBillingPage()),
                );
              },
              child: const Text('Open Filtered Billing'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open screen
    await tester.tap(find.text('Open Filtered Billing'));
    await tester.pumpAndSettle();
    expect(find.byType(FilteredBillingPage), findsOneWidget);

    // Tap Edit Filters
    await tester.tap(find.text('Edit Filters'));
    await tester.pumpAndSettle();
    expect(find.byType(FilteredBillingPage), findsNothing);
  });

  testWidgets('Tapping Clear Filters pops to root', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const FilteredBillingPage()),
                );
              },
              child: const Text('Open Filtered Billing'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Open screen
    await tester.tap(find.text('Open Filtered Billing'));
    await tester.pumpAndSettle();
    expect(find.byType(FilteredBillingPage), findsOneWidget);

    // Tap Clear Filters
    await tester.tap(find.text('Clear Filters'));
    await tester.pumpAndSettle();
    expect(find.byType(FilteredBillingPage), findsNothing);
  });
}
