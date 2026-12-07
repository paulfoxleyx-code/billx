import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/services/thermal_printer_service.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/invoice_preview/presentation/bloc/invoice_preview_bloc.dart';
import 'package:billx/features/invoice_preview/presentation/pages/invoice_preview_page.dart';
import 'package:billx/features/quick_bill/domain/entities/bill_product_item.dart';
import 'package:billx/features/quick_bill/domain/entities/customer_selection.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_draft.dart';
import 'package:billx/features/quick_bill/presentation/pages/payment_collected_page.dart';

void main() {
  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    InjectionContainer.init();
    ThermalPrinterService.instance.stopAutoReconnectWatcher();
  });

  tearDown(() {
    ThermalPrinterService.instance.stopAutoReconnectWatcher();
  });

  final testDraft = QuickBillDraft(
    invoiceNumber: 'INV-2026-049',
    date: DateTime(2026, 9, 28, 15, 30),
    customer: const CustomerSelection(
      id: 'walkin',
      name: 'Walk-in Customer',
      description: 'Counter customer',
    ),
    paymentMethod: PaymentMethodType.cash,
    products: const [
      BillProductItem(
        id: 'prod_1',
        name: 'Daawat Basmati Rice',
        quantity: 2,
        unitPrice: 140.0,
      ),
      BillProductItem(
        id: 'prod_2',
        name: 'Amul Taaza Milk',
        quantity: 1,
        unitPrice: 72.0,
      ),
    ],
  );

  Widget buildTestWidget({
    required BillingType billingType,
    VoidCallback? onDone,
    VoidCallback? onBack,
    InvoicePreviewBloc? invoicePreviewBloc,
    AccountBloc? accountBloc,
  }) {
    Widget page = PaymentCollectedPage(
      draft: testDraft,
      billingType: billingType,
      onDone: onDone,
      onBack: onBack,
    );

    if (invoicePreviewBloc != null) {
      page = BlocProvider<InvoicePreviewBloc>.value(
        value: invoicePreviewBloc,
        child: page,
      );
    }
    if (accountBloc != null) {
      page = BlocProvider<AccountBloc>.value(
        value: accountBloc,
        child: page,
      );
    }

    return MaterialApp(home: page);
  }

  testWidgets('PaymentCollectedPage renders header, hero amount, and bill details',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      buildTestWidget(billingType: BillingType.both),
    );
    await tester.pumpAndSettle();

    expect(find.text('Payment Collected'), findsOneWidget);
    expect(find.textContaining('INV-2026-049'), findsAtLeastNWidgets(1));
    expect(find.text('Payment Received'), findsOneWidget);
    expect(find.text('₹${testDraft.grandTotal.toStringAsFixed(2)}'), findsOneWidget);
    expect(find.text('Paid via CASH'), findsOneWidget);
    expect(find.text('Walk-in Customer'), findsOneWidget);
    expect(find.text('Done / New Bill'), findsOneWidget);
  });

  testWidgets('When BillingType is both, displays BOTH Standard Invoice and Thermal Printing',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      buildTestWidget(billingType: BillingType.both),
    );
    await tester.pumpAndSettle();

    // Verify Both options are displayed
    expect(find.text('Standard Invoice'), findsOneWidget);
    expect(find.text('Thermal Printing'), findsOneWidget);
    expect(find.text('View Invoice'), findsOneWidget);
    expect(find.text('Share Invoice'), findsOneWidget);
    expect(find.text('Print Thermal Receipt'), findsOneWidget);
  });

  testWidgets('When BillingType is invoice only, displays ONLY Standard Invoice option',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      buildTestWidget(billingType: BillingType.invoice),
    );
    await tester.pumpAndSettle();

    // Standard Invoice is present
    expect(find.text('Standard Invoice'), findsOneWidget);
    expect(find.text('View Invoice'), findsOneWidget);
    expect(find.text('Share Invoice'), findsOneWidget);

    // Thermal Printing is hidden
    expect(find.text('Thermal Printing'), findsNothing);
    expect(find.text('Print Thermal Receipt'), findsNothing);
    expect(find.textContaining('Thermal printing option is hidden'), findsOneWidget);
  });

  testWidgets('When BillingType is thermal only, displays ONLY Thermal Printing option',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      buildTestWidget(billingType: BillingType.thermal),
    );
    await tester.pumpAndSettle();

    // Thermal Printing is present
    expect(find.text('Thermal Printing'), findsOneWidget);
    expect(find.text('Print Thermal Receipt'), findsOneWidget);

    // Standard Invoice is hidden
    expect(find.text('Standard Invoice'), findsNothing);
    expect(find.text('View Invoice'), findsNothing);
    expect(find.text('Share Invoice'), findsNothing);
    expect(find.textContaining('Standard A4 invoice option is hidden'), findsOneWidget);
  });

  testWidgets(
      'Tapping Print Thermal Receipt opens printer readiness sheet and allows previewing receipt',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      buildTestWidget(billingType: BillingType.thermal),
    );
    await tester.pumpAndSettle();

    final printButton = find.text('Print Thermal Receipt');
    await tester.ensureVisible(printButton);
    await tester.tap(printButton);
    await tester.pumpAndSettle();

    expect(find.text('Connect Thermal Printer'), findsOneWidget);
    final previewBtn = find.text('Preview Receipt');
    expect(previewBtn, findsOneWidget);

    await tester.tap(previewBtn);
    await tester.pumpAndSettle();

    expect(find.text('Thermal Receipt Preview'), findsOneWidget);
    expect(find.text('YOUR STORE'), findsOneWidget);
    expect(find.text('TAX INVOICE'), findsOneWidget);
    expect(find.text('Simulate Print (Test)'), findsOneWidget);
  });

  testWidgets('PaymentCollectedPage shows default invoice layout badge and allows changing layout',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      buildTestWidget(billingType: BillingType.invoice),
    );
    await tester.pumpAndSettle();

    // Verify layout badge shows Classic
    expect(find.textContaining('Invoice Layout:'), findsOneWidget);
    expect(find.text('Change Layout'), findsOneWidget);

    // Tap Change Layout
    final changeLayoutBtn = find.text('Change Layout');
    await tester.ensureVisible(changeLayoutBtn);
    await tester.tap(changeLayoutBtn);
    await tester.pumpAndSettle();

    // Verify modal bottom sheet opens with all 3 templates
    expect(find.text('Change Invoice Layout'), findsOneWidget);
    expect(find.text('Classic (Recommended)'), findsOneWidget);
    expect(find.text('Compact'), findsOneWidget);
    expect(find.text('Modern Branded'), findsOneWidget);

    // Tap Modern Branded
    await tester.tap(find.text('Modern Branded'));
    await tester.pumpAndSettle();

    // Bottom sheet is dismissed and snackbar confirms
    expect(find.text('Change Invoice Layout'), findsNothing);
    expect(find.text('Invoice layout changed to "Modern Branded"!'), findsOneWidget);
  });

  testWidgets('Tapping View Invoice opens InvoicePreviewPage with the user selected format',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    final invoiceBloc = InjectionContainer.createInvoicePreviewBloc();
    final accountBloc = InjectionContainer.createAccountBloc();

    await tester.pumpWidget(
      buildTestWidget(
        billingType: BillingType.invoice,
        invoicePreviewBloc: invoiceBloc,
        accountBloc: accountBloc,
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    final viewInvoiceBtn = find.text('View Invoice');
    await tester.ensureVisible(viewInvoiceBtn);
    await tester.tap(viewInvoiceBtn);
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    // Verify InvoicePreviewPage is opened with active template banner
    expect(find.byType(InvoicePreviewPage), findsOneWidget);
    expect(find.text('Invoice Preview'), findsOneWidget);
    expect(find.text('INVOICE TEMPLATE'), findsOneWidget);
    expect(find.text('Classic'), findsAtLeastNWidgets(1));
    expect(find.text('Change Format'), findsOneWidget);
  });
}
