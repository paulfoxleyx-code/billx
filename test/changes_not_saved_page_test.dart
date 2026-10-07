import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/quick_bill/presentation/pages/changes_not_saved_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onKeepEditing,
    VoidCallback? onRetrySave,
    VoidCallback? onGetHelp,
    VoidCallback? onBack,
    VoidCallback? onAvatarTap,
  }) {
    return MaterialApp(
      home: ChangesNotSavedPage(
        onKeepEditing: onKeepEditing,
        onRetrySave: onRetrySave,
        onGetHelp: onGetHelp,
        onBack: onBack,
        onAvatarTap: onAvatarTap,
      ),
    );
  }

  testWidgets('ChangesNotSavedPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header elements
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Changes Not Saved'), findsOneWidget);
    expect(find.text('Your changes are still here'), findsOneWidget);
    expect(find.text('AV'), findsOneWidget);

    // 2. Main content
    expect(find.text('We could not save your changes'), findsOneWidget);
    expect(
      find.text('Check your connection and try again. Your entries have been kept so you do not need to type them again.'),
      findsOneWidget,
    );
    expect(find.text('Not saved'), findsOneWidget);
    expect(
      find.text('If the issue continues, send a support request.'),
      findsOneWidget,
    );
    expect(find.text('Get help'), findsOneWidget);

    // 3. Bottom actions
    expect(find.text('Keep Editing'), findsOneWidget);
    expect(find.text('Retry Save'), findsOneWidget);
  });

  testWidgets('ChangesNotSavedPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Changes Not Saved'), findsOneWidget);
    expect(find.text('We could not save your changes'), findsOneWidget);
    expect(find.text('Keep Editing'), findsOneWidget);
    expect(find.text('Retry Save'), findsOneWidget);
  });

  testWidgets('Tapping Keep Editing triggers onKeepEditing callback', (WidgetTester tester) async {
    bool keepEditingTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onKeepEditing: () => keepEditingTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Keep Editing'));
    await tester.pumpAndSettle();

    expect(keepEditingTapped, isTrue);
  });

  testWidgets('Tapping Retry Save triggers onRetrySave callback', (WidgetTester tester) async {
    bool retrySaveTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onRetrySave: () => retrySaveTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Retry Save'));
    await tester.pumpAndSettle();

    expect(retrySaveTapped, isTrue);
  });

  testWidgets('Tapping Get help triggers onGetHelp callback', (WidgetTester tester) async {
    bool getHelpTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onGetHelp: () => getHelpTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Get help'));
    await tester.pumpAndSettle();

    expect(getHelpTapped, isTrue);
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
