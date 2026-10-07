import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/invoice_preview/presentation/bloc/invoice_preview_bloc.dart';
import 'package:billx/features/invoice_preview/presentation/pages/invoice_details_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  testWidgets('InvoiceDetailsPage renders the reference design on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<InvoicePreviewBloc>(
        create: (_) => InjectionContainer.createInvoicePreviewBloc('INV-2026-047'),
        child: const MaterialApp(
          home: InvoiceDetailsPage(invoiceNumber: 'INV-2026-047'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Invoice Details'), findsOneWidget);
    expect(find.text('INV-2026-047 · Rahul Menon'), findsOneWidget);
    expect(find.text('₹2,150'), findsNWidgets(3));
    expect(find.text('Balance due'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Invoice total'), findsOneWidget);
    expect(find.text('₹2,150'), findsNWidgets(3));
    expect(find.text('Received'), findsOneWidget);
    expect(find.text('₹0.00'), findsOneWidget);
    expect(find.text('Invoice date'), findsOneWidget);
    expect(find.text('17 Sep 2026'), findsOneWidget);
    expect(find.text('Due date'), findsOneWidget);
    expect(find.text('24 Sep 2026'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('+91 98470 12345'), findsOneWidget);
    expect(find.text('Invoice items'), findsOneWidget);
    expect(find.text('Hardbound Notebook'), findsOneWidget);
    expect(find.text('25 pieces × ₹86 · Tax included'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('Invoice created'), findsOneWidget);
    expect(find.text('17 Sep • 10:18 AM'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Record Payment'), findsOneWidget);
  });

  testWidgets('InvoiceDetailsPage keeps the reference pending layout as a second screen', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<InvoicePreviewBloc>(
        create: (_) => InjectionContainer.createInvoicePreviewBloc('INV-2026-047'),
        child: const MaterialApp(
          home: InvoiceDetailsPage(invoiceNumber: 'INV-2026-047'),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Invoice Details'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('₹2,150'), findsNWidgets(3));
    expect(find.text('Record Payment'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Record Payment'), 20, scrollable: find.byType(Scrollable));
    await tester.tap(find.text('Record Payment'));
    await tester.pumpAndSettle();

    expect(find.text('Record Payment'), findsOneWidget);
    expect(find.text('Outstanding balance'), findsOneWidget);
    expect(find.text('Amount received'), findsOneWidget);
    expect(find.text('₹1,000.00'), findsNWidgets(2));
    expect(find.text('Payment method'), findsOneWidget);
    expect(find.text('UPI'), findsNWidgets(2));
    expect(find.text('Payment date'), findsOneWidget);
    expect(find.text('17 Sep 2026'), findsNWidgets(2));
    expect(find.text('Reference number'), findsOneWidget);
    expect(find.text('UPI-170926-1047 (optional)'), findsNWidgets(2));
    expect(find.text('Notes'), findsOneWidget);
    expect(find.text('First instalment'), findsNWidgets(2));
    expect(find.text('Balance after payment'), findsOneWidget);
    expect(find.text('₹1,150.00'), findsOneWidget);
    expect(find.text('Save Payment'), findsOneWidget);

    await tester.tap(find.text('Save Payment'));
    await tester.pumpAndSettle();

    expect(find.text('Payment Received'), findsOneWidget);
    expect(find.text('Payment recorded successfully'), findsOneWidget);
    expect(find.text('Received'), findsOneWidget);
    expect(find.text('₹1,000'), findsOneWidget);
    expect(find.text('Payment saved'), findsOneWidget);
    expect(find.text('Receipt details'), findsOneWidget);
    expect(find.text('Received to date'), findsOneWidget);
    expect(find.text('Still due'), findsOneWidget);
    expect(find.text('The invoice remains open until the remaining balance is received.'), findsOneWidget);
    expect(find.text('View Invoice'), findsOneWidget);
    expect(find.text('Share Receipt'), findsOneWidget);

    await tester.tap(find.text('View Invoice'));
    await tester.pumpAndSettle();

    expect(find.text('INV-2026-047 · Updated balance'), findsOneWidget);
    expect(find.text('₹1,150'), findsOneWidget);
    expect(find.text('Part paid'), findsOneWidget);
    expect(find.text('Payment history'), findsOneWidget);
    expect(find.text('UPI payment'), findsOneWidget);
    expect(find.text('17 Sep 2026 · Receipt RCP-047'), findsOneWidget);
    expect(find.text('Send reminder'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Send reminder'), 20, scrollable: find.byType(Scrollable));
    await tester.tap(find.text('Send reminder'));
    await tester.pumpAndSettle();

    expect(find.text('Send Reminder'), findsOneWidget);
    expect(find.text('Review before sharing'), findsOneWidget);
    expect(find.text('Payment due · 24 Sep 2026'), findsOneWidget);
    expect(find.text('Message preview'), findsOneWidget);
    expect(find.text('Attach invoice PDF'), findsOneWidget);
    expect(find.text('Share using'), findsOneWidget);
    expect(find.text('Share Reminder'), findsOneWidget);

    await tester.tap(find.text('Share Reminder'));
    await tester.pumpAndSettle();

    expect(find.text('Share Document'), findsOneWidget);
    expect(find.text('Choose how to share'), findsOneWidget);
    expect(find.text('Your document is ready'), findsOneWidget);
    expect(find.text('WhatsApp'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('More apps'), findsOneWidget);
    expect(find.text('Save to device'), findsOneWidget);
    expect(find.text('Back to document'), findsOneWidget);

    await tester.ensureVisible(find.text('Save to device'));
    await tester.tap(find.text('Save to device'));
    await tester.pumpAndSettle();

    expect(find.text('Download Document'), findsOneWidget);
    expect(find.text('PDF is ready'), findsOneWidget);
    expect(find.textContaining('Your document has been generated'), findsOneWidget);
    expect(find.textContaining('Layout Preview'), findsOneWidget);
    expect(find.textContaining('.pdf'), findsWidgets);
    expect(find.text('View document'), findsNothing);
    expect(find.text('Share PDF'), findsNothing);
    expect(find.text('Download'), findsOneWidget);
  });
}
