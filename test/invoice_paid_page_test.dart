import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/invoice_preview/presentation/pages/invoice_paid_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/share_document_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onDone,
    VoidCallback? onShareReceipt,
    VoidCallback? onBack,
  }) {
    return MaterialApp(
      home: InvoicePaidPage(
        invoiceNumber: 'INV-2026-047',
        clientName: 'Rahul Menon',
        totalReceived: 2150.0,
        invoiceTotal: 2150.0,
        balanceDue: 0.0,
        paymentHistory: const [
          InvoicePaymentHistoryItem(
            title: 'UPI payment',
            subtitle: '17 Sep · First instalment',
            amount: 1000.0,
          ),
          InvoicePaymentHistoryItem(
            title: 'Cash payment',
            subtitle: '17 Sep · Final instalment',
            amount: 1150.0,
          ),
        ],
        onDone: onDone,
        onShareReceipt: onShareReceipt,
        onBack: onBack,
      ),
    );
  }

  testWidgets('InvoicePaidPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Invoice Paid'), findsOneWidget);
    expect(find.text('INV-2026-047 · Settled'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Hero Section & Status Badge
    expect(find.text('₹2,150'), findsOneWidget);
    expect(find.text('Total received'), findsOneWidget);
    expect(find.text('Paid'), findsOneWidget);

    // 3. Client Section
    expect(find.text('Rahul Menon'), findsOneWidget);

    // 4. Summary Rows
    expect(find.text('Invoice total'), findsOneWidget);
    expect(find.text('₹2,150.00'), findsOneWidget);
    expect(find.text('Balance due'), findsOneWidget);
    expect(find.text('₹0.00'), findsOneWidget);

    // 5. Payment History
    expect(find.text('Payment history'), findsOneWidget);
    expect(find.text('UPI payment'), findsOneWidget);
    expect(find.text('17 Sep · First instalment'), findsOneWidget);
    expect(find.text('₹1,000'), findsOneWidget);

    expect(find.text('Cash payment'), findsOneWidget);
    expect(find.text('17 Sep · Final instalment'), findsOneWidget);
    expect(find.text('₹1,150'), findsOneWidget);

    // 6. Settlement Notice
    expect(find.text('This invoice is fully paid.'), findsOneWidget);

    // 7. Bottom Actions
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Share Receipt'), findsOneWidget);
  });

  testWidgets('InvoicePaidPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Invoice Paid'), findsOneWidget);
    expect(find.text('INV-2026-047 · Settled'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Share Receipt'), findsOneWidget);
  });

  testWidgets('InvoicePaidPage renders adaptive layout on Desktop (1440 x 900)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Invoice Paid'), findsOneWidget);
    expect(find.text('INV-2026-047 · Settled'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
  });

  testWidgets('Tapping Share Receipt navigates to ShareDocumentPage by default', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Share Receipt'));
    await tester.pumpAndSettle();

    expect(find.byType(ShareDocumentPage), findsOneWidget);
  });

  testWidgets('Invokes custom callbacks for Done and Share Receipt when provided', (WidgetTester tester) async {
    var doneTapped = false;
    var shareTapped = false;

    await tester.pumpWidget(buildTestWidget(
      onDone: () => doneTapped = true,
      onShareReceipt: () => shareTapped = true,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Done'));
    await tester.pump();
    expect(doneTapped, isTrue);

    await tester.tap(find.text('Share Receipt'));
    await tester.pump();
    expect(shareTapped, isTrue);
  });

  testWidgets('Tapping back chevron pops navigation', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const InvoicePaidPage()),
              ),
              child: const Text('Open Page'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Page'));
    await tester.pumpAndSettle();
    expect(find.byType(InvoicePaidPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(InvoicePaidPage), findsNothing);
  });
}
