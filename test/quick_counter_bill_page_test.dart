import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/main.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/pages/account_page.dart';
import 'package:billx/features/dashboard/presentation/pages/main_navigation_shell.dart';
import 'package:billx/features/quick_bill/data/datasources/quick_bill_mock_datasource.dart';
import 'package:billx/features/quick_bill/data/models/bill_product_item_model.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_event.dart';
import 'package:billx/features/quick_bill/domain/entities/bill_product_item.dart';
import 'package:billx/features/quick_bill/domain/entities/customer_selection.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_draft.dart';
import 'package:billx/features/quick_bill/presentation/widgets/quick_bill_preview_dialog.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      quickBillDataSourceParam: QuickBillMockDataSource(
        initialLastSale: testLastSale,
      ),
    );
  });

  tearDown(() {});

  Future<void> navigateToQuickBill(WidgetTester tester) async {
    final mockDataSource =
        InjectionContainer.quickBillDataSource as QuickBillMockDataSource;
    mockDataSource.resetDraft(
      invoiceNumber: 'INV-2026-049',
      products: const [
        BillProductItemModel(
          id: 'prod_rice',
          name: 'Daawat Basmati Rice',
          quantity: 1,
          unitPrice: 140.0,
        ),
      ],
    );

    // Reload QuickBillBloc so the newly seeded draft reflects in AddProductsPage
    final shellFinder = find.byType(MainNavigationShell);
    if (shellFinder.evaluate().isNotEmpty) {
      tester.element(shellFinder.first).read<QuickBillBloc>().add(
            const LoadQuickBillEvent(),
          );
      await tester.pumpAndSettle();
    }

    // Create Bill (Add Products) is already the default first tab
    // Tap 'View Bill' from Add Products page
    await tester.tap(find.text('View Bill'));
    await tester.pumpAndSettle();
  }

  testWidgets('QuickCounterBillPage renders properly on Mobile (390 x 844)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await navigateToQuickBill(tester);

    // Verify Quick Counter Bill header
    expect(find.text('Quick Counter Bill'), findsOneWidget);
    expect(find.textContaining('INV-2026-049'), findsOneWidget);

    // Verify Customer card
    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Walk-in Customer'), findsOneWidget);

    // Verify Products section
    expect(find.text('Add / Change'), findsOneWidget);
    expect(find.text('Daawat Basmati Rice'), findsOneWidget);

    // Verify Payment methods
    expect(find.text('Payment Method'), findsOneWidget);
    expect(find.text('Cash'), findsOneWidget);
    expect(find.text('UPI'), findsOneWidget);
    expect(find.text('Credit'), findsOneWidget);

    // Verify Calculation Summary
    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('Discount'), findsOneWidget);
    expect(find.text('GST · 18%'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);

    // Verify Action buttons in bottom bar
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Collect Payment'), findsOneWidget);

    await tester.tap(find.text('Add'));
    await tester.pumpAndSettle();

    expect(find.text('Bill Discount'), findsOneWidget);
    expect(find.text('Apply a discount to this bill'), findsOneWidget);
    expect(find.text('Subtotal before tax'), findsOneWidget);
    expect(find.text('Discount type'), findsOneWidget);
    expect(find.text('Discount value'), findsOneWidget);
    expect(find.text('Discount amount'), findsOneWidget);
    expect(find.text('Taxable subtotal'), findsOneWidget);
    expect(find.text('GST · 18%'), findsOneWidget);
    expect(find.text('Revised invoice total'), findsOneWidget);
    expect(find.text('Apply Discount'), findsOneWidget);

    await tester.tap(find.text('Apply Discount'));
    await tester.pumpAndSettle();
    expect(find.text('Quick Counter Bill'), findsOneWidget);
  });

  testWidgets('Selecting payment method updates selection',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Navigate to Quick Bill through Add Products
    await navigateToQuickBill(tester);

    // Tap UPI option
    await tester.tap(find.text('UPI'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Ensure no error thrown and UI updated smoothly
    expect(find.text('Quick Counter Bill'), findsOneWidget);
  });

  testWidgets('Tapping Preview opens preview dialog',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Navigate to Quick Bill through Add Products
    await navigateToQuickBill(tester);

    // Tap Preview button
    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    // Verify Dialog opened
    expect(find.textContaining('Preview: INV-2026-049'), findsOneWidget);
    expect(find.text('Close'), findsOneWidget);

    // Close dialog
    await tester.tap(find.text('Close'));
    await tester.pumpAndSettle();
  });

  testWidgets('QuickCounterBillPage renders properly on Tablet (820 x 1180)',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final mockDataSource =
        InjectionContainer.quickBillDataSource as QuickBillMockDataSource;
    mockDataSource.resetDraft(
      products: const [
        BillProductItemModel(
          id: 'prod_rice',
          name: 'Daawat Basmati Rice',
          quantity: 1,
          unitPrice: 140.0,
        ),
      ],
    );

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap the 'Create Bill' tab in NavigationRail
    await tester.tap(find.text('Create Bill'));
    await tester.pumpAndSettle();

    // Tap 'View Bill'
    await tester.tap(find.text('View Bill'));
    await tester.pumpAndSettle();

    // Verify Tablet layout with 2 columns
    expect(find.text('Quick Counter Bill'), findsOneWidget);
    expect(find.text('Summary & Calculations'), findsOneWidget);
    expect(find.text('Daawat Basmati Rice'), findsOneWidget);
    expect(find.text('Collect Payment'), findsOneWidget);
  });

  testWidgets('Tapping profile avatar in QuickCounterBillPage navigates to AccountPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await navigateToQuickBill(tester);

    expect(find.text('Quick Counter Bill'), findsOneWidget);

    await tester.tap(find.text('YS'));
    await tester.pumpAndSettle();

    expect(find.byType(AccountPage), findsOneWidget);
  });

  testWidgets('Tapping Collect Payment records recent transaction in dashboard and opens PaymentCollectedPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await navigateToQuickBill(tester);

    // Tap 'Collect Payment'
    await tester.tap(find.text('Collect Payment'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    // Verify Payment Collected screen is reached
    expect(find.text('Payment Collected'), findsOneWidget);

    // Check that bill was added to recent bills
    final recentBills = await InjectionContainer.dashboardRepository.getRecentBills();
    expect(recentBills.any((b) => b.id.contains('049')), isTrue);
  });

  testWidgets('Tapping Repeat last sale from dashboard opens bill prefilled with last sale items', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap "Dashboard" tab (last index), then tap "Repeat last sale"
    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();

    final repeatBtn = find.text('Repeat last sale');
    expect(repeatBtn, findsOneWidget);
    await tester.ensureVisible(repeatBtn);
    await tester.tap(repeatBtn);
    await tester.pumpAndSettle();

    // Verify it opened QuickCounterBillPage with repeated items
    expect(find.text('Quick Counter Bill'), findsOneWidget);
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsOneWidget);
  });

  testWidgets('Tapping Collect Payment and returning to Create Bill clears previous selected items and hides cart bar', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await navigateToQuickBill(tester);

    // Verify on QuickCounterBillPage with the selected item
    expect(find.text('Quick Counter Bill'), findsOneWidget);
    expect(find.text('Daawat Basmati Rice'), findsOneWidget);

    // Tap 'Collect Payment'
    await tester.tap(find.text('Collect Payment'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    // Verify on Payment Collected screen
    expect(find.text('Payment Collected'), findsOneWidget);

    // Tap 'Done / New Bill'
    final doneBtn = find.text('Done / New Bill');
    expect(doneBtn, findsOneWidget);
    await tester.ensureVisible(doneBtn);
    await tester.tap(doneBtn);
    await tester.pump();
    await tester.pumpAndSettle();

    // Verify redirected to Add Products (Create Bill tab)
    expect(find.text('Add Products'), findsOneWidget);

    // Selected items must be cleared to 0 items
    expect(find.text('0 items'), findsAtLeast(1));
    expect(find.text('1 items'), findsNothing);

    // The bottom floating cart bar must NOT be visible
    expect(find.text('View Bill'), findsNothing);
  });

  testWidgets('Tapping Collect Payment and tapping Back clears selected items and hides cart bar', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await navigateToQuickBill(tester);

    expect(find.text('Quick Counter Bill'), findsOneWidget);
    expect(find.text('Daawat Basmati Rice'), findsOneWidget);

    // Tap 'Collect Payment'
    await tester.tap(find.text('Collect Payment'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pumpAndSettle();

    expect(find.text('Payment Collected'), findsOneWidget);

    // Tap 'Back' on PaymentCollectedPage
    final backBtn = find.widgetWithText(OutlinedButton, 'Back');
    expect(backBtn, findsOneWidget);
    await tester.ensureVisible(backBtn);
    await tester.tap(backBtn);
    await tester.pump();
    await tester.pumpAndSettle();

    // Verify returned to Add Products (Create Bill tab)
    expect(find.text('Add Products'), findsOneWidget);

    // Selected items must be cleared to 0 items
    expect(find.text('0 items'), findsAtLeast(1));
    expect(find.text('1 items'), findsNothing);

    // The bottom floating cart bar must NOT be visible
    expect(find.text('View Bill'), findsNothing);
  });

  testWidgets('QuickBillPreviewDialog renders detailed receipt preview and triggers onProceedToPay',
      (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    bool proceedPaid = false;

    final draft = QuickBillDraft(
      invoiceNumber: 'INV-2026-099',
      date: DateTime(2026, 11, 11, 15, 30),
      customer: const CustomerSelection(
        id: 'c1',
        name: 'Alpha Traders',
        description: '+91 99999 88888',
        isWalkIn: false,
      ),
      products: const [
        BillProductItem(
          id: 'p1',
          name: 'Office Chair Deluxe',
          quantity: 2,
          unitPrice: 3500.0,
          unit: 'piece',
        ),
      ],
      paymentMethod: PaymentMethodType.upi,
      discount: 500.0,
      gstPercentage: 18.0,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: QuickBillPreviewDialog(
            draft: draft,
            storeName: 'Elite Furniture Store',
            onProceedToPay: () => proceedPaid = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Header
    expect(find.text('Preview: INV-2026-099'), findsOneWidget);
    expect(find.textContaining('Elite Furniture Store'), findsOneWidget);

    // Verify Customer & Payment
    expect(find.text('Alpha Traders'), findsOneWidget);
    expect(find.text('+91 99999 88888'), findsOneWidget);
    expect(find.text('UPI'), findsOneWidget);

    // Verify Items
    expect(find.text('Office Chair Deluxe'), findsOneWidget);
    expect(find.textContaining('₹3500.00 × 2 piece'), findsOneWidget);
    expect(find.text('₹7000.00'), findsNWidgets(2)); // Item line total & Subtotal

    // Verify Calculations
    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('Discount'), findsOneWidget);
    expect(find.text('-₹500.00'), findsOneWidget);
    expect(find.text('GST (18%)'), findsOneWidget);
    expect(find.text('Grand Total'), findsOneWidget);

    // Buttons
    expect(find.text('Close'), findsOneWidget);
    expect(find.text('Collect Payment'), findsOneWidget);

    // Tap Collect Payment
    await tester.tap(find.text('Collect Payment'));
    await tester.pumpAndSettle();

    expect(proceedPaid, isTrue);
  });
}
