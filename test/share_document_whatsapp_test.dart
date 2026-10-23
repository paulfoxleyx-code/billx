import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/invoice_preview/data/services/invoice_pdf_service.dart';
import 'package:billx/features/invoice_preview/domain/entities/business_entity.dart';
import 'package:billx/features/invoice_preview/domain/entities/client_address.dart';
import 'package:billx/features/invoice_preview/domain/entities/invoice_detail.dart';
import 'package:billx/features/invoice_preview/domain/entities/invoice_line_item.dart';
import 'package:billx/features/invoice_preview/presentation/pages/download_document_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/share_document_page.dart';
import 'package:billx/features/quick_bill/domain/entities/bill_product_item.dart';
import 'package:billx/features/quick_bill/domain/entities/customer_selection.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_draft.dart';
import 'package:billx/features/quick_bill/presentation/pages/payment_collected_page.dart';
import 'package:billx/features/dashboard/presentation/pages/main_navigation_shell.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(InjectionContainer.init);

  final testInvoice = InvoiceDetail(
    invoiceNumber: 'INV-2026-049',
    issuer: const BusinessEntity(
      name: 'Ananya Stores',
      initials: 'AS',
      gstin: '32ABCDE1234F1Z5',
    ),
    client: ClientAddress(
      clientName: 'Walk-in Customer',
      address: 'Counter POS Sale',
      invoiceDate: DateTime(2026, 9, 17),
    ),
    items: const [
      InvoiceLineItem(
        name: 'Cowpea Beans (Vallipayar Neelan)',
        quantity: 1,
        rate: 24.0,
        amount: 24.0,
      ),
    ],
    subtotal: 24.0,
    discount: 0.0,
    gstPercentage: 0.0,
    gstAmount: 0.0,
    total: 24.0,
    isPaid: true,
    paymentMethod: 'UPI',
    paymentDate: DateTime(2026, 9, 17),
    note: 'Thank you for your business.',
  );

  final testDraft = QuickBillDraft(
    invoiceNumber: 'INV-2026-049',
    date: DateTime(2026, 9, 17),
    customer: const CustomerSelection(
      id: 'walk_in',
      name: 'Walk-in Customer',
      description: '+91 79025 66908',
      isWalkIn: true,
    ),
    products: const [
      BillProductItem(
        id: 'veg_1',
        name: 'Cowpea Beans (Vallipayar Neelan)',
        quantity: 1,
        unitPrice: 24.0,
      ),
    ],
    paymentMethod: PaymentMethodType.upi,
    discount: 0.0,
    gstPercentage: 0.0,
  );

  group('InvoicePdfService Tests', () {
    test('generates genuine PDF in Classic layout', () async {
      final bytes = await InvoicePdfService.generateInvoicePdf(
        invoice: testInvoice,
        layout: 'Classic',
      );
      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(1000));
    });

    test('generates genuine PDF in Compact layout', () async {
      final bytes = await InvoicePdfService.generateInvoicePdf(
        invoice: testInvoice,
        layout: 'Compact',
      );
      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(800));
    });

    test('generates genuine PDF in Modern Branded layout', () async {
      final bytes = await InvoicePdfService.generateInvoicePdf(
        invoice: testInvoice,
        layout: 'Modern Branded',
      );
      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(1000));
    });

    test('generates genuine image bytes in Classic layout', () async {
      final bytes = await InvoicePdfService.generateInvoiceImageBytes(
        invoice: testInvoice,
        layout: 'Classic',
      );
      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(100));
    });

    test('generates genuine image bytes in Compact layout', () async {
      final bytes = await InvoicePdfService.generateInvoiceImageBytes(
        invoice: testInvoice,
        layout: 'Compact',
      );
      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(100));
    });

    test('generates genuine image bytes in Modern Branded layout', () async {
      final bytes = await InvoicePdfService.generateInvoiceImageBytes(
        invoice: testInvoice,
        layout: 'Modern Branded',
      );
      expect(bytes, isNotEmpty);
      expect(bytes.length, greaterThan(100));
    });

    test('normalizes phone number and creates WhatsApp message', () {
      final clean = InvoicePdfService.normalizePhoneNumber('+91 79025 66908');
      expect(clean, '917902566908');

      final msg = InvoicePdfService.buildWhatsAppMessage(
        invoice: testInvoice,
        layout: 'Classic',
      );
      expect(msg, contains('INV-2026-049'));
      expect(msg, contains('Classic'));
    });

    test('downloadInvoicePdf generates and saves genuine PDF file', () async {
      final file = await InvoicePdfService.downloadInvoicePdf(
        invoice: testInvoice,
        layout: 'Classic',
      );
      expect(file, isNotNull);
      expect(await file!.exists(), isTrue);
      expect(await file.length(), greaterThan(100));
    });
  });

  group('ShareDocumentPage WhatsApp Flow Tests', () {
    testWidgets('renders ShareDocumentPage with selected layout and WhatsApp number',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
          ],
          child: MaterialApp(
            home: ShareDocumentPage(
              invoiceNumber: 'INV-2026-049',
              draft: testDraft,
              layout: 'Classic',
              recipientPhoneNumber: '+91 79025 66908',
              recipientEmail: 'paul91810@gmail.com',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Verify Header & Title
      expect(find.text('Share Document'), findsOneWidget);
      expect(find.text('Your document is ready'), findsOneWidget);

      // Verify Selected Layout
      expect(find.text('PDF Layout Format'), findsOneWidget);
      expect(find.text('Classic'), findsAtLeastNWidgets(1));

      // Verify Target WhatsApp Number
      expect(find.text('Target WhatsApp Number'), findsOneWidget);
      expect(find.text('+91 79025 66908'), findsOneWidget);

      // Verify Target Email Address
      expect(find.text('Target Email Address'), findsOneWidget);
      expect(find.text('paul91810@gmail.com'), findsOneWidget);

      // Verify WhatsApp Option row with PDF FORMAT badge
      expect(find.text('WhatsApp'), findsOneWidget);
      expect(find.text('PDF FORMAT'), findsOneWidget);

      // Verify WhatsApp Image Option replaces Text Summary
      expect(find.text('WhatsApp (Invoice Image)'), findsOneWidget);
      expect(find.text('IMAGE FORMAT'), findsOneWidget);
      expect(find.text('WhatsApp Text Summary'), findsNothing);

      // Verify other sharing options
      expect(find.text('Email'), findsOneWidget);
      expect(find.text('More apps'), findsOneWidget);
      expect(find.text('Save to device'), findsOneWidget);

      // Verify Back to document button
      expect(find.text('Back to document'), findsOneWidget);
    });

    testWidgets('DownloadDocumentPage reflects selected layout format',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: DownloadDocumentPage(
            invoiceNumber: 'INV-2026-049',
            layout: 'Modern Branded',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Download Document'), findsOneWidget);
      expect(find.textContaining('Modern Branded'), findsWidgets);
      expect(find.textContaining('INV-2026-049_Modern_Branded.pdf'), findsOneWidget);
      expect(find.text('Download'), findsOneWidget);
      expect(find.text('View document'), findsNothing);
      expect(find.text('Share PDF'), findsNothing);
    });

    testWidgets('allows editing target WhatsApp phone number', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
          ],
          child: const MaterialApp(
            home: ShareDocumentPage(
              invoiceNumber: 'INV-2026-049',
              layout: 'Classic',
              recipientPhoneNumber: '+91 79025 66908',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Tap Edit next to Target WhatsApp Number
      await tester.tap(find.text('Edit'));
      await tester.pumpAndSettle();

      // Dialog opens
      expect(find.text('Recipient WhatsApp Number'), findsOneWidget);

      // Update phone number
      await tester.enterText(find.byType(TextField), '+91 98765 43210');
      await tester.tap(find.text('Update'));
      await tester.pumpAndSettle();

      // Verify updated in UI
      expect(find.text('+91 98765 43210'), findsWidgets);
    });

    testWidgets('allows switching layout format directly in ShareDocumentPage',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
          ],
          child: const MaterialApp(
            home: ShareDocumentPage(
              invoiceNumber: 'INV-2026-049',
              layout: 'Classic',
              recipientPhoneNumber: '+91 79025 66908',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Tap Change next to PDF Layout Format
      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();

      // Bottom sheet appears with options
      expect(find.text('Choose PDF Format'), findsOneWidget);
      expect(find.text('Modern Branded'), findsOneWidget);

      // Select Modern Branded
      await tester.tap(find.text('Modern Branded'));
      await tester.pumpAndSettle();

      // Verified format updated
      expect(find.text('Modern Branded'), findsOneWidget);
    });

    testWidgets('PaymentCollectedPage Share Invoice button navigates to ShareDocumentPage with selected layout',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
          ],
          child: MaterialApp(
            home: PaymentCollectedPage(
              draft: testDraft,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Verify PaymentCollectedPage is rendered
      expect(find.text('INV-2026-049'), findsOneWidget);
      expect(find.text('Share Invoice'), findsOneWidget);

      // Scroll until Share Invoice is visible and tap
      await tester.scrollUntilVisible(
        find.text('Share Invoice'),
        200.0,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.tap(find.text('Share Invoice'));
      await tester.pumpAndSettle();

      // Verify ShareDocumentPage is opened with draft layout and +91 79025 66908
      expect(find.byType(ShareDocumentPage), findsOneWidget);
      expect(find.text('+91 79025 66908'), findsWidgets);
    });

    testWidgets('PaymentCollectedPage Done / New Bill button redirects directly to Add Products (Create Bill tab)',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider(create: (_) => InjectionContainer.createDashboardBloc()),
            BlocProvider(create: (_) => InjectionContainer.createBillingBloc()),
            BlocProvider(create: (_) => InjectionContainer.createQuickBillBloc()),
            BlocProvider(create: (_) => InjectionContainer.createInvoicePreviewBloc()),
            BlocProvider(create: (_) => InjectionContainer.createProductsBloc()),
            BlocProvider(create: (_) => InjectionContainer.createPartiesBloc()),
            BlocProvider(create: (_) => InjectionContainer.createAccountBloc()),
          ],
          child: MaterialApp(
            home: PaymentCollectedPage(
              draft: testDraft,
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Verify Done / New Bill button is present
      expect(find.text('Done / New Bill'), findsOneWidget);

      await tester.tap(find.text('Done / New Bill'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Verify MainNavigationShell is mounted and displays Add Products page
      expect(find.byType(MainNavigationShell), findsOneWidget);
    });

    testWidgets('allows editing target email address in ShareDocumentPage',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<AccountBloc>(
              create: (_) => InjectionContainer.createAccountBloc(),
            ),
          ],
          child: const MaterialApp(
            home: ShareDocumentPage(
              invoiceNumber: 'INV-2026-049',
              layout: 'Classic',
              recipientPhoneNumber: '+91 79025 66908',
              recipientEmail: 'paul91810@gmail.com',
            ),
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Verify initial email is displayed
      expect(find.text('Target Email Address'), findsOneWidget);
      expect(find.text('paul91810@gmail.com'), findsOneWidget);

      // Tap Edit Email
      await tester.tap(find.text('Edit Email'));
      await tester.pumpAndSettle();

      // Dialog opens
      expect(find.text('Recipient Email Address'), findsOneWidget);

      // Update email address
      await tester.enterText(find.byType(TextField), 'updated_user@example.com');
      await tester.tap(find.text('Update Email'));
      await tester.pumpAndSettle();

      // Verify updated in UI
      expect(find.text('updated_user@example.com'), findsWidgets);
    });

    testWidgets('DownloadDocumentPage has Download button and handles download click',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        const MaterialApp(
          home: DownloadDocumentPage(
            invoiceNumber: 'INV-2026-049',
            layout: 'Classic',
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Verify Download button exists
      final downloadBtn = find.text('Download');
      expect(downloadBtn, findsOneWidget);

      // Tap Download within runAsync so async File I/O completes
      await tester.runAsync(() async {
        await tester.tap(downloadBtn);
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      // Verify SnackBar shown after download
      expect(find.byType(SnackBar), findsOneWidget);
    });
  });

  group('Email Generation Tests', () {
    test('buildEmailBody includes invoice details and formatted amounts', () {
      final emailBody = InvoicePdfService.buildEmailBody(
        invoice: testInvoice,
        layout: 'Classic',
      );

      expect(emailBody, contains('INV-2026-049'));
      expect(emailBody, contains('Classic'));
      expect(emailBody, contains('Cowpea Beans'));
      expect(emailBody, contains('Rs. 24.00'));
      expect(emailBody, contains('Walk-in Customer'));
      expect(emailBody, contains('Ananya Stores'));
    });
  });
}
