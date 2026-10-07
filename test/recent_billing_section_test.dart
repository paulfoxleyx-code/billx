import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/dashboard/domain/entities/recent_bill.dart';
import 'package:billx/features/dashboard/presentation/widgets/recent_billing_section.dart';

void main() {
  final testBills = [
    RecentBill(
      id: 'bill_048',
      clientName: 'Kavya Traders',
      invoiceNumber: '#048',
      date: DateTime(2026, 9, 17, 11, 42),
      amount: 3540.0,
      status: BillPaymentStatus.paid,
    ),
    RecentBill(
      id: 'bill_047',
      clientName: 'Rahul Menon',
      invoiceNumber: '#047',
      date: DateTime(2026, 9, 17, 10, 18),
      amount: 2150.0,
      status: BillPaymentStatus.pending,
    ),
    RecentBill(
      id: 'bill_046',
      clientName: 'Meera Stores',
      invoiceNumber: '#046',
      date: DateTime(2026, 9, 16, 16, 35),
      amount: 6800.0,
      status: BillPaymentStatus.paid,
    ),
    RecentBill(
      id: 'bill_045',
      clientName: 'City Mart',
      invoiceNumber: '#045',
      date: DateTime(2026, 9, 16, 9, 20),
      amount: 8400.0,
      status: BillPaymentStatus.pending,
    ),
  ];

  testWidgets('RecentBillingSection shows only first 2 bills initially', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecentBillingSection(
            bills: testBills,
          ),
        ),
      ),
    );

    // Initial state: only 2 bills visible
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('Meera Stores'), findsNothing);
    expect(find.text('City Mart'), findsNothing);
    expect(find.text('View all'), findsOneWidget);
  });

  testWidgets('RecentBillingSection toggles to show all bills when View all is clicked', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: RecentBillingSection(
              bills: testBills,
            ),
          ),
        ),
      ),
    );

    // Click "View all"
    await tester.tap(find.text('View all'));
    await tester.pumpAndSettle();

    // Now all 4 bills are visible
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('Meera Stores'), findsOneWidget);
    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('Show less'), findsOneWidget);

    // Click "Show less"
    await tester.tap(find.text('Show less'));
    await tester.pumpAndSettle();

    // Back to 2 bills
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('Meera Stores'), findsNothing);
    expect(find.text('City Mart'), findsNothing);
    expect(find.text('View all'), findsOneWidget);
  });

  testWidgets('RecentBillingSection does not show View all button if 2 or fewer bills', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecentBillingSection(
            bills: testBills.take(2).toList(),
          ),
        ),
      ),
    );

    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('View all'), findsNothing);
  });

  testWidgets('RecentBillingSection onBillTap is triggered when clicking a bill', (tester) async {
    RecentBill? tappedBill;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: RecentBillingSection(
            bills: testBills,
            onBillTap: (bill) => tappedBill = bill,
          ),
        ),
      ),
    );

    await tester.tap(find.text('Kavya Traders'));
    await tester.pumpAndSettle();

    expect(tappedBill, isNotNull);
    expect(tappedBill?.id, 'bill_048');
    expect(tappedBill?.clientName, 'Kavya Traders');
  });
}
