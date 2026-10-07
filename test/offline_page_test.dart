import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/quick_bill/presentation/pages/offline_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onReturnToDraft,
    VoidCallback? onTryAgain,
    VoidCallback? onBack,
    VoidCallback? onAvatarTap,
  }) {
    return MaterialApp(
      home: OfflinePage(
        onReturnToDraft: onReturnToDraft,
        onTryAgain: onTryAgain,
        onBack: onBack,
        onAvatarTap: onAvatarTap,
      ),
    );
  }

  testWidgets('OfflinePage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header elements
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Connection unavailable'), findsOneWidget);
    expect(find.text('AV'), findsOneWidget);

    // 2. Main content
    expect(find.text('You are offline'), findsOneWidget);
    expect(
      find.text('Your current edits are kept on this device. Reconnect to sync your records and share documents.'),
      findsOneWidget,
    );
    expect(find.text('Waiting to sync'), findsOneWidget);
    expect(
      find.text('Keep this screen open while reconnecting.'),
      findsOneWidget,
    );
    expect(find.text('Return to draft'), findsOneWidget);

    // 3. Bottom action
    expect(find.text('Try Again'), findsOneWidget);
  });

  testWidgets('OfflinePage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Offline'), findsOneWidget);
    expect(find.text('Connection unavailable'), findsOneWidget);
    expect(find.text('You are offline'), findsOneWidget);
    expect(find.text('Return to draft'), findsOneWidget);
    expect(find.text('Try Again'), findsOneWidget);
  });

  testWidgets('Tapping Return to draft triggers onReturnToDraft callback', (WidgetTester tester) async {
    bool returnTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onReturnToDraft: () => returnTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Return to draft'));
    await tester.pumpAndSettle();

    expect(returnTapped, isTrue);
  });

  testWidgets('Tapping Try Again triggers onTryAgain callback', (WidgetTester tester) async {
    bool tryAgainTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onTryAgain: () => tryAgainTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Try Again'));
    await tester.pumpAndSettle();

    expect(tryAgainTapped, isTrue);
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
}
