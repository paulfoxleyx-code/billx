import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:billx/main.dart';
import 'package:billx/core/di/injection_container.dart';

import 'package:billx/features/account/data/datasources/account_mock_datasource.dart';
import 'fixtures/user_fixtures.dart';

void main() {
  setUp(() {
    InjectionContainer.init(
      accountDataSourceParam: AccountMockDataSource(initialProfile: testAnanyaProfile),
    );
  });

  testWidgets('Renders properly on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.text('Add Products'), findsOneWidget);
    expect(find.text('Create Bill'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);

    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('New Sale'), findsOneWidget);
  });

  testWidgets('Renders properly on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Add Products'), findsOneWidget);

    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Ananya Stores'), findsOneWidget);
  });

  testWidgets('Renders properly on Desktop (1440 x 900)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(1440, 900);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(find.text('Add Products'), findsOneWidget);

    await tester.tap(find.text('Dashboard'));
    await tester.pumpAndSettle();

    expect(find.text('Ananya Stores'), findsOneWidget);
    expect(find.text('Device Status'), findsOneWidget);
  });

  testWidgets('NavigationRail does not overflow on small height viewports (844 x 260)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(844, 260);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(const BillXApp());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byType(NavigationRail), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
