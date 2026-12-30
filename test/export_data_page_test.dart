import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';
import 'package:billx/features/account/presentation/pages/export_data_page.dart';

void main() {
  testWidgets('ExportDataPage renders export options and toggles', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: ExportDataPage()));
    await tester.pumpAndSettle();

    final now = DateTime.now();
    final fyStartYear = now.month >= 4 ? now.year : now.year - 1;
    final expectedFrom = DateFormat('dd MMM yyyy').format(DateTime(fyStartYear, 4, 1));
    final expectedTo = DateFormat('dd MMM yyyy').format(now);

    expect(find.text('Export Data'), findsOneWidget);
    expect(find.text('Choose the records to download'), findsOneWidget);
    expect(find.text('Record type'), findsOneWidget);
    expect(find.text('Invoices, products & parties'), findsOneWidget);
    expect(find.text(expectedFrom), findsOneWidget);
    expect(find.text(expectedTo), findsOneWidget);
    expect(find.text('CSV spreadsheet'), findsOneWidget);
    expect(find.text('Include payment history'), findsOneWidget);
    expect(find.text('Include archived products'), findsOneWidget);
    expect(find.text('A download will be prepared with your selected records.'), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);
  });
}