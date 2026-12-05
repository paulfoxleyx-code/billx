import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/utils/uuid_generator.dart';
import 'package:billx/features/account/data/datasources/quotes_local_datasource.dart';
import 'package:billx/features/account/domain/entities/quote_data.dart';
import 'package:billx/features/account/presentation/pages/quote_generation_page.dart';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Quotes Drift Local Persistence', () {
    late AppDatabase db;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
      final prefs = await SharedPreferences.getInstance();
      InjectionContainer.initProduction(
        isAuthenticated: true,
        sharedPreferences: prefs,
        db: db,
      );
    });

    tearDown(() async {
      await InjectionContainer.closeDatabase();
    });

    test('QuotesLocalDataSource persists quotes, items, and QT counter across instances', () async {
      final prefs = await SharedPreferences.getInstance();
      final ds1 = QuotesLocalDataSource(database: db, sharedPreferences: prefs);

      expect(await ds1.getQuotes(), isEmpty);
      final preview1 = await ds1.previewNextQuoteNumber();
      expect(preview1, startsWith('QT-'));

      final saved1 = await ds1.createQuote(
        QuoteData(
          client: 'Kochi Retail Mart',
          number: preview1,
          validity: '31 Dec 2026',
          amount: '₹1,180',
          status: 'Draft',
          totalValue: 1180.0,
          items: const [
            QuotedItem(name: 'Thermal Paper Rolls', quantity: 2, unit: 'packs', unitPrice: 500),
          ],
          validUntilDate: DateTime(2026, 12, 31),
        ),
        validUntil: DateTime(2026, 12, 31),
      );

      expect(saved1.number, equals(preview1));
      expect(saved1.items, hasLength(1));
      expect(saved1.totalValue, closeTo(1180.0, 0.01));

      final preview2 = await ds1.previewNextQuoteNumber();
      expect(preview2, isNot(equals(preview1)));

      // Verify raw Drift rows have valid UUIDs and timestamps
      final quoteRows = await db.getAllQuotes();
      expect(quoteRows, hasLength(1));
      expect(UuidGenerator.isValidUuidV4(quoteRows.first.uuid), isTrue);
      final itemRows = await db.getQuoteItemsForQuote(quoteRows.first.id);
      expect(itemRows, hasLength(1));
      expect(UuidGenerator.isValidUuidV4(itemRows.first.uuid), isTrue);

      // Re-create data source (simulating restart) and verify persisted data loads
      final ds2 = QuotesLocalDataSource(database: db, sharedPreferences: prefs);
      final loaded = await ds2.getQuotes();
      expect(loaded, hasLength(1));
      expect(loaded.first.client, equals('Kochi Retail Mart'));
      expect(loaded.first.number, equals(saved1.number));
      expect(loaded.first.items.single.name, equals('Thermal Paper Rolls'));
    });

    testWidgets('QuoteGenerationPage saves via CreateQuotePage to Drift and survives rebuild',
        (tester) async {
      tester.view.physicalSize = const Size(430, 932);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      await tester.pumpWidget(const MaterialApp(home: QuoteGenerationPage()));
      await tester.pumpAndSettle();

      expect(find.text('No quotes yet'), findsOneWidget);

      await tester.tap(find.text('New Quote'));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.widgetWithText(TextField, 'Select or enter client name'),
        'Malabar Cafe',
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.widgetWithText(OutlinedButton, 'Add item'));
      await tester.tap(find.widgetWithText(OutlinedButton, 'Add item'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Markers (₹150)'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Add to Quote'));
      await tester.tap(find.text('Add to Quote'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Save Quote'));
      await tester.pumpAndSettle();

      expect(find.text('Malabar Cafe'), findsOneWidget);

      // Unmount and recreate QuoteGenerationPage from scratch
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(const MaterialApp(home: QuoteGenerationPage()));
      await tester.pumpAndSettle();

      expect(find.text('Malabar Cafe'), findsOneWidget);
      expect(find.text('Open quote value · 1 quotations'), findsOneWidget);
    });
  });
}
