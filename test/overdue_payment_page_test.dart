import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/invoice_preview/presentation/pages/overdue_payment_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/settled_payment_received_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onSavePayment,
    VoidCallback? onBack,
  }) {
    return MaterialApp(
      home: OverduePaymentPage(
        invoiceNumber: 'INV-2026-043',
        clientName: 'City Mart',
        amount: 8400.0,
        paymentDate: '17 Sep 2026',
        paymentMethod: 'Bank transfer',
        onSavePayment: onSavePayment,
        onBack: onBack,
      ),
    );
  }

  testWidgets('OverduePaymentPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Overdue Payment'), findsOneWidget);
    expect(find.text('INV-2026-043 · City Mart'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Hero Section
    expect(find.text('₹8,400'), findsOneWidget);
    expect(find.text('Outstanding balance'), findsOneWidget);

    // 3. Form Fields
    expect(find.text('Amount received'), findsOneWidget);
    expect(find.text('₹8,400.00'), findsOneWidget);

    expect(find.text('Payment method'), findsOneWidget);
    expect(find.text('Bank transfer'), findsOneWidget);

    expect(find.text('Payment date'), findsOneWidget);
    expect(find.text('17 Sep 2026'), findsOneWidget);

    expect(find.text('Reference number'), findsOneWidget);
    expect(find.text('Enter transaction reference'), findsOneWidget);

    // 4. Balance Row
    expect(find.text('Balance after payment'), findsOneWidget);
    expect(find.text('₹0.00'), findsOneWidget);

    // 5. Notice Card
    expect(
      find.text('Record this payment only after confirming receipt.'),
      findsOneWidget,
    );

    // 6. Bottom CTA
    expect(find.text('Save Payment'), findsOneWidget);
  });

  testWidgets('OverduePaymentPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Overdue Payment'), findsOneWidget);
    expect(find.text('₹8,400'), findsOneWidget);
    expect(find.text('Save Payment'), findsOneWidget);
  });

  testWidgets('OverduePaymentPage renders adaptive layout on Desktop (1440 x 900)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Overdue Payment'), findsOneWidget);
    expect(find.text('₹8,400'), findsOneWidget);
    expect(find.text('Save Payment'), findsOneWidget);
  });

  testWidgets('Tapping Save Payment navigates to SettledPaymentReceivedPage by default', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();

    expect(find.byType(SettledPaymentReceivedPage), findsOneWidget);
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
                MaterialPageRoute(builder: (_) => const OverduePaymentPage()),
              ),
              child: const Text('Open Payment'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Payment'));
    await tester.pumpAndSettle();
    expect(find.byType(OverduePaymentPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(OverduePaymentPage), findsNothing);
  });
}
