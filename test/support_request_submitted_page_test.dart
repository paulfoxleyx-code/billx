import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/pages/support_request_page.dart';
import 'package:billx/features/account/presentation/pages/support_request_submitted_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    String email = 'ananya@example.com',
    String requestId = 'Request #SM-1048',
    String topic = 'Billing & payments',
    String date = '17 Sep 2026',
    VoidCallback? onDone,
    VoidCallback? onBack,
    VoidCallback? onAvatarTap,
  }) {
    return MaterialApp(
      home: SupportRequestSubmittedPage(
        email: email,
        requestId: requestId,
        topic: topic,
        date: date,
        onDone: onDone,
        onBack: onBack,
        onAvatarTap: onAvatarTap,
      ),
    );
  }

  testWidgets('SupportRequestSubmittedPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header elements
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Support Request'), findsOneWidget);
    expect(find.text('We have received your request'), findsOneWidget);
    expect(find.text('AV'), findsOneWidget);

    // 2. Main content
    expect(find.text('Support request submitted'), findsOneWidget);
    expect(find.text('A reply will be sent to ananya@example.com.'), findsOneWidget);
    expect(find.text('Request #SM-1048'), findsOneWidget);
    expect(find.text('Billing & payments · 17 Sep 2026'), findsOneWidget);

    // 3. Hint box & Action
    expect(
      find.text('Keep your request number handy if you follow up.'),
      findsOneWidget,
    );
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('SupportRequestSubmittedPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Support Request'), findsOneWidget);
    expect(find.text('Support request submitted'), findsOneWidget);
    expect(find.text('Request #SM-1048'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('Tapping Done triggers onDone callback', (WidgetTester tester) async {
    bool doneTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onDone: () => doneTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(doneTapped, isTrue);
  });

  testWidgets('Tapping back button triggers onBack callback', (WidgetTester tester) async {
    bool backTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onBack: () => backTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();

    expect(backTapped, isTrue);
  });

  testWidgets('Tapping avatar triggers onAvatarTap callback', (WidgetTester tester) async {
    bool avatarTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onAvatarTap: () => avatarTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('AV'));
    await tester.pumpAndSettle();

    expect(avatarTapped, isTrue);
  });

  testWidgets('SupportRequestPage tapping Submit Request navigates to SupportRequestSubmittedPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const MaterialApp(home: SupportRequestPage()));
    await tester.pumpAndSettle();

    // Tap Submit Request
    await tester.tap(find.text('Submit Request'));
    await tester.pumpAndSettle();

    expect(find.byType(SupportRequestSubmittedPage), findsOneWidget);
    expect(find.text('We have received your request'), findsOneWidget);
    expect(find.text('Support request submitted'), findsOneWidget);
    expect(find.text('A reply will be sent to ananya@example.com.'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });
}
