import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/invoice_preview/presentation/pages/invoice_paid_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/remaining_payment_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onSavePayment,
    VoidCallback? onBack,
  }) {
    return MaterialApp(
      home: RemainingPaymentPage(
        invoiceNumber: 'INV-2026-047',
        clientName: 'Rahul Menon',
        amount: 1150.0,
        paymentMethod: 'Cash',
        paymentDate: '17 Sep 2026',
        notes: 'Final payment',
        previouslyReceived: 1000.0,
        onSavePayment: onSavePayment,
        onBack: onBack,
      ),
    );
  }

  testWidgets('RemainingPaymentPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Record Payment'), findsOneWidget);
    expect(find.text('INV-2026-047 · Rahul Menon'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Hero Section
    expect(find.text('₹1,150'), findsOneWidget);
    expect(find.text('Remaining invoice balance'), findsOneWidget);

    // 3. Form Fields
    expect(find.text('Amount received'), findsOneWidget);
    expect(find.text('₹1,150.00'), findsOneWidget);

    expect(find.text('Payment method'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);

    expect(find.text('Payment date'), findsOneWidget);
    expect(find.text('17 Sep 2026'), findsOneWidget);

    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('Final payment'), findsOneWidget);

    // 4. Financial Balance Rows
    expect(find.text('Previously received'), findsOneWidget);
    expect(find.text('₹1,000.00'), findsOneWidget);

    expect(find.text('Balance after payment'), findsOneWidget);
    expect(find.text('₹0.00'), findsOneWidget);

    // 5. Bottom CTA
    expect(find.text('Save Payment'), findsOneWidget);
  });

  testWidgets('RemainingPaymentPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Record Payment'), findsOneWidget);
    expect(find.text('₹1,150'), findsOneWidget);
    expect(find.text('Save Payment'), findsOneWidget);
  });

  testWidgets('RemainingPaymentPage renders adaptive layout on Desktop (1440 x 900)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Record Payment'), findsOneWidget);
    expect(find.text('₹1,150'), findsOneWidget);
    expect(find.text('Save Payment'), findsOneWidget);
  });

  testWidgets('Tapping Save Payment navigates to InvoicePaidPage by default', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();

    expect(find.byType(InvoicePaidPage), findsOneWidget);
  });

  testWidgets('Invokes custom callback when onSavePayment is provided', (WidgetTester tester) async {
    var saveTapped = false;

    await tester.pumpWidget(buildTestWidget(
      onSavePayment: () => saveTapped = true,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Payment'));
    await tester.pump();

    expect(saveTapped, isTrue);
  });

  testWidgets('Tapping back chevron pops navigation', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RemainingPaymentPage()),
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
    expect(find.byType(RemainingPaymentPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(RemainingPaymentPage), findsNothing);
  });
}
