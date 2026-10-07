import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/account/presentation/pages/help_article_page.dart';

void main() {
  testWidgets('HelpArticlePage renders payment instructions', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: HelpArticlePage()));
    await tester.pumpAndSettle();

    expect(find.text('Help Article'), findsOneWidget);
    expect(find.text('Record a client payment'), findsOneWidget);
    expect(find.text('Record full or partial payments'), findsOneWidget);
    expect(find.text('1. Open Billing and select the invoice.'), findsOneWidget);
    expect(find.text('2. Tap Record Payment.'), findsOneWidget);
    expect(find.text('3. Enter the amount you have received, the payment method and date.'), findsOneWidget);
    expect(find.text('4. Save the payment. The invoice balance updates automatically.'), findsOneWidget);
    expect(find.text('5. Share the receipt with your client if needed.'), findsOneWidget);
    expect(find.text('Contact support'), findsOneWidget);
    expect(find.text('Got It'), findsOneWidget);
  });
}