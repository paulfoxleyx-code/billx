import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/quote_data.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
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

  const sampleQuotes = [
    QuoteData(
      client: 'Acme Supermarket',
      number: 'QT-2026-001',
      validity: '30 Nov',
      amount: '₹5,000',
      status: 'Sent',
      totalValue: 5000.0,
    ),
    QuoteData(
      client: 'Zenith Logistics',
      number: 'QT-2026-002',
      validity: '15 Dec',
      amount: '₹12,500',
      status: 'Accepted',
      totalValue: 12500.0,
    ),
  ];

  group('QuoteGenerationPage Empty State & Search Visibility', () {
    testWidgets('Empty state hides search bar and displays No quotes yet', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const QuoteGenerationPage()));
      await tester.pumpAndSettle();

      // Header is visible
      expect(find.text('Quote Generation'), findsOneWidget);
      expect(find.text('₹0'), findsOneWidget);
      expect(find.text('Open quote value · 0 quotations'), findsOneWidget);

      // Search bar is NOT rendered when there are no quotes
      expect(find.text('Search quotations'), findsNothing);
      expect(find.byType(TextField), findsNothing);

      // Empty state message is shown
      expect(find.text('No quotes yet'), findsOneWidget);
      expect(find.text('Create your first quotation to get started'), findsOneWidget);

      // New Quote action button is present
      expect(find.text('New Quote'), findsOneWidget);
    });

    testWidgets('Populated state displays search bar and supports search filtering', (tester) async {
      await tester.pumpWidget(createWidgetUnderTest(const QuoteGenerationPage(initialQuotes: sampleQuotes)));
      await tester.pumpAndSettle();

      // Search bar IS rendered when quotes exist
      expect(find.text('Search quotations'), findsOneWidget);
      expect(find.byType(TextField), findsOneWidget);
      expect(find.text('No quotes yet'), findsNothing);

      // Both quotes initially visible
      expect(find.text('Acme Supermarket'), findsOneWidget);
      expect(find.text('Zenith Logistics'), findsOneWidget);

      // Search for 'Acme'
      await tester.enterText(find.byType(TextField), 'Acme');
      await tester.pumpAndSettle();

      expect(find.text('Acme Supermarket'), findsOneWidget);
      expect(find.text('Zenith Logistics'), findsNothing);

      // Search for nonexistent quote
      await tester.enterText(find.byType(TextField), 'Nonexistent Query');
      await tester.pumpAndSettle();

      expect(find.text('Acme Supermarket'), findsNothing);
      expect(find.text('Zenith Logistics'), findsNothing);
      expect(find.text('No quotations found'), findsOneWidget);
    });
  });
}

