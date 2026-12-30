import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/main.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/parties/data/datasources/parties_mock_datasource.dart';
import 'package:billx/features/parties/presentation/bloc/parties_bloc.dart';
import 'package:billx/features/parties/presentation/pages/parties_page.dart';
import 'package:billx/features/parties/presentation/pages/delete_party_page.dart';
import 'package:billx/features/parties/domain/entities/party_item.dart';

import 'fixtures/demo_test_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      partiesDataSourceParam: PartiesMockDataSource(initialParties: testParties),
    );
  });

  tearDown(() {});

  testWidgets('PartiesPage renders properly on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Tap the 'Parties' tab in the bottom dock (index 4)
    await tester.tap(find.byIcon(Icons.people_outline));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // 1. Header assertions
    expect(find.text('Parties'), findsAtLeast(1));
    expect(find.text('Clients & their balances'), findsOneWidget);
    expect(find.text('YS'), findsOneWidget);

    // 2. Hero balance figures
    expect(find.text('₹41,450'), findsOneWidget);
    expect(find.text('Total outstanding · 8 unpaid invoices'), findsOneWidget);

    // 3. Add Party CTA Button
    expect(find.text('Add Party'), findsOneWidget);

    // 4. Search Bar
    expect(find.text('Search name or phone number'), findsOneWidget);

    // 5. Parties from Figma screenshot
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('+91 98765 43210'), findsOneWidget);
    expect(find.text('Settled'), findsAtLeast(1));

    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('+91 98470 12345'), findsOneWidget);
    expect(find.text('₹2,150'), findsOneWidget);
    expect(find.text('Owes you'), findsAtLeast(1));

    expect(find.text('City Mart'), findsOneWidget);
    expect(find.text('+91 98950 67890'), findsOneWidget);
    expect(find.text('₹8,400'), findsOneWidget);
    expect(find.text('Overdue'), findsAtLeast(1));

    expect(find.text('Meera Stores'), findsOneWidget);
    expect(find.text('+91 94470 45678'), findsOneWidget);

    expect(find.text('Arun Kumar'), findsOneWidget);
    expect(find.text('+91 95670 12345'), findsOneWidget);
    expect(find.text('₹6,900'), findsOneWidget);

    await tester.tap(find.text('Rahul Menon'));
    await tester.pumpAndSettle();

    expect(find.text('Party Details'), findsOneWidget);
    expect(find.text('₹2,150'), findsOneWidget);
    expect(find.text('Outstanding balance'), findsOneWidget);
    expect(find.text('Owes you'), findsOneWidget);
    expect(find.text('+91 98470 12345'), findsOneWidget);
    expect(find.text('Client summary'), findsOneWidget);
    expect(find.text('Total billed'), findsOneWidget);
    expect(find.text('Transactions'), findsOneWidget);
    expect(find.text('No transactions yet'), findsOneWidget);
    expect(find.text('Edit Party'), findsOneWidget);
    expect(find.text('Record Payment'), findsOneWidget);

    await tester.tap(find.text('Edit Party'));
    await tester.pumpAndSettle();

    expect(find.text('Edit Party'), findsOneWidget);
    expect(find.text('Update client information'), findsOneWidget);
    expect(find.text('Party name'), findsOneWidget);
    expect(find.text('Rahul Menon'), findsOneWidget);
    expect(find.text('Mobile number'), findsOneWidget);
    expect(find.text('+91'), findsOneWidget);
    expect(find.text('98470 12345'), findsOneWidget);
    expect(find.text('Email'), findsOneWidget);
    expect(find.text('rahul@example.com'), findsOneWidget);
    expect(find.text('Billing address'), findsOneWidget);
    expect(find.text('Irinjalakuda, Kerala'), findsOneWidget);
    expect(find.text('PIN code'), findsOneWidget);
    expect(find.text('680121'), findsOneWidget);
    expect(find.text('GSTIN (optional)'), findsOneWidget);
    expect(find.text('Not registered'), findsOneWidget);
    expect(find.text('Payment terms'), findsOneWidget);
    expect(find.text('7 days'), findsOneWidget);
    expect(find.text('Save Party'), findsOneWidget);
  });

  testWidgets('Searching parties filters list in real-time', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: const MaterialApp(
          home: PartiesPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify initial parties present
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('City Mart'), findsOneWidget);

    // Type 'Kavya' into search bar
    await tester.enterText(find.byType(TextField), 'Kavya');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Only Kavya Traders should remain
    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('City Mart'), findsNothing);

    // Clear search
    await tester.enterText(find.byType(TextField), '');
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Kavya Traders'), findsOneWidget);
    expect(find.text('City Mart'), findsOneWidget);
  });

  testWidgets('PartiesPage renders properly on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: const MaterialApp(
          home: PartiesPage(),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify 2-column tablet layout
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('₹41,450'), findsOneWidget);
    expect(find.text('Add Party'), findsOneWidget);
    expect(find.text('Search name or phone number'), findsOneWidget);
    expect(find.textContaining('Client Directory ('), findsOneWidget);
    expect(find.text('Kavya Traders'), findsOneWidget);
  });

  testWidgets('DeletePartyPage blocks deletion while a balance is open', (WidgetTester tester) async {
    const party = PartyItem(
      id: 'party_rahul',
      name: 'Rahul Menon',
      phoneNumber: '+91 98470 12345',
      initials: 'RM',
      balance: 2150,
      status: PartyStatus.owesYou,
    );

    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const MaterialApp(home: DeletePartyPage(party: party)));
    await tester.pumpAndSettle();

    expect(find.text('Delete Party'), findsOneWidget);
    expect(find.text('Review before deleting'), findsOneWidget);
    expect(find.text('₹2,150'), findsOneWidget);
    expect(find.text('Unpaid balance'), findsOneWidget);
    expect(find.text('This party has an open balance'), findsOneWidget);
    expect(find.text('Settle or resolve open invoices before deleting this client. Invoice records remain available in Billing.'), findsOneWidget);
    expect(find.text('View open invoice'), findsOneWidget);
    expect(find.text('Rahul Menon has not been deleted.'), findsOneWidget);
    expect(find.text('Keep Party'), findsOneWidget);
  });
}
