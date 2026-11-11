import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/bloc/account_bloc.dart';
import 'package:billx/features/account/presentation/bloc/account_event.dart';
import 'package:billx/features/products/data/datasources/catalog_json_loader.dart';
import 'package:billx/features/products/data/models/product_item_model.dart';
import 'package:billx/features/products/domain/entities/product_item.dart';
import 'package:billx/features/products/presentation/bloc/products_bloc.dart';
import 'package:billx/features/products/presentation/pages/add_product_page.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUp(() {
    InjectionContainer.init();
  });

  group('ProductItem & ProductItemModel imagePath tests', () {
    test('ProductItem holds imagePath and copyWith works', () {
      const item = ProductItem(
        id: 'prod_1',
        name: 'Dining Table',
        price: 15000,
        unit: 'piece',
        stockQuantity: 5,
        category: 'Furniture',
        iconEmoji: '🪑',
        imagePath: '/path/to/table.jpg',
      );

      expect(item.imagePath, equals('/path/to/table.jpg'));
      expect(item.iconEmoji, equals('🪑'));

      final updated = item.copyWith(imagePath: '/path/to/new_table.jpg');
      expect(updated.imagePath, equals('/path/to/new_table.jpg'));
      expect(updated.name, equals('Dining Table'));
    });

    test('ProductItemModel serializes and deserializes imagePath', () {
      final model = ProductItemModel(
        id: 'prod_2',
        name: 'Web Dev Retainer',
        price: 50000,
        unit: 'project',
        stockQuantity: 1,
        category: 'IT, Creative, Freelance & Web',
        isService: true,
        iconEmoji: '💻',
        imagePath: '/path/to/mockup.png',
      );

      final json = model.toJson();
      expect(json['imagePath'], equals('/path/to/mockup.png'));
      expect(json['iconEmoji'], equals('💻'));

      final fromJson = ProductItemModel.fromJson(json);
      expect(fromJson.imagePath, equals('/path/to/mockup.png'));
      expect(fromJson.iconEmoji, equals('💻'));
    });

    test('CategoryPattern handles Furniture category fallback with tailored defaults', () {
      final pattern = CategoryPattern.fallback(
        categoryName: 'Furniture',
        isService: false,
      );

      expect(pattern.icon, equals('🛋️'));
      expect(pattern.isService, isFalse);
      expect(pattern.units, contains('set'));
      expect(pattern.suggestedIcons, contains('🪑'));
      expect(pattern.suggestedIcons, contains('🛋️'));
      expect(pattern.subcategories, contains('Living Room'));
    });
  });

  group('AddProductPage Visual Media Switcher tests', () {
    testWidgets('defaults to Photo mode for physical furniture category', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();
      accountBloc.add(
        SavePreferencesEvent(
          const OnboardingPreferences(
            businessType: BusinessType.vendor,
            businessCategory: 'Furniture',
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AccountBloc>.value(value: accountBloc),
              BlocProvider<ProductsBloc>(
                create: (_) => InjectionContainer.createProductsBloc(),
              ),
            ],
            child: const Scaffold(
              body: AddProductPage(
                category: 'Furniture',
                businessType: BusinessType.vendor,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify the Visual section headers
      expect(find.text('Product Visual (Photo / Icon)'), findsOneWidget);
      expect(find.text('Photo'), findsOneWidget);
      expect(find.text('Icon'), findsOneWidget);

      // In photo mode, live photo and gallery buttons are visible
      expect(find.text('Take Live Photo'), findsOneWidget);
      expect(find.text('Gallery'), findsOneWidget);

      // Tap Icon tab
      await tester.tap(find.text('Icon'));
      await tester.pumpAndSettle();

      expect(find.text('Active Selected Icon'), findsOneWidget);
    });

    testWidgets('defaults to Icon mode for service category', (tester) async {
      tester.view.physicalSize = const Size(1200, 2000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final accountBloc = InjectionContainer.createAccountBloc();
      accountBloc.add(
        SavePreferencesEvent(
          const OnboardingPreferences(
            businessType: BusinessType.services,
            businessCategory: 'IT, Creative, Freelance & Web',
          ),
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: MultiBlocProvider(
            providers: [
              BlocProvider<AccountBloc>.value(value: accountBloc),
              BlocProvider<ProductsBloc>(
                create: (_) => InjectionContainer.createProductsBloc(),
              ),
            ],
            child: const Scaffold(
              body: AddProductPage(
                category: 'IT, Creative, Freelance & Web',
                businessType: BusinessType.services,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // In service mode, it opens directly on Icon / Badge
      expect(find.text('Service Visual (Icon / Photo)'), findsOneWidget);
      expect(find.text('Active Selected Icon'), findsOneWidget);

      // Switching to Photo reveals camera & gallery buttons
      await tester.tap(find.text('Photo'));
      await tester.pumpAndSettle();

      expect(find.text('Take Live Photo'), findsOneWidget);
      expect(find.text('Gallery'), findsOneWidget);
    });
  });
}
