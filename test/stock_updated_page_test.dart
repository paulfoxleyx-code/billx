import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/products/presentation/pages/stock_updated_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onMakeAnotherAdjustment,
    VoidCallback? onDone,
    VoidCallback? onBack,
  }) {
    return MaterialApp(
      home: StockUpdatedPage(
        productName: 'A4 Copier Paper',
        availableStock: 52,
        stockUnit: 'packs',
        previousStock: 42,
        stockAdded: 10,
        reason: 'New stock received',
        date: '17 Sep 2026',
        onMakeAnotherAdjustment: onMakeAnotherAdjustment,
        onDone: onDone,
        onBack: onBack,
      ),
    );
  }

  testWidgets('StockUpdatedPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Stock Updated'), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('AV'), findsNothing);
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);

    // 2. Hero Section
    expect(find.text('52'), findsOneWidget);
    expect(find.text('Packs available'), findsOneWidget);

    // 3. Section Header
    expect(find.text('Stock updated'), findsOneWidget);

    // 4. Details Rows
    expect(find.text('Previous stock'), findsOneWidget);
    expect(find.text('42 packs'), findsOneWidget);

    expect(find.text('Stock added'), findsOneWidget);
    expect(find.text('10 packs'), findsOneWidget);

    expect(find.text('Reason'), findsOneWidget);
    expect(find.text('New stock received'), findsOneWidget);

    expect(find.text('Date'), findsOneWidget);
    expect(find.text('17 Sep 2026'), findsOneWidget);

    // 5. Activity Notice Card
    expect(
      find.text('The adjustment has been added to product activity.'),
      findsOneWidget,
    );

    // 6. Buttons
    expect(find.text('Make another adjustment'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('StockUpdatedPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Stock Updated'), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('52'), findsOneWidget);
    expect(find.text('Make another adjustment'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('StockUpdatedPage renders adaptive layout on Desktop (1440 x 900)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Stock Updated'), findsOneWidget);
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('52'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('Invokes custom callbacks for Make another adjustment and Done when provided', (WidgetTester tester) async {
    var adjustTapped = false;
    var doneTapped = false;

    await tester.pumpWidget(buildTestWidget(
      onMakeAnotherAdjustment: () => adjustTapped = true,
      onDone: () => doneTapped = true,
    ));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Make another adjustment'));
    await tester.pump();
    expect(adjustTapped, isTrue);

    await tester.tap(find.text('Done'));
    await tester.pump();
    expect(doneTapped, isTrue);
  });

  testWidgets('Tapping back chevron pops navigation', (WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const StockUpdatedPage()),
              ),
              child: const Text('Open Page'),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Open Page'));
    await tester.pumpAndSettle();
    expect(find.byType(StockUpdatedPage), findsOneWidget);

    await tester.tap(find.byIcon(Icons.chevron_left));
    await tester.pumpAndSettle();
    expect(find.byType(StockUpdatedPage), findsNothing);
  });
}
