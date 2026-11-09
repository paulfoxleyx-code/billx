import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/parties/data/datasources/parties_mock_datasource.dart';
import 'package:billx/features/parties/presentation/bloc/parties_bloc.dart';
import 'package:billx/features/parties/presentation/pages/parties_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    PartiesMockDataSource.enableDemoParties = false;
    InjectionContainer.init();
  });

  tearDown(() {
    PartiesMockDataSource.enableDemoParties = false;
  });

  Widget buildApp() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<PartiesBloc>(
          create: (_) => InjectionContainer.createPartiesBloc(),
        ),
        BlocProvider<AccountBloc>(
          create: (_) => InjectionContainer.createAccountBloc(),
        ),
      ],
      child: const MaterialApp(
        home: PartiesPage(),
      ),
    );
  }

  testWidgets(
    'Real user mode: Starts with 0 hardcoded parties, shows empty state with Add Party button, and displays only user-added parties',
    (tester) async {
      tester.view.physicalSize = const Size(1180, 820); // Tablet landscape
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // 1. Verify 0 hardcoded parties initially
      expect(find.text('Kavya Traders'), findsNothing);
      expect(find.text('Rahul Menon'), findsNothing);
      expect(find.text('City Mart'), findsNothing);
      expect(find.text('₹41,450'), findsNothing);

      // 2. Verify clean empty state is displayed
      expect(find.text('No clients yet'), findsOneWidget);
      expect(
        find.text(
          'Add a party to save their phone number, billing address and payment terms.',
        ),
        findsOneWidget,
      );
      expect(find.text('+ Add Party'), findsOneWidget);

      // 3. Tap '+ Add Party'
      await tester.tap(find.text('+ Add Party'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Form is open
      expect(find.text('Save a client for faster billing'), findsOneWidget);

      // 4. Fill in user party details
      await tester.enterText(
        find.byType(TextField).at(0),
        'Acme Global Solutions',
      );
      await tester.enterText(
        find.byType(TextField).at(2),
        '9876543210',
      );
      await tester.pumpAndSettle();

      // 5. Save party
      await tester.tap(find.text('Save Party'));
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // 6. Verify only user-added party is visible now
      expect(find.text('Acme Global Solutions'), findsOneWidget);
      expect(find.text('No clients yet'), findsNothing);
      expect(find.text('Kavya Traders'), findsNothing);
    },
  );
}
