import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/invoice_preview/presentation/pages/overdue_reminder_page.dart';
import 'package:billx/features/invoice_preview/presentation/pages/share_document_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onShareReminder,
    VoidCallback? onBack,
  }) {
    return MaterialApp(
      home: OverdueReminderPage(
        invoiceNumber: 'INV-2026-043',
        clientName: 'City Mart',
        clientPhone: '+91 98950 67890',
        storeName: 'Ananya Stores',
        amount: 8400.0,
        dueDate: '15 Sep 2026',
        onShareReminder: onShareReminder,
        onBack: onBack,
      ),
    );
  }

  testWidgets('OverdueReminderPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Overdue Reminder'), findsOneWidget);
    expect(find.text('Review before sharing'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Hero Section
    expect(find.text('₹8,400'), findsOneWidget);
    expect(find.text('Overdue since 15 Sep 2026'), findsOneWidget);

    // 3. Recipient section
    expect(find.text('To'), findsOneWidget);
    expect(find.text('City Mart · +91 98950 67890'), findsOneWidget);

    // 4. Message preview section
    expect(find.text('Message preview'), findsOneWidget);
    expect(
      find.text(
        'Hello, payment of ₹8,400 for invoice INV-2026-043 from Ananya Stores was due on 15 Sep 2026. Please let us know when we can expect payment, or contact us if you have already paid. Thank you.',
      ),
      findsOneWidget,
    );

    // 5. Attach invoice PDF switch
    expect(find.text('Attach invoice PDF'), findsOneWidget);
    expect(find.text('Include a copy of the invoice'), findsOneWidget);
    expect(find.byType(Switch), findsOneWidget);

    // 6. Bottom CTA
    expect(find.text('Share Reminder'), findsOneWidget);
  });

  testWidgets('OverdueReminderPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Overdue Reminder'), findsOneWidget);
    expect(find.text('₹8,400'), findsOneWidget);
    expect(find.text('City Mart · +91 98950 67890'), findsOneWidget);
    expect(find.text('Share Reminder'), findsOneWidget);
  });

  testWidgets('OverdueReminderPage renders adaptive layout on Desktop (1440 x 900)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Overdue Reminder'), findsOneWidget);
    expect(find.text('₹8,400'), findsOneWidget);
    expect(find.text('City Mart · +91 98950 67890'), findsOneWidget);
    expect(find.text('Share Reminder'), findsOneWidget);
  });

  testWidgets('Tapping switch toggles attach invoice PDF state', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    final switchFinder = find.byType(Switch);
    expect(tester.widget<Switch>(switchFinder).value, isTrue);

    await tester.tap(switchFinder);
    await tester.pumpAndSettle();

    expect(tester.widget<Switch>(switchFinder).value, isFalse);
  });

  testWidgets('Tapping Share Reminder navigates to ShareDocumentPage by default', (WidgetTester tester) async {
    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Share Reminder'));
    await tester.pumpAndSettle();

    expect(find.byType(ShareDocumentPage), findsOneWidget);
  });

  testWidgets('Invokes custom callback when onShareReminder is provided', (WidgetTester tester) async {
    var shareTapped = false;

    await tester.pumpWidget(buildTestWidget(
      onShareReminder: () => shareTapped = true,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Share Reminder'));
    await tester.pump();

    expect(shareTapped, isTrue);
  });

  testWidgets('Tapping back chevron pops navigation', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const OverdueReminderPage()),
              ),
              child: const Text('Open Reminder'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Reminder'));
    await tester.pumpAndSettle();
    expect(find.byType(OverdueReminderPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(OverdueReminderPage), findsNothing);
  });
}
