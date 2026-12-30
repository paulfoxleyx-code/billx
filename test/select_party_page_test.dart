import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/parties/data/datasources/parties_mock_datasource.dart';
import 'package:billx/features/parties/presentation/bloc/parties_bloc.dart';
import 'package:billx/features/parties/presentation/pages/select_party_page.dart';
import 'package:billx/features/quick_bill/domain/entities/customer_selection.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/pages/quick_counter_bill_page.dart';
import 'package:billx/features/quick_bill/presentation/widgets/customer_selection_card.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      partiesDataSourceParam: PartiesMockDataSource(initialParties: testParties),
    );
  });

  tearDown(() {});

  testWidgets('SelectPartyPage renders properly on Mobile (390 x 844) matching Figma', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: const MaterialApp(
          home: SelectPartyPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // 1. Header assertions
    expect(find.text('Select Party'), findsOneWidget);
    expect(find.text('Choose who you are billing'), findsOneWidget);
    expect(find.text('AV'), findsNothing);

    // 2. Search bar
    expect(find.text('Search name or phone'), findsOneWidget);

    // 3. Quick Sale Section
    expect(find.text('Quick Sale'), findsOneWidget);
    expect(find.text('Walk-in Customer'), findsOneWidget);

    // 4. Recent Customers Section
    expect(find.text('Recent Customers'), findsOneWidget);
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('+91 98765 43210'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('+91 98470 12345'), findsOneWidget);
    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('+91 98950 67890'), findsOneWidget);
    expect(find.text('Meera Stores'), findsOneWidget);
    expect(find.text('+91 94470 45678'), findsOneWidget);

    // 5. Initials badges
    expect(find.text('KT'), findsOneWidget);
    expect(find.text('RM'), findsOneWidget);
    expect(find.text('CM'), findsOneWidget);
    expect(find.text('MS'), findsOneWidget);

    // 6. Bottom Add new party CTA
    expect(find.text('Add new party'), findsOneWidget);
  });

  testWidgets('Search filters customers by name and phone query', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: const MaterialApp(
          home: SelectPartyPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Search by name "Rahul"
    await tester.enterText(find.byType(TextField), 'Rahul');
    await tester.pumpAndSettle();

    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('Kavya Traders'), findsNothing);

    // Search by phone "98950" (City Mart)
    await tester.enterText(find.byType(TextField), '98950');
    await tester.pumpAndSettle();

    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsNothing);
  });

  testWidgets('Tapping Walk-in Customer triggers onSelect with Walk-in', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    CustomerSelection? selected;

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: MaterialApp(
          home: SelectPartyPage(
            onSelect: (customer) => selected = customer,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Walk-in Customer'));
    await tester.pumpAndSettle();

    expect(selected, isNotNull);
    expect(selected!.name, 'Walk-in Customer');
    expect(selected!.isWalkIn, isTrue);
  });

  testWidgets('Tapping a customer tile triggers onSelect with that party', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    CustomerSelection? selected;

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: MaterialApp(
          home: SelectPartyPage(
            onSelect: (customer) => selected = customer,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kavya Traders'));
    await tester.pumpAndSettle();

    expect(selected, isNotNull);
    expect(selected!.name, 'Kavya Traders');
    expect(selected!.description, '+91 98765 43210');
    expect(selected!.isWalkIn, isFalse);
  });

  testWidgets('Tapping Add new party navigates to AddPartyPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: const MaterialApp(
          home: SelectPartyPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Add new party'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Add new party'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Add Party'), findsOneWidget);
    expect(find.text('Save a client for faster billing'), findsOneWidget);
  });

  testWidgets('SelectPartyPage renders properly on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: const MaterialApp(
          home: SelectPartyPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Select Party'), findsOneWidget);
    expect(find.text('Choose who you are billing'), findsOneWidget);
    expect(find.text('Walk-in Customer'), findsOneWidget);
    expect(find.text('Recent Customers'), findsOneWidget);
    expect(find.text('Add new party'), findsOneWidget);
  });

  testWidgets('QuickCounterBillPage customer card opens SelectPartyPage and updates selected party', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final quickBillBloc = InjectionContainer.createQuickBillBloc();
    final partiesBloc = InjectionContainer.createPartiesBloc();

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider<QuickBillBloc>.value(value: quickBillBloc),
          BlocProvider<PartiesBloc>.value(value: partiesBloc),
        ],
        child: const MaterialApp(
          home: QuickCounterBillPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Walk-in Customer'), findsOneWidget);

    // Tap Customer card to open SelectPartyPage
    await tester.tap(find.text('Walk-in Customer'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Now on SelectPartyPage
    expect(find.text('Select Party'), findsOneWidget);
    expect(find.text('Choose who you are billing'), findsOneWidget);

    // Tap Kavya Traders
    await tester.tap(find.text('Kavya Traders'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Returned to QuickCounterBillPage with updated customer!
    expect(find.text('Kavya Traders'), findsOneWidget);
  });

  testWidgets('SelectPartyPage when no parties exist hides search and recent customers', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    InjectionContainer.init(
      partiesDataSourceParam: PartiesMockDataSource(),
    );

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: const MaterialApp(
          home: SelectPartyPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Select Party'), findsOneWidget);
    expect(find.text('Choose who you are billing'), findsOneWidget);

    // Search bar and Recent Customers should NOT be visible when there are no saved parties
    expect(find.text('Search name or phone'), findsNothing);
    expect(find.text('Recent Customers'), findsNothing);
    expect(find.text('No matching customers found'), findsNothing);

    // Only Quick Sale (Walk-in Customer) and Add new party should be visible
    expect(find.text('Quick Sale'), findsOneWidget);
    expect(find.text('Walk-in Customer'), findsOneWidget);
    expect(find.text('Add new party'), findsOneWidget);
  });

  testWidgets('CustomerSelectionCard renders Change header link and swap icon button', (WidgetTester tester) async {
    bool tapped = false;
    const customer = CustomerSelection(
      id: 'walk_in',
      name: 'Walk-in Customer',
      description: 'No party selected • Cash sale',
      isWalkIn: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomerSelectionCard(
            customer: customer,
            onTap: () => tapped = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Customer'), findsOneWidget);
    expect(find.text('Walk-in Customer'), findsOneWidget);
    expect(find.text('No party selected • Cash sale'), findsOneWidget);
    expect(find.text('Change'), findsNWidgets(2)); // Header action link + Trailing pill
    expect(find.byIcon(Icons.swap_horiz_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.swap_horiz_rounded));
    await tester.pumpAndSettle();
    expect(tapped, isTrue);
  });
}
