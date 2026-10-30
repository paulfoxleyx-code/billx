import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/invoice_preview/presentation/pages/pending_invoice_preview_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget() {
    return const MaterialApp(
      home: PendingInvoicePreviewPage(
        invoiceNumber: 'INV-2026-047',
        storeName: 'Ananya Stores',
        gstin: '32ABCDE1234F1Z5',
        clientName: 'Rahul Menon',
        clientAddress: 'Irinjalakuda, Kerala · +91 98470 12345',
        itemName: 'Hardbound Notebook',
        itemDetails: '25 pieces × ₹86 · Tax included',
        amount: 2150.0,
        dueDate: '24 Sep 2026',
        upiId: 'ananyastores@upi',
      ),
    );
  }

  testWidgets('PendingInvoicePreviewPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Invoice Preview'), findsOneWidget);
    expect(find.text('INV-2026-047'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Store
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('GSTIN: 32ABCDE1234F1Z5'), findsOneWidget);

    // 3. Client
    expect(find.text('Bill to · Rahul Menon'), findsOneWidget);
    expect(find.text('Irinjalakuda, Kerala · +91 98470 12345'), findsOneWidget);

    // 4. Item
    expect(find.text('Hardbound Notebook'), findsOneWidget);
    expect(find.text('25 pieces × ₹86 · Tax included'), findsOneWidget);
    expect(find.text('₹2,150'), findsNWidgets(2)); // Item amount and total

    // 5. Total and Status
    expect(find.text('Invoice total'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);

    // 6. Metadata
    expect(find.text('Received'), findsOneWidget);
    expect(find.text('₹0.00'), findsOneWidget);
    expect(find.text('Due date'), findsOneWidget);
    expect(find.text('24 Sep 2026'), findsOneWidget);

    // 7. Payment Banner
    expect(find.text('Payment to Ananya Stores'), findsOneWidget);
    expect(find.text('UPI: ananyastores@upi'), findsOneWidget);
    expect(find.text('Please mention INV-2026-047.'), findsOneWidget);

    // 8. Bottom bar
    expect(find.text('Download PDF'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });

  testWidgets('PendingInvoicePreviewPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Invoice Preview'), findsOneWidget);
    expect(find.text('Bill to · Rahul Menon'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Download PDF'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });

  testWidgets('Tapping Download PDF shows feedback snackbar', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Download PDF'));
    await tester.pump();

    expect(find.text('Downloading PDF...'), findsOneWidget);
  });

  testWidgets('Tapping Share shows feedback snackbar', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Share'));
    await tester.pump();

    expect(find.text('Sharing invoice...'), findsOneWidget);
  });
}
