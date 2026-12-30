import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:billx/features/dashboard/presentation/pages/received_payments_page.dart';

void main() {
  testWidgets('ReceivedPaymentsPage renders payment history and method totals', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: ReceivedPaymentsPage(
          totalAmount: 142800.0,
          totalInvoices: 34,
          payments: [
            ReceivedPaymentItem(
              clientName: 'Kavya Traders',
              subtitle: 'INV-048 · UPI · 17 Sep',
              amount: '₹3,540',
            ),
            ReceivedPaymentItem(
              clientName: 'Meera Stores',
              subtitle: 'INV-046 · Cash · 16 Sep',
              amount: '₹6,800',
            ),
            ReceivedPaymentItem(
              clientName: 'Rahul Menon',
              subtitle: 'INV-031 · UPI · 10 Sep',
              amount: '₹4,800',
            ),
          ],
          byMethod: {
            'UPI': '₹98,500',
            'Cash': '₹31,300',
            'Bank transfer': '₹13,000',
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    final expectedPeriod = DateFormat('MMMM yyyy').format(DateTime.now());
    expect(find.text('Received Payments'), findsOneWidget);
    expect(find.text(expectedPeriod), findsOneWidget);
    expect(find.text('₹1,42,800'), findsOneWidget);
    expect(find.text('Received across 34 invoices'), findsOneWidget);
    expect(find.text('Payment method'), findsOneWidget);
    expect(find.text('All methods'), findsOneWidget);
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('INV-048 · UPI · 17 Sep'), findsOneWidget);
    expect(find.text('Meera Stores'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('By payment method'), findsOneWidget);
    expect(find.text('UPI'), findsOneWidget);
    expect(find.text('₹98,500'), findsOneWidget);
    expect(find.text('Bank transfer'), findsOneWidget);
  });
}