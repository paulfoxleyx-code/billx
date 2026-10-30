import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/invoice_preview/presentation/pages/settled_payment_received_page.dart';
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
      home: SettledPaymentReceivedPage(
        invoiceNumber: 'INV-2026-043',
        clientName: 'City Mart',
        amount: 8400.0,
        paymentMethod: 'Bank transfer',
        paymentDate: '17 Sep 2026',
        invoiceTotal: 8400.0,
        balanceDue: 0.0,
        onDone: onDone,
        onShareReceipt: onShareReceipt,
        onBack: onBack,
      ),
    );
  }

  testWidgets('SettledPaymentReceivedPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Payment Received'), findsOneWidget);
    expect(find.text('INV-2026-043 · Fully paid'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Hero Section
    expect(find.text('₹8,400'), findsOneWidget);
    expect(find.text('Payment received'), findsOneWidget);

    // 3. Status Badge
    expect(find.text('Paid'), findsOneWidget);

    // 4. Client Section
    expect(find.text('City Mart'), findsOneWidget);

    // 5. Details Section
    expect(find.text('Payment method'), findsOneWidget);
    expect(find.text('Bank transfer'), findsOneWidget);

    expect(find.text('Payment date'), findsOneWidget);
    expect(find.text('17 Sep 2026'), findsOneWidget);

    expect(find.text('Invoice total'), findsOneWidget);
    expect(find.text('₹8,400.00'), findsOneWidget);

    expect(find.text('Balance due'), findsOneWidget);
    expect(find.text('₹0.00'), findsOneWidget);

    // 6. Settlement Notice
    expect(
      find.text('The invoice is settled and no longer overdue.'),
      findsOneWidget,
    );

    // 7. Bottom Actions
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Share Receipt'), findsOneWidget);
  });

  testWidgets('SettledPaymentReceivedPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Payment Received'), findsOneWidget);
    expect(find.text('INV-2026-043 · Fully paid'), findsOneWidget);
    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
    expect(find.text('Share Receipt'), findsOneWidget);
  });

  testWidgets('SettledPaymentReceivedPage renders adaptive layout on Desktop (1440 x 900)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Payment Received'), findsOneWidget);
    expect(find.text('INV-2026-043 · Fully paid'), findsOneWidget);
    expect(find.text('City Mart'), findsOneWidget);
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
                MaterialPageRoute(builder: (_) => const SettledPaymentReceivedPage()),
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
    expect(find.byType(SettledPaymentReceivedPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(SettledPaymentReceivedPage), findsNothing);
  });
}
