import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/main.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/parties/presentation/bloc/parties_bloc.dart';
import 'package:billx/features/parties/presentation/bloc/parties_state.dart';
import 'package:billx/features/parties/presentation/pages/add_party_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  testWidgets('AddPartyPage renders properly on Mobile (390 x 844) matching Figma', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: const MaterialApp(
          home: AddPartyPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // 1. Header assertions
    expect(find.text('Add Party'), findsOneWidget);
    expect(find.text('Save a client for faster billing'), findsOneWidget);
    expect(find.text('AV'), findsOneWidget);

    // 2. Field labels
    expect(find.text('Party name'), findsOneWidget);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('Business address (optional)'), findsOneWidget);
    expect(find.text('GSTIN (optional)'), findsOneWidget);
    expect(find.text('Opening balance (optional)'), findsOneWidget);

    // 3. Placeholders / hints
    expect(find.text('e.g. Kavya Traders'), findsOneWidget);
    expect(find.text('Enter 10-digit number'), findsOneWidget);
    expect(find.text('Street, city and PIN code'), findsOneWidget);
    expect(find.text('Enter GSTIN'), findsOneWidget);
    expect(find.text('₹0.00'), findsOneWidget);

    // 4. Helper text
    expect(find.text('Use ₹0 for clients with no pending balance.'), findsOneWidget);

    // 5. Action Buttons
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Save Party'), findsOneWidget);
  });

  testWidgets('Submitting form with valid data saves party and pops', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final partiesBloc = InjectionContainer.createPartiesBloc();

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>.value(
        value: partiesBloc,
        child: const MaterialApp(
          home: AddPartyPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Try saving empty -> shows validation error
    await tester.tap(find.text('Save Party'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter party name'), findsOneWidget);

    // Enter name
    await tester.enterText(find.byType(TextField).at(0), 'Zenith Corporation');
    await tester.pumpAndSettle();

    // Try saving without phone -> shows validation error
    await tester.tap(find.text('Save Party'));
    await tester.pumpAndSettle();
    expect(find.text('Please enter mobile number'), findsOneWidget);

    // Enter phone
    await tester.enterText(find.byType(TextField).at(1), '9876500000');
    await tester.pumpAndSettle();

    // Enter opening balance
    await tester.enterText(find.byType(TextField).at(4), '5400');
    await tester.pumpAndSettle();

    // Save Party
    await tester.tap(find.text('Save Party'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify state in bloc has new party
    expect(partiesBloc.state, isA<PartiesLoadedState>());
    final state = partiesBloc.state as PartiesLoadedState;
    expect(state.allParties.any((p) => p.name == 'Zenith Corporation'), isTrue);
  });

  testWidgets('AddPartyPage renders properly on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: const MaterialApp(
          home: AddPartyPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Add Party'), findsOneWidget);
    expect(find.text('Save a client for faster billing'), findsOneWidget);
    expect(find.text('Party name'), findsOneWidget);
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Save Party'), findsOneWidget);
  });

  testWidgets('Navigating from PartiesPage to AddPartyPage and canceling works', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Navigate to Parties tab
    await tester.tap(find.byIcon(Icons.people_outline));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Clients & their balances'), findsOneWidget);

    // Tap '+ Add Party'
    await tester.tap(find.text('Add Party'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Now on AddPartyPage
    expect(find.text('Save a client for faster billing'), findsOneWidget);

    // Tap Cancel
    await tester.tap(find.text('Cancel'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Returned to PartiesPage
    expect(find.text('Clients & their balances'), findsOneWidget);
  });

  testWidgets('Changing country in phone field dynamically updates tax identifier label and hint', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    final partiesBloc = InjectionContainer.createPartiesBloc();

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>.value(
        value: partiesBloc,
        child: const MaterialApp(
          home: AddPartyPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Default is India -> GSTIN
    expect(find.text('GSTIN (optional)'), findsOneWidget);
    expect(find.text('Enter GSTIN'), findsOneWidget);

    // Tap country code picker (+91)
    await tester.tap(find.text('+91'));
    await tester.pumpAndSettle();

    // In the country picker dialog, search for United Arab Emirates
    final searchFinder = find.byType(TextField).last;
    await tester.enterText(searchFinder, 'United Arab Emirates');
    await tester.pumpAndSettle();

    // Tap the UAE item
    await tester.tap(find.widgetWithText(ListTile, 'United Arab Emirates'));
    await tester.pumpAndSettle();

    // Verify tax field updated to TRN
    expect(find.text('TRN (optional)'), findsOneWidget);
    expect(find.text('Enter TRN'), findsOneWidget);
    expect(find.text('+971'), findsOneWidget);

    // Now change to United States
    await tester.tap(find.text('+971'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).last, 'United States');
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ListTile, 'United States'));
    await tester.pumpAndSettle();

    // Verify tax field updated to EIN / State Tax ID
    expect(find.text('EIN / State Tax ID (optional)'), findsOneWidget);
    expect(find.text('Enter EIN or State Tax ID'), findsOneWidget);
    expect(find.text('+1'), findsWidgets);

    // Enter details and save
    await tester.enterText(find.byType(TextField).at(0), 'Global Client LLC');
    await tester.enterText(find.byType(TextField).at(1), '5551234567');
    await tester.enterText(find.byType(TextField).at(3), '12-3456789');
    await tester.pumpAndSettle();

    await tester.tap(find.text('Save Party'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    final state = partiesBloc.state as PartiesLoadedState;
    final savedParty = state.allParties.firstWhere((p) => p.name == 'Global Client LLC');
    expect(savedParty.phoneNumber, contains('+1'));
    expect(savedParty.gstin, '12-3456789');
  });
}

