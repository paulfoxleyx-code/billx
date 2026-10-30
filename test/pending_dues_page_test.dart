import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/dashboard/presentation/pages/pending_dues_page.dart';

void main() {
  testWidgets('PendingDuesPage renders pending and overdue invoices', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: PendingDuesPage(
          totalPendingAmount: 41450.0,
          totalCount: 8,
          pendingCount: 6,
          overdueCount: 2,
          overdueInvoices: [
            PendingDueInvoiceItem(
              clientName: 'City Mart',
              subtitle: 'INV-043 · Due 15 Sep',
              amount: '₹8,400',
            ),
          ],
          dueSoonInvoices: [
            PendingDueInvoiceItem(
              clientName: 'Rahul Menon',
              subtitle: 'INV-047 · Due 24 Sep',
              amount: '₹2,150',
            ),
            PendingDueInvoiceItem(
              clientName: 'Arun Kumar',
              subtitle: 'INV-044 · Due 22 Sep',
              amount: '₹6,900',
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Pending Dues'), findsOneWidget);
    expect(find.text('Unpaid & overdue balances'), findsOneWidget);
    expect(find.text('₹41,450'), findsOneWidget);
    expect(find.text('8 invoices awaiting payment'), findsOneWidget);
    expect(find.text('6 invoices'), findsOneWidget);
    expect(find.text('2 invoices'), findsOneWidget);
    expect(find.text('Overdue'), findsAtLeast(1));
    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('INV-043 · Due 15 Sep'), findsOneWidget);
    expect(find.text('Due soon'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('Arun Kumar'), findsOneWidget);
    expect(find.text('View all unpaid bills'), findsOneWidget);
  });
}