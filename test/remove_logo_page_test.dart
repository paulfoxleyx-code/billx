import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/account/presentation/pages/remove_logo_page.dart';

void main() {
  testWidgets('RemoveLogoPage renders confirmation content and actions', (WidgetTester tester) async {
    await tester.pumpWidget(const MaterialApp(home: RemoveLogoPage()));
    await tester.pumpAndSettle();

    expect(find.text('Remove Logo'), findsNWidgets(2));
    expect(find.text('Confirm brand change'), findsOneWidget);
    expect(find.text('Remove your current logo?'), findsOneWidget);
    expect(find.text('New invoices and quotations will show your business name without a logo. Documents already shared will stay the same.'), findsOneWidget);
    expect(find.text('You can upload another logo at any time.'), findsOneWidget);
    expect(find.text('Keep Logo'), findsOneWidget);
  });
}