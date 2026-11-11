import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/products/data/datasources/catalog_json_loader.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:billx/features/quick_bill/domain/entities/quick_bill_category.dart';
import 'package:billx/features/quick_bill/presentation/bloc/quick_bill_bloc.dart';
import 'package:billx/features/quick_bill/presentation/pages/category_products_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  Widget buildAppWithAccount({
    required Widget child,
    BusinessType businessType = BusinessType.services,
    String category = 'IT, Creative, Freelance & Web',
  }) {
    final accountBloc = InjectionContainer.createAccountBloc();
    accountBloc.add(
      SavePreferencesEvent(
        OnboardingPreferences(
          businessType: businessType,
          businessCategory: category,
          isOnboardingCompleted: true,
        ),
      ),
    );

    return MultiBlocProvider(
      providers: [
        BlocProvider<AccountBloc>.value(value: accountBloc),
        BlocProvider<ProductsBloc>(
          create: (_) => InjectionContainer.createProductsBloc(),
        ),
        BlocProvider<QuickBillBloc>(
          create: (_) => InjectionContainer.createQuickBillBloc(),
        ),
      ],
      child: MaterialApp(home: child),
    );
  }

  group('CatalogJsonLoader pattern resolution', () {
    test(
      'resolves Web Development under services as Service Pattern',
      () async {
        final pattern = await CatalogJsonLoader.getPatternFor(
          businessType: BusinessType.services,
          category: 'Web Development',
        );

        expect(pattern.isService, isTrue);
        expect(pattern.icon, '💻');
        expect(pattern.nameLabel, 'Project / Deliverable name');
        expect(pattern.priceLabel, 'Project / Hourly rate (₹)');
        expect(pattern.hasStock, isFalse);
        expect(pattern.hasMrp, isFalse);
        expect(pattern.hasItemCode, isFalse);
        expect(pattern.hasSpecialist, isTrue);
        expect(pattern.specialistLabel, 'Role / Lead');
        expect(pattern.hasDuration, isTrue);
        expect(pattern.units, contains('project'));
      },
    );
  });

  group('AddProductPage for Web Development', () {
    testWidgets('renders Add Service on mobile (390x844)', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        buildAppWithAccount(
          child: const AddProductPage(
            category: 'Web Development',
            businessType: BusinessType.services,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Mobile header
      expect(find.text('Add Service'), findsOneWidget);
      expect(find.text('Adding to 💻 Web Development'), findsOneWidget);
      expect(
        find.text('Tailored service configuration for Web Development'),
        findsOneWidget,
      );

      // Service labels
      expect(find.text('Project / Deliverable name'), findsOneWidget);
      expect(find.text('Project / Hourly rate (₹)'), findsOneWidget);
      expect(find.text('Role / Lead'), findsOneWidget);

      // Stock and barcode hidden
      expect(find.text('Opening stock'), findsNothing);
      expect(find.text('Scan barcode to fill name and unit'), findsNothing);
      expect(
        find.text('Auto-fill with AI Vision (Photo / Prompt)'),
        findsNothing,
      );
    });

    testWidgets('renders Add Service on tablet (820x1180)', (tester) async {
      tester.view.physicalSize = const Size(820, 1180);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(
        buildAppWithAccount(
          child: const AddProductPage(
            category: 'Web Development',
            businessType: BusinessType.services,
          ),
        ),
      );
      await tester.pump(const Duration(milliseconds: 300));
      await tester.pumpAndSettle();

      // Tablet AppBar & form
      expect(find.text('Add Service'), findsOneWidget);
      expect(
        find.text('Tailored service configuration for Web Development'),
        findsOneWidget,
      );
      expect(find.text('Project / Deliverable name'), findsOneWidget);
      expect(find.text('Project / Hourly rate (₹)'), findsOneWidget);

      // Stock hidden on tablet
      expect(find.text('Opening stock'), findsNothing);
    });

    testWidgets(
      'resolves Service Pattern even when businessType is omitted if AccountBloc is services',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        await tester.pumpWidget(
          buildAppWithAccount(
            businessType: BusinessType.services,
            category: 'IT, Creative, Freelance & Web',
            child: const AddProductPage(category: 'Web Development'),
          ),
        );
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        expect(find.text('Add Service'), findsOneWidget);
        expect(find.text('Project / Deliverable name'), findsOneWidget);
        expect(find.text('Opening stock'), findsNothing);
      },
    );
  });

  group('CategoryProductsPage for Services', () {
    testWidgets(
      'shows Add Service tooltip, empty state, and navigates to Add Service',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        const category = QuickBillCategoryItem(
          id: 'it_web',
          title: 'Web Development',
          iconEmoji: '💻',
          backgroundColor: Color(0xFFEFF6FF),
          filterKey: 'Web Development',
          subCategories: ['All', 'Frontend', 'Backend'],
        );

        await tester.pumpWidget(
          buildAppWithAccount(
            businessType: BusinessType.services,
            child: const CategoryProductsPage(
              category: category,
              businessType: BusinessType.services,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Empty state mentions service
        expect(find.text('No services in this category yet'), findsOneWidget);
        expect(
          find.text('Only services you add will be shown here.'),
          findsOneWidget,
        );
        expect(find.text('Add Service to this Category'), findsOneWidget);

        // Tap Add Service button to navigate
        await tester.tap(find.text('Add Service to this Category'));
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pumpAndSettle();

        // AddProductPage opens in Service mode!
        expect(find.byType(AddProductPage), findsOneWidget);
        expect(find.text('Add Service'), findsOneWidget);
        expect(find.text('Project / Deliverable name'), findsOneWidget);
      },
    );
  });
}
