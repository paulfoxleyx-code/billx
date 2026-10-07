import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/dashboard/domain/entities/sales_metrics.dart';
import 'package:billx/features/dashboard/presentation/widgets/total_sales_card.dart';

void main() {
  const sampleMetricsSep = SalesMetrics(
    currentMonthTotal: 184250,
    previousMonthTotal: 163340,
    growthPercentage: 12.8,
    selectedMonth: 'Sep',
    sparklineTrend: [28, 38, 32, 45, 42, 58, 52, 68, 74, 92],
  );

  const sampleMetricsAug = SalesMetrics(
    currentMonthTotal: 163340,
    previousMonthTotal: 149800,
    growthPercentage: 9.0,
    selectedMonth: 'Aug',
    sparklineTrend: [22, 30, 28, 35, 40, 48, 50, 60, 65, 80],
  );

  testWidgets('TotalSalesCard displays selected month and previous month label', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TotalSalesCard(metrics: sampleMetricsSep),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Total sales this month'), findsOneWidget);
    expect(find.text('Sep'), findsOneWidget);
    expect(find.text('₹1,84,250'), findsOneWidget);
    expect(find.text('12.8% vs last month'), findsOneWidget);
    expect(find.text('Aug: ₹1,63,340'), findsOneWidget);
  });

  testWidgets('TotalSalesCard displays updated month when given August metrics', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: TotalSalesCard(metrics: sampleMetricsAug),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Aug'), findsOneWidget);
    expect(find.text('₹1,63,340'), findsOneWidget);
    expect(find.text('9.0% vs last month'), findsOneWidget);
    expect(find.text('Jul: ₹1,49,800'), findsOneWidget);
  });

  testWidgets('TotalSalesCard dropdown allows selecting month and calls onMonthChanged', (tester) async {
    String? selected;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TotalSalesCard(
            metrics: sampleMetricsSep,
            onMonthChanged: (month) {
              selected = month;
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Tap dropdown pill
    await tester.tap(find.text('Sep'));
    await tester.pumpAndSettle();

    // Verify popup menu shows months
    expect(find.text('Aug'), findsWidgets);
    expect(find.text('Jul'), findsWidgets);
    expect(find.text('Jun'), findsWidgets);

    // Select Aug
    await tester.tap(find.text('Aug').last);
    await tester.pumpAndSettle();

    expect(selected, equals('Aug'));
  });
}
