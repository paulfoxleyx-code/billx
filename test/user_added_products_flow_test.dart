import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/pages/add_products_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    ProductsMockDataSource.enableDemoProducts = false;
    InjectionContainer.init();
  });

  Widget buildApp() {
    return MultiBlocProvider(
      providers: [
        BlocProvider<QuickBillBloc>(
          create: (_) => InjectionContainer.createQuickBillBloc(),
        ),
        BlocProvider<ProductsBloc>(
          create: (_) => InjectionContainer.createProductsBloc(),
        ),
        BlocProvider<AccountBloc>(
          create: (_) => InjectionContainer.createAccountBloc(),
        ),
      ],
      child: const MaterialApp(
        home: AddProductsPage(
          initialBusinessType: BusinessType.vendor,
          initialCategory: 'Grocery & Supermarket',
        ),
      ),
    );
  }

  testWidgets(
    'Real user mode: Starts with 0 hardcoded items, shows empty state with Add Product button, and displays only user-added products',
    (tester) async {
      tester.view.physicalSize = const Size(1180, 820); // Tablet landscape
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(buildApp());
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // 1. Verify NO hardcoded demo items appear
      expect(find.text('Daawat Basmati Rice'), findsNothing);
      expect(find.text('Aashirvaad Chakki Atta'), findsNothing);
      expect(find.text('Tata Sampann Toor Dal'), findsNothing);

      // 2. Verify Empty State card is displayed
      expect(find.text('No Products Added Yet'), findsOneWidget);
      expect(find.text('Only products you add will appear here. Tap below to create your product catalogue.'), findsOneWidget);

      // 3. Verify "+ Add Product" buttons exist (in top bar & empty state)
      expect(find.text('Add Product'), findsWidgets);

      // 4. Tap the Add Product button to navigate to AddProductPage
      await tester.tap(find.text('Add Product').first);
      await tester.pumpAndSettle();

      expect(find.byType(AddProductPage), findsOneWidget);
      expect(find.text('Save & Start Sale'), findsOneWidget);

      // 5. Fill out custom user product
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), 'My Organic Farm Apples');
      await tester.enterText(fields.at(2), '180');
      await tester.pumpAndSettle();

      // Save product
      await tester.tap(find.text('Save & Start Sale'));
      await tester.pumpAndSettle();

      // 6. Returned to AddProductsPage
      expect(find.byType(AddProductsPage), findsOneWidget);

      // 7. Verify ONLY the user added product is listed!
      expect(find.text('My Organic Farm Apples'), findsOneWidget);
      expect(find.text('₹ 180'), findsOneWidget);

      // Still NO hardcoded items
      expect(find.text('Daawat Basmati Rice'), findsNothing);
      expect(find.text('Aashirvaad Chakki Atta'), findsNothing);
    },
  );
}
