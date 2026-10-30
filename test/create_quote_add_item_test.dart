import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/quote_data.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/pages/create_quote_page.dart';
import 'package:billx/features/account/presentation/pages/quote_generation_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget createWidgetUnderTest(Widget child) {
    return BlocProvider<AccountBloc>.value(
      value: InjectionContainer.createAccountBloc(),
      child: MaterialApp(home: child),
    );
  }

  const testItems = [
    QuotedItem(name: 'A4 Copier Paper', quantity: 5, unit: 'packs', unitPrice: 400),
    QuotedItem(name: 'Ballpoint Pens', quantity: 10, unit: 'boxes', unitPrice: 100),
  ];

  testWidgets('Add item bottom sheet opens, accepts input, and updates quote totals', (tester) async {
    tester.view.physicalSize = const Size(800, 1000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(createWidgetUnderTest(const CreateQuotePage(initialItems: testItems)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify initial items
    expect(find.text('A4 Copier Paper'), findsOneWidget);
    expect(find.text('Ballpoint Pens'), findsOneWidget);
    expect(find.text('Subtotal'), findsOneWidget);
    expect(find.text('₹3,000.00'), findsOneWidget);
    expect(find.text('GST · 18%'), findsOneWidget);
    expect(find.text('₹540.00'), findsOneWidget);
    expect(find.text('Total'), findsOneWidget);
    expect(find.text('₹3,540.00'), findsOneWidget);

    // Tap Add item button
    final addItemFinder = find.widgetWithText(OutlinedButton, 'Add item');
    await tester.ensureVisible(addItemFinder);
    await tester.tap(addItemFinder);
    await tester.pumpAndSettle();

    // Verify bottom sheet appeared
    expect(find.text('Add Quoted Item'), findsOneWidget);
    expect(find.text('Quick presets'), findsOneWidget);

    // Tap preset 'Markers (₹150)'
    await tester.tap(find.text('Markers (₹150)'));
    await tester.pumpAndSettle();

    // Increase quantity from 1 to 2
    await tester.tap(find.byIcon(Icons.add_circle_outline));
    await tester.pumpAndSettle();

    // Item total should show 2 * 150 = 300
    expect(find.text('₹300'), findsOneWidget);

    // Tap Add to Quote
    final addToQuoteFinder = find.text('Add to Quote');
    await tester.ensureVisible(addToQuoteFinder);
    await tester.tap(addToQuoteFinder);
    await tester.pumpAndSettle();

    // Verify new item added to the list
    expect(find.text('Markers'), findsOneWidget);
    expect(find.text('2 boxes × ₹150'), findsOneWidget);

    // Recalculated totals:
    // Subtotal: 3000 + 300 = 3300.00
    // GST (18%): 3300 * 0.18 = 594.00
    // Total: 3894.00
    expect(find.text('₹3,300.00'), findsOneWidget);
    expect(find.text('₹594.00'), findsOneWidget);
    expect(find.text('₹3,894.00'), findsOneWidget);
  });

  testWidgets('Removing an item updates the item count and recalculates totals', (tester) async {
    await tester.pumpWidget(createWidgetUnderTest(const CreateQuotePage(initialItems: testItems)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('2 items'), findsOneWidget);

    // Delete the second item ('Ballpoint Pens')
    final deleteIcons = find.byIcon(Icons.delete_outline);
    expect(deleteIcons, findsNWidgets(2));
    await tester.tap(deleteIcons.at(1));
    await tester.pumpAndSettle();

    // Verify Ballpoint Pens removed
    expect(find.text('Ballpoint Pens'), findsNothing);
    expect(find.text('1 item'), findsOneWidget);

    // Subtotal: 2000.00, GST: 360.00, Total: 2360.00
    expect(find.text('₹2,000.00'), findsOneWidget);
    expect(find.text('₹360.00'), findsOneWidget);
    expect(find.text('₹2,360.00'), findsOneWidget);
  });

  testWidgets('Creating a quote in CreateQuotePage adds it to QuoteGenerationPage listing', (tester) async {
    const sampleQuotes = [
      QuoteData(
        client: 'Test Client 1',
        number: 'QT-2026-014',
        validity: '24 Sep',
        amount: '₹3,540',
        status: 'Sent',
        totalValue: 3540.0,
      ),
      QuoteData(
        client: 'Test Client 2',
        number: 'QT-2026-013',
        validity: '22 Sep',
        amount: '₹18,000',
        status: 'Draft',
        totalValue: 18000.0,
      ),
      QuoteData(
        client: 'Test Client 3',
        number: 'QT-2026-012',
        validity: '20 Sep',
        amount: '₹7,110',
        status: 'Accepted',
        totalValue: 7110.0,
      ),
    ];
    await tester.pumpWidget(createWidgetUnderTest(const QuoteGenerationPage(initialQuotes: sampleQuotes)));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Initial listing
    expect(find.text('Quote Generation'), findsOneWidget);
    expect(find.text('Open quote value · 3 quotations'), findsOneWidget);

    // Tap New Quote
    final newQuoteFinder = find.text('New Quote');
    await tester.ensureVisible(newQuoteFinder);
    await tester.tap(newQuoteFinder);
    await tester.pumpAndSettle();

    expect(find.text('Create Quote'), findsOneWidget);

    // Enter client name
    final clientField = find.widgetWithText(TextField, 'Select or enter client name');
    await tester.enterText(clientField, 'Apex Retailers');
    await tester.pumpAndSettle();

    // Add an item to quote so it can be saved
    final addItemFinder = find.widgetWithText(OutlinedButton, 'Add item');
    await tester.ensureVisible(addItemFinder);
    await tester.tap(addItemFinder);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Markers (₹150)'));
    await tester.pumpAndSettle();
    final addToQuoteFinder = find.text('Add to Quote');
    await tester.ensureVisible(addToQuoteFinder);
    await tester.tap(addToQuoteFinder);
    await tester.pumpAndSettle();

    // Tap Save Quote
    await tester.tap(find.text('Save Quote'));
    await tester.pumpAndSettle();

    // Verify back on QuoteGenerationPage with newly listed quote!
    expect(find.text('Quote Generation'), findsOneWidget);
    expect(find.text('Apex Retailers'), findsOneWidget);
    expect(find.text('Open quote value · 4 quotations'), findsOneWidget);
  });
}
