import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/parties/presentation/bloc/parties_bloc.dart';
import 'package:billx/features/parties/presentation/pages/parties_page.dart';
import 'package:billx/features/parties/presentation/pages/empty_parties_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onAddParty,
    VoidCallback? onAvatarTap,
    bool showBottomNav = false,
  }) {
    return MaterialApp(
      home: EmptyPartiesPage(
        onAddParty: onAddParty,
        onAvatarTap: onAvatarTap,
        showBottomNav: showBottomNav,
      ),
    );
  }

  testWidgets('EmptyPartiesPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('Keep your client details handy'), findsOneWidget);
    expect(find.text('YS'), findsOneWidget);

    // 2. Zero State Section
    expect(find.text('No clients yet'), findsOneWidget);
    expect(
      find.text('Add a party to save their phone number, billing address and payment terms.'),
      findsOneWidget,
    );

    // 3. Hint container
    expect(
      find.text('Outstanding balances will appear here when you create invoices.'),
      findsOneWidget,
    );

    // 4. Action button
    expect(find.text('+ Add Party'), findsOneWidget);
  });

  testWidgets('EmptyPartiesPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('Keep your client details handy'), findsOneWidget);
    expect(find.text('No clients yet'), findsOneWidget);
    expect(find.text('+ Add Party'), findsOneWidget);
  });

  testWidgets('Tapping + Add Party triggers onAddParty callback', (WidgetTester tester) async {
    bool addPartyTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onAddParty: () => addPartyTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Add Party'));
    await tester.pumpAndSettle();

    expect(addPartyTapped, isTrue);
  });

  testWidgets('Tapping avatar triggers onAvatarTap callback', (WidgetTester tester) async {
    bool avatarTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onAvatarTap: () => avatarTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('YS'));
    await tester.pumpAndSettle();

    expect(avatarTapped, isTrue);
  });

  testWidgets('EmptyPartiesPage renders bottom navigation bar when showBottomNav is true', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget(showBottomNav: true));
    await tester.pumpAndSettle();

    expect(find.text('Create Bill'), findsOneWidget);
    expect(find.text('Billing'), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('Parties'), findsNWidgets(2)); // Header and bottom nav item
    expect(find.text('Dashboard'), findsOneWidget);
  });

  testWidgets('PartiesPage with isZeroState: true renders EmptyPartiesPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<PartiesBloc>(
        create: (_) => InjectionContainer.createPartiesBloc(),
        child: const MaterialApp(
          home: PartiesPage(isZeroState: true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byType(EmptyPartiesPage), findsOneWidget);
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('Keep your client details handy'), findsOneWidget);
    expect(find.text('No clients yet'), findsOneWidget);
    expect(find.text('+ Add Party'), findsOneWidget);
  });
}
