import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/search/presentation/pages/search_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    String initialQuery = 'Sample search',
    VoidCallback? onClearSearch,
    VoidCallback? onBack,
    VoidCallback? onAvatarTap,
    ValueChanged<String>? onSearchChanged,
  }) {
    return MaterialApp(
      home: SearchPage(
        initialQuery: initialQuery,
        onClearSearch: onClearSearch,
        onBack: onBack,
        onAvatarTap: onAvatarTap,
        onSearchChanged: onSearchChanged,
      ),
    );
  }

  testWidgets('SearchPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header elements
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Search'), findsNWidgets(2)); // Title and input section label
    expect(find.text('Try a different search'), findsOneWidget);
    expect(find.text('AV'), findsOneWidget);

    // 2. Search input field
    expect(find.text('Sample search'), findsOneWidget);

    // 3. No matches section
    expect(find.text('No matches found'), findsOneWidget);
    expect(
      find.text('Check the spelling or try a client name, invoice number or product name. You can also clear your filters.'),
      findsOneWidget,
    );

    // 4. Clear Search button
    expect(find.text('Clear Search'), findsOneWidget);
  });

  testWidgets('SearchPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Try a different search'), findsOneWidget);
    expect(find.text('No matches found'), findsOneWidget);
    expect(find.text('Clear Search'), findsOneWidget);
  });

  testWidgets('Tapping Clear Search clears search field and triggers onClearSearch callback', (WidgetTester tester) async {
    bool cleared = false;
    String changedValue = 'initial';

    await tester.pumpWidget(
      buildTestWidget(
        initialQuery: 'Sample search',
        onClearSearch: () => cleared = true,
        onSearchChanged: (val) => changedValue = val,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Sample search'), findsOneWidget);

    await tester.tap(find.text('Clear Search'));
    await tester.pumpAndSettle();

    expect(cleared, isTrue);
    expect(changedValue, '');
    expect(find.text('Sample search'), findsNothing);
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
