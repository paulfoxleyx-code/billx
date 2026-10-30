import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/quick_bill/presentation/pages/discounted_bill_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:billx/features/quick_bill/presentation/pages/bill_discount_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/discounted_invoice_preview_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget() {
    return MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => InjectionContainer.createQuickBillBloc()),
        BlocProvider(create: (_) => InjectionContainer.createProductsBloc()),
      ],
      child: const MaterialApp(
        home: DiscountedBillPage(
          invoiceNumber: 'INV-2026-049',
          customerName: 'Kavya Traders',
          subtotal: 3000.0,
          discountPercentage: 10.0,
          gstPercentage: 18.0,
          items: [
            DiscountedBillItem(
              name: 'A4 Copier Paper',
              subtitle: '5 packs × ₹400',
              amount: 2000.0,
            ),
            DiscountedBillItem(
              name: 'Ballpoint Pens',
              subtitle: '10 boxes × ₹100',
              amount: 1000.0,
            ),
          ],
        ),
      ),
    );
  }

  testWidgets('DiscountedBillPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Discounted Bill'), findsOneWidget);
    expect(find.text('INV-2026-049 · Discount applied'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Customer
    expect(find.text('Bill to · Kavya Traders'), findsOneWidget);

    // 3. Items
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('5 packs × ₹400'), findsOneWidget);
    expect(find.text('₹2,000'), findsOneWidget);

    expect(find.text('Ballpoint Pens'), findsOneWidget);
    expect(find.text('10 boxes × ₹100'), findsOneWidget);
    expect(find.text('₹1,000'), findsOneWidget);

    // 4. Add item button
    expect(find.text('Add item'), findsOneWidget);

    // 5. Calculations
    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('₹3,000.00'), findsOneWidget);
    expect(find.text('Discount · 10%'), findsOneWidget);
    expect(find.text('- ₹300.00'), findsOneWidget);
    expect(find.text('GST · 18%'), findsOneWidget);
    expect(find.text('₹486.00'), findsOneWidget);

    // 6. Total
    expect(find.text('₹3,186'), findsOneWidget);
    expect(find.text('Total payable'), findsOneWidget);

    // 7. Actions
    expect(find.text('Edit discount'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Save & Share'), findsOneWidget);
  });

  testWidgets('DiscountedBillPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Discounted Bill'), findsOneWidget);
    expect(find.text('Bill to · Kavya Traders'), findsOneWidget);
    expect(find.text('₹3,186'), findsOneWidget);
    expect(find.text('Preview'), findsOneWidget);
    expect(find.text('Save & Share'), findsOneWidget);
  });

  testWidgets('Tapping Add item navigates to AddProductsPage', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add item'));
    await tester.pumpAndSettle();

    expect(find.byType(AddProductsPage), findsOneWidget);
  });

  testWidgets('Tapping Edit discount navigates to BillDiscountPage', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Edit discount'));
    await tester.pumpAndSettle();

    expect(find.byType(BillDiscountPage), findsOneWidget);
  });

  testWidgets('Tapping Preview navigates to DiscountedInvoicePreviewPage', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Preview'));
    await tester.pumpAndSettle();

    expect(find.byType(DiscountedInvoicePreviewPage), findsOneWidget);
  });
}
