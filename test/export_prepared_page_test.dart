import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/pages/export_data_page.dart';
import 'package:billx/features/account/presentation/pages/export_prepared_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    String fileName = 'SM-BillX-Export-2026.csv',
    String fileDetails = '01 Apr–17 Sep 2026 · 284 KB',
    int invoicesCount = 42,
    int productsCount = 24,
    int partiesCount = 18,
    VoidCallback? onDone,
    VoidCallback? onBack,
    VoidCallback? onAvatarTap,
  }) {
    return MaterialApp(
      home: ExportPreparedPage(
        fileName: fileName,
        fileDetails: fileDetails,
        invoicesCount: invoicesCount,
        productsCount: productsCount,
        partiesCount: partiesCount,
        onDone: onDone,
        onBack: onBack,
        onAvatarTap: onAvatarTap,
      ),
    );
  }

  testWidgets('ExportPreparedPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header elements
    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Export Data'), findsOneWidget);
    expect(find.text('Your records are ready'), findsOneWidget);
    expect(find.text('AV'), findsOneWidget);

    // 2. Main content
    expect(find.text('Export prepared'), findsOneWidget);
    expect(
      find.text('Your selected records are available as a CSV download.'),
      findsOneWidget,
    );
    expect(find.text('SM-BillX-Export-2026.csv'), findsOneWidget);
    expect(find.text('01 Apr–17 Sep 2026 · 284 KB'), findsOneWidget);

    // 3. Metric counts
    expect(find.text('Invoices'), findsOneWidget);
    expect(find.text('42'), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('24'), findsOneWidget);
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('18'), findsOneWidget);

    // 4. Hint & Action
    expect(
      find.text('Open the CSV in a spreadsheet app to review or analyse your records.'),
      findsOneWidget,
    );
    expect(find.text('Done'), findsOneWidget);
  });

  testWidgets('ExportPreparedPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.chevron_left), findsOneWidget);
    expect(find.text('Export Data'), findsOneWidget);
    expect(find.text('Export prepared'), findsOneWidget);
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

  testWidgets('ExportDataPage tapping Export CSV navigates to ExportPreparedPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const MaterialApp(home: ExportDataPage()));
    await tester.pumpAndSettle();

    // Tap Export CSV
    await tester.tap(find.text('Export CSV'));
    await tester.pumpAndSettle();

    expect(find.byType(ExportPreparedPage), findsOneWidget);
    expect(find.text('Your records are ready'), findsOneWidget);
    expect(find.text('Export prepared'), findsOneWidget);
    expect(find.text('SM-BillX-Export-2026.csv'), findsOneWidget);
    expect(find.text('Done'), findsOneWidget);
  });
}
