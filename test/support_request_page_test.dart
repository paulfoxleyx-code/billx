import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/account/presentation/pages/support_request_page.dart';

void main() {
  testWidgets('SupportRequestPage renders form fields and actions', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: SupportRequestPage()));
    await tester.pumpAndSettle();

    expect(find.text('Support Request'), findsOneWidget);
    expect(find.text('Tell us what you need help with'), findsOneWidget);
    expect(find.text('Topic'), findsOneWidget);
    expect(find.text('Billing & payments'), findsOneWidget);
    expect(find.text('Reply email'), findsOneWidget);
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Subject'), findsOneWidget);
    expect(find.text('Description'), findsOneWidget);
    expect(find.text('Attach screenshot'), findsOneWidget);
    expect(find.text('Avoid including passwords, PINs or bank credentials in your message.'), findsOneWidget);
    expect(find.text('Submit Request'), findsOneWidget);
  });
}