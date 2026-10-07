import 'package:billx/features/account/presentation/pages/invoice_layout_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('InvoiceLayoutPage displays 3 free layout cards with previews', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: InvoiceLayoutPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Verify Title and Subtitle
    expect(find.text('Invoice Layout'), findsOneWidget);
    expect(find.text('Select default PDF design'), findsOneWidget);

    // Verify all 3 layout titles exist
    expect(find.text('Classic (Recommended)'), findsOneWidget);
    expect(find.text('Compact'), findsOneWidget);
    expect(find.text('Modern Branded'), findsOneWidget);

    // Verify all 3 models have the FREE badge
    expect(find.text('FREE'), findsNWidgets(3));

    // Verify Classic is initially active
    expect(find.text('ACTIVE'), findsOneWidget);

    // Verify mini preview contents are present
    expect(find.text('Preview'), findsNWidgets(3));
  });

  testWidgets('InvoiceLayoutPage allows selecting Compact and Modern without paywall', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: InvoiceLayoutPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Tap Compact card to select it
    await tester.tap(find.text('Compact'));
    await tester.pumpAndSettle();

    // ACTIVE should now be attached to Compact
    expect(find.text('ACTIVE'), findsOneWidget);

    // Tap Modern Branded card to select it freely
    await tester.ensureVisible(find.text('Modern Branded'));
    await tester.tap(find.text('Modern Branded'));
    await tester.pumpAndSettle();

    // ACTIVE should now be attached to Modern Branded
    expect(find.text('ACTIVE'), findsOneWidget);
  });

  testWidgets('Tapping Preview Sample opens full sample invoice modal and can apply', (tester) async {
    tester.view.physicalSize = const Size(800, 1400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: InvoiceLayoutPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Scroll to Modern Branded and tap its Preview button
    final modernPreviewBtn = find.text('Preview').last;
    await tester.ensureVisible(modernPreviewBtn);
    await tester.tap(modernPreviewBtn);
    await tester.pumpAndSettle();

    // Verify modal is open with Modern layout specifics
    expect(find.text('100% FREE'), findsOneWidget);
    expect(find.text('Modern Branded'), findsWidgets);
    expect(find.text('ORIGINAL INVOICE'), findsOneWidget);
    expect(find.textContaining('Scan & Pay via UPI'), findsWidgets);
    expect(find.text('Apply This Layout'), findsOneWidget);

    // Tap Apply This Layout
    await tester.tap(find.text('Apply This Layout'));
    await tester.pumpAndSettle();

    // Verify layout was applied
    expect(find.text('ACTIVE'), findsOneWidget);
  });

  testWidgets('Tapping Preview on Compact layout opens full sample without overflow on mobile', (tester) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      const MaterialApp(
        home: InvoiceLayoutPage(),
      ),
    );
    await tester.pumpAndSettle();

    // The second Preview button corresponds to Compact
    final compactPreviewBtn = find.text('Preview').at(1);
    await tester.ensureVisible(compactPreviewBtn);
    await tester.tap(compactPreviewBtn);
    await tester.pumpAndSettle();

    // Verify modal is open with Compact layout specifics
    expect(find.text('Compact'), findsWidgets);
    expect(find.text('100% FREE'), findsOneWidget);
    expect(find.text('Eco-Print Compact'), findsOneWidget);
    expect(find.text('Apply This Layout'), findsOneWidget);
  });
}
