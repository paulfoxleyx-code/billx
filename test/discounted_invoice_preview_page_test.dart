import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/invoice_preview/presentation/pages/discounted_invoice_preview_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/download_document_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/share_document_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onDownloadPdf,
    VoidCallback? onShare,
  }) {
    return MaterialApp(
      home: DiscountedInvoicePreviewPage(
        invoiceNumber: 'INV-2026-049',
        customerName: 'Kavya Traders',
        storeName: 'Ananya Stores',
        gstin: '32ABCDE1234F1Z5',
        items: const [
          DiscountedInvoiceLineItem(
            title: 'A4 Copier Paper',
            subtitle: '5 packs × ₹400',
            amount: 2000.0,
          ),
          DiscountedInvoiceLineItem(
            title: 'Ballpoint Pens',
            subtitle: '10 boxes × ₹100',
            amount: 1000.0,
          ),
        ],
        subtotal: 3000.0,
        discountPercentage: 10.0,
        gstPercentage: 18.0,
        dueDate: '24 Sep 2026',
        upiId: 'ananyastores@upi',
        onDownloadPdf: onDownloadPdf,
        onShare: onShare,
      ),
    );
  }

  testWidgets('DiscountedInvoicePreviewPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Invoice Preview'), findsOneWidget);
    expect(find.text('INV-2026-049 · Kavya Traders'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Store details
    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('GSTIN: 32ABCDE1234F1Z5'), findsOneWidget);

    // 3. Client section
    expect(find.text('Bill to · Kavya Traders'), findsOneWidget);

    // 4. Line items
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('5 packs × ₹400'), findsOneWidget);
    expect(find.text('₹2,000'), findsOneWidget);

    expect(find.text('Ballpoint Pens'), findsOneWidget);
    expect(find.text('10 boxes × ₹100'), findsOneWidget);
    expect(find.text('₹1,000'), findsOneWidget);

    // 5. Financial / Tax breakdown
    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('₹3,000.00'), findsOneWidget);
    expect(find.text('Discount · 10%'), findsOneWidget);
    expect(find.text('– ₹300.00'), findsOneWidget);
    expect(find.text('GST · 18%'), findsOneWidget);
    expect(find.text('₹486.00'), findsOneWidget);

    // 6. Hero Total & Status
    expect(find.text('₹3,186'), findsOneWidget);
    expect(find.text('Total payable'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);

    // 7. Payment Callout Info
    expect(find.text('Due on 24 Sep 2026'), findsOneWidget);
    expect(find.text('UPI: ananyastores@upi'), findsOneWidget);
    expect(find.text('Please mention INV-2026-049.'), findsOneWidget);

    // 8. Bottom docked actions
    expect(find.text('Download PDF'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });

  testWidgets('DiscountedInvoicePreviewPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Invoice Preview'), findsOneWidget);
    expect(find.text('INV-2026-049 · Kavya Traders'), findsOneWidget);
    expect(find.text('Bill to · Kavya Traders'), findsOneWidget);
    expect(find.text('₹3,186'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
    expect(find.text('Download PDF'), findsOneWidget);
    expect(find.text('Share'), findsOneWidget);
  });

  testWidgets('DiscountedInvoicePreviewPage renders adaptive layout on Desktop (1440 x 900)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Invoice Preview'), findsOneWidget);
    expect(find.text('INV-2026-049 · Kavya Traders'), findsOneWidget);
    expect(find.text('Bill to · Kavya Traders'), findsOneWidget);
    expect(find.text('₹3,186'), findsOneWidget);
    expect(find.text('Pending'), findsOneWidget);
  });

  testWidgets('Tapping Download PDF navigates to DownloadDocumentPage', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Download PDF'));
    await tester.pumpAndSettle();

    expect(find.byType(DownloadDocumentPage), findsOneWidget);
  });

  testWidgets('Tapping Share navigates to ShareDocumentPage', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();

    expect(find.byType(ShareDocumentPage), findsOneWidget);
  });

  testWidgets('Invokes custom callbacks when provided for Download PDF and Share', (WidgetTester tester) async {
    var downloadTapped = false;
    var shareTapped = false;

    await tester.pumpWidget(buildTestWidget(
      onDownloadPdf: () => downloadTapped = true,
      onShare: () => shareTapped = true,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Download PDF'));
    await tester.pump();
    expect(downloadTapped, isTrue);

    await tester.tap(find.text('Share'));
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
                MaterialPageRoute(builder: (_) => const DiscountedInvoicePreviewPage()),
              ),
              child: const Text('Open Preview'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Preview'));
    await tester.pumpAndSettle();
    expect(find.byType(DiscountedInvoicePreviewPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(DiscountedInvoicePreviewPage), findsNothing);
  });
}
