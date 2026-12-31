import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/products_page.dart';
import 'package:billx/features/products/presentation/pages/empty_products_page.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildTestWidget({
    VoidCallback? onAddProduct,
    VoidCallback? onAvatarTap,
    bool showBottomNav = false,
  }) {
    return MaterialApp(
      home: EmptyProductsPage(
        onAddProduct: onAddProduct,
        onAvatarTap: onAvatarTap,
        showBottomNav: showBottomNav,
      ),
    );
  }

  testWidgets('EmptyProductsPage renders all Figma design elements on Mobile (390 x 844)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    // 1. Header
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('Start building your catalogue'), findsOneWidget);
    expect(find.text('YS'), findsOneWidget);

    // 2. Zero State Section
    expect(find.text('No products yet'), findsOneWidget);
    expect(
      find.text('Add your first product with its selling price, unit, tax rate and available stock.'),
      findsOneWidget,
    );

    // 3. Hint container
    expect(
      find.text('Save products once to reuse them on every bill.'),
      findsOneWidget,
    );

    // 4. Action button
    expect(find.text('+ Add Product'), findsOneWidget);
  });

  testWidgets('EmptyProductsPage renders adaptive layout on Tablet (820 x 1180)', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget());
    await tester.pumpAndSettle();

    expect(find.text('Products'), findsOneWidget);
    expect(find.text('Start building your catalogue'), findsOneWidget);
    expect(find.text('No products yet'), findsOneWidget);
    expect(find.text('+ Add Product'), findsOneWidget);
  });

  testWidgets('Tapping + Add Product triggers onAddProduct callback', (WidgetTester tester) async {
    bool addProductTapped = false;

    await tester.pumpWidget(
      buildTestWidget(
        onAddProduct: () => addProductTapped = true,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('+ Add Product'));
    await tester.pumpAndSettle();

    expect(addProductTapped, isTrue);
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

  testWidgets('EmptyProductsPage renders bottom navigation bar when showBottomNav is true', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(buildTestWidget(showBottomNav: true));
    await tester.pumpAndSettle();

    expect(find.text('Create Bill'), findsOneWidget);
    expect(find.text('Billing'), findsOneWidget);
    expect(find.text('Products'), findsNWidgets(2)); // Header and bottom nav item
    expect(find.text('Parties'), findsOneWidget);
    expect(find.text('Dashboard'), findsOneWidget);
  });

  testWidgets('ProductsPage with isZeroState: true renders EmptyProductsPage', (WidgetTester tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(() => tester.view.resetPhysicalSize());

    await tester.pumpWidget(
      BlocProvider<ProductsBloc>(
        create: (_) => InjectionContainer.createProductsBloc(),
        child: const MaterialApp(
          home: ProductsPage(isZeroState: true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(find.byType(EmptyProductsPage), findsOneWidget);
    expect(find.text('Products'), findsOneWidget);
    expect(find.text('Start building your catalogue'), findsOneWidget);
    expect(find.text('No products yet'), findsOneWidget);
    expect(find.text('+ Add Product'), findsOneWidget);
  });

  testWidgets('EmptyProductsPage renders Services mode when AccountBloc preference is services', (WidgetTester tester) async {
    final accountBloc = InjectionContainer.createAccountBloc();
    accountBloc.add(
      const SavePreferencesEvent(
        OnboardingPreferences(businessType: BusinessType.services),
      ),
    );

    await tester.pumpWidget(
      BlocProvider<AccountBloc>.value(
        value: accountBloc,
        child: const MaterialApp(
          home: EmptyProductsPage(showBottomNav: true),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 200));
    await tester.pumpAndSettle();

    expect(find.text('Services'), findsNWidgets(2)); // Header and bottom nav item
    expect(find.text('Start building your service catalogue'), findsOneWidget);
    expect(find.text('No services yet'), findsOneWidget);
    expect(find.text('+ Add Service'), findsOneWidget);
    expect(find.text('Save services once to reuse them on every bill.'), findsOneWidget);
  });
}
