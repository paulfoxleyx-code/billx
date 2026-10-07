import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/account/presentation/pages/change_pin_page.dart';

void main() {
  testWidgets('ChangePinPage renders PIN fields and actions', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: ChangePinPage()));
    await tester.pumpAndSettle();

    expect(find.text('Change PIN'), findsOneWidget);
    expect(find.text('Secure access on this device'), findsOneWidget);
    expect(find.text('Current PIN'), findsOneWidget);
    expect(find.text('New 4-digit PIN'), findsOneWidget);
    expect(find.text('Confirm new PIN'), findsOneWidget);
    expect(find.byType(TextField), findsNWidgets(3));
    expect(find.text('Choose a PIN you do not use for your bank account.'), findsOneWidget);
    expect(find.text('Forgot PIN?'), findsOneWidget);
    expect(find.text('Save PIN'), findsOneWidget);
  });
}