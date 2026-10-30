import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/dashboard/domain/entities/sales_metrics.dart';
import 'package:billx/features/dashboard/presentation/pages/sales_report_page.dart';

void main() {
  testWidgets('SalesReportPage renders report sections and export action', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: SalesReportPage(
          metrics: SalesMetrics(
            currentMonthTotal: 184250,
            previousMonthTotal: 163340,
            growthPercentage: 12.8,
            selectedMonth: 'Sep',
            sparklineTrend: [1, 2, 3],
          ),
          invoicesCreated: 42,
          averageInvoice: 4386.90,
          receivedCount: 34,
          receivedAmount: 142800.0,
          pendingDueCount: 8,
          pendingDueAmount: 41450.0,
          topProducts: [
            TopProductReportItem(
              name: 'A4 Copier Paper',
              subtitle: '90 packs sold',
              amount: '₹36,000',
            ),
          ],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sales Report'), findsOneWidget);
    expect(find.text('September 2026'), findsOneWidget);
    expect(find.text('₹184,250'), findsOneWidget);
    expect(find.text('Total sales this month'), findsOneWidget);
    expect(find.text('↑ 12.8% vs August'), findsOneWidget);
    expect(find.text('Previous month'), findsOneWidget);
    expect(find.text('Invoices created'), findsOneWidget);
    expect(find.text('Average invoice'), findsOneWidget);
    expect(find.text('Payment split'), findsOneWidget);
    expect(find.text('Received'), findsOneWidget);
    expect(find.text('Pending due'), findsOneWidget);
    expect(find.text('Top products'), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('Export Report'), findsOneWidget);
  });
}
