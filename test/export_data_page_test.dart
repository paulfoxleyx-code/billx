import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/account/presentation/pages/export_data_page.dart';

void main() {
  testWidgets('ExportDataPage renders export options and toggles', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: ExportDataPage()));
    await tester.pumpAndSettle();

    expect(find.text('Export Data'), findsOneWidget);
    expect(find.text('Choose the records to download'), findsOneWidget);
    expect(find.text('Record type'), findsOneWidget);
    expect(find.text('Invoices, products & parties'), findsOneWidget);
    expect(find.text('01 Apr 2026'), findsOneWidget);
    expect(find.text('17 Sep 2026'), findsOneWidget);
    expect(find.text('CSV spreadsheet'), findsOneWidget);
    expect(find.text('Include payment history'), findsOneWidget);
    expect(find.text('Include archived products'), findsOneWidget);
    expect(find.text('A download will be prepared with your selected records.'), findsOneWidget);
    expect(find.text('Export CSV'), findsOneWidget);
  });
}