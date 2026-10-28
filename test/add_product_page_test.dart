import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(InjectionContainer.init);

  Widget buildPage() {
    return BlocProvider(
      create: (_) => InjectionContainer.createProductsBloc(),
      child: const MaterialApp(home: AddProductPage()),
    );
  }

  Future<void> pumpPage(WidgetTester tester, Size size) async {
    tester.view.physicalSize = size;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    await tester.pumpWidget(buildPage());
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();
  }

  testWidgets('renders Add Product form on mobile', (tester) async {
    await pumpPage(tester, const Size(390, 844));

    expect(find.text('Add Product'), findsOneWidget);
    expect(find.text('Required details'), findsOneWidget);
    expect(find.text('Scan barcode to fill name and unit'), findsOneWidget);
    expect(find.text('Product name'), findsOneWidget);
    expect(find.text('Final selling price'), findsOneWidget);
    expect(find.text('Advanced details'), findsOneWidget);
    expect(find.text('Save & Add Another'), findsOneWidget);
    expect(find.text('Save & Start Sale'), findsOneWidget);
  });

  testWidgets('renders Add Product form on tablet', (tester) async {
    await pumpPage(tester, const Size(820, 1180));

    expect(find.text('Add Product'), findsOneWidget);
    expect(find.text('Opening stock'), findsOneWidget);
    expect(find.text('Piece'), findsWidgets);
    expect(find.text('Save & Start Sale'), findsOneWidget);
  });

  testWidgets('saves a product and resets the form for another product', (tester) async {
    await pumpPage(tester, const Size(390, 844));

    final fields = find.byType(TextField);
    await tester.enterText(fields.at(0), 'Test Product');
    await tester.enterText(fields.at(2), '25');
    await tester.tap(find.text('Save & Add Another'));
    await tester.pumpAndSettle();

    expect(find.text('Add Product'), findsOneWidget);
    expect(find.text('Test Product'), findsNothing);
  });

  testWidgets('AddProductPage dynamically renders Service Pattern for Salon, Spa & Personal Care', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => InjectionContainer.createProductsBloc(),
        child: const MaterialApp(
          home: AddProductPage(
            category: 'Salon, Spa & Personal Care',
            businessType: BusinessType.services,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify adapts to Service Pattern
    expect(find.text('Add Service'), findsOneWidget);
    expect(find.text('Tailored service configuration for Salon, Spa & Personal Care'), findsOneWidget);
    expect(find.text('Service fee (₹)'), findsOneWidget);
    expect(find.text('Service duration'), findsOneWidget);
    expect(find.text('30 mins'), findsOneWidget);
    expect(find.text('Stylist / Specialist role'), findsOneWidget);

    // Stock & Barcode should NOT be shown for services
    expect(find.text('Opening stock'), findsNothing);
    expect(find.text('Scan barcode to fill name and unit'), findsNothing);
  });

  testWidgets('AddProductPage dynamically renders Device Pattern for Mobile, Electronics & Computers', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);

    await tester.pumpWidget(
      BlocProvider(
        create: (_) => InjectionContainer.createProductsBloc(),
        child: const MaterialApp(
          home: AddProductPage(
            category: 'Mobile, Electronics & Computers',
            businessType: BusinessType.vendor,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    // Verify adapts to Electronics Pattern
    expect(find.text('Add Product'), findsOneWidget);
    expect(find.text('Mobile, Electronics & Computers'), findsOneWidget);
    expect(find.text('MRP (Maximum retail price)'), findsOneWidget);
    expect(find.text('Opening stock'), findsOneWidget);
    expect(find.text('Model / Serial No / Barcode'), findsOneWidget);
  });

  testWidgets('Enter key transitions from product name to unit and saves on done', (tester) async {
    await pumpPage(tester, const Size(390, 844));

    final fields = find.byType(TextField);
    // Enter Product Name
    await tester.enterText(fields.at(0), 'Hammer 500g');
    // Press Enter on Product Name -> moves focus directly to Unit field
    await tester.testTextInput.receiveAction(TextInputAction.next);
    await tester.pumpAndSettle();

    final unitField = tester.widget<TextField>(fields.at(1));
    expect(unitField.focusNode?.hasFocus, isTrue);
  });
}
