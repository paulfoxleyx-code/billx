import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/invoice_preview/presentation/pages/overdue_invoice_details_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/overdue_payment_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/overdue_reminder_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/share_document_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget() {
    return const MaterialApp(
      home: OverdueInvoiceDetailsPage(
        invoiceNumber: 'INV-2026-043',
        clientName: 'City Mart',
        clientPhone: '+91 98950 67890',
        amount: 8400.0,
        invoiceDate: '14 Sep 2026',
        dueDate: '15 Sep 2026',
        daysOverdue: '2 days',
        itemName: 'Office supply bundle',
        itemSubtitle: '1 set · Invoice total',
      ),
    );
  }

  testWidgets('OverdueInvoiceDetailsPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Invoice Details'), findsOneWidget);
    expect(find.text('INV-2026-043 · City Mart'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Hero
    expect(find.text('₹8,400'), findsNWidgets(2)); // Hero total and item row total
    expect(find.text('Outstanding balance'), findsOneWidget);
    expect(find.text('Overdue'), findsOneWidget);

    // 3. Metadata
    expect(find.text('Invoice date'), findsOneWidget);
    expect(find.text('14 Sep 2026'), findsOneWidget);
    expect(find.text('Due date'), findsOneWidget);
    expect(find.text('15 Sep 2026'), findsOneWidget);
    expect(find.text('Days overdue'), findsOneWidget);
    expect(find.text('2 days'), findsOneWidget);

    // 4. Client
    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('+91 98950 67890'), findsOneWidget);

    // 5. Item
    expect(find.text('Office supply bundle'), findsOneWidget);
    expect(find.text('1 set · Invoice total'), findsOneWidget);

    // 6. Notice Banner
    expect(
      find.text('This invoice is past its due date. Review the payment history before sending a reminder.'),
      findsOneWidget,
    );

    // 7. Middle action
    expect(find.text('Share invoice'), findsOneWidget);

    // 8. Bottom bar
    expect(find.text('Reminder'), findsOneWidget);
    expect(find.text('Record Payment'), findsOneWidget);
  });

  testWidgets('OverdueInvoiceDetailsPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Invoice Details'), findsOneWidget);
    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('Outstanding balance'), findsOneWidget);
    expect(find.text('Share invoice'), findsOneWidget);
    expect(find.text('Reminder'), findsOneWidget);
    expect(find.text('Record Payment'), findsOneWidget);
  });

  testWidgets('Tapping Share invoice navigates to ShareDocumentPage', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Share invoice'));
    await tester.pumpAndSettle();

    expect(find.byType(ShareDocumentPage), findsOneWidget);
  });

  testWidgets('Tapping Reminder navigates to OverdueReminderPage', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Reminder'));
    await tester.pumpAndSettle();

    expect(find.byType(OverdueReminderPage), findsOneWidget);
  });

  testWidgets('Tapping Record Payment navigates to OverduePaymentPage', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Record Payment'));
    await tester.pumpAndSettle();

    expect(find.byType(OverduePaymentPage), findsOneWidget);
  });
}
