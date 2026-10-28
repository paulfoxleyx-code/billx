import 'package:flutter_test/flutter_test.dart';
import 'package:billx/core/di/injection_container.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/products/data/datasources/catalog_json_loader.dart';
import 'package:billx/features/products/data/datasources/products_mock_datasource.dart';
import 'package:billx/features/products/data/models/product_item_model.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    InjectionContainer.init();
  });

  group('CategoryPattern JSON Tests', () {
    test('loads Grocery & Supermarket pattern with units, MRP, stock and subcategories from JSON', () async {
      final pattern = await CatalogJsonLoader.getPatternFor(
        businessType: BusinessType.vendor,
        category: 'Grocery & Supermarket',
      );

      expect(pattern.icon, '🌾');
      expect(pattern.isService, isFalse);
      expect(pattern.hasMrp, isTrue);
      expect(pattern.hasStock, isTrue);
      expect(pattern.hasDuration, isFalse);
      expect(pattern.units, contains('kg'));
      expect(pattern.units, contains('litre'));
      expect(pattern.subcategories, contains('Grains & Staples'));
      expect(pattern.subcategories, contains('Dairy & Eggs'));
      expect(pattern.suggestedIcons, contains('🌾'));
      expect(pattern.namePlaceholder, contains('Basmati'));
    });

    test('loads Mobile, Electronics & Computers pattern with device fields from JSON', () async {
      final pattern = await CatalogJsonLoader.getPatternFor(
        businessType: BusinessType.vendor,
        category: 'Mobile, Electronics & Computers',
      );

      expect(pattern.icon, '📱');
      expect(pattern.isService, isFalse);
      expect(pattern.hasMrp, isTrue);
      expect(pattern.hasStock, isTrue);
      expect(pattern.hasItemCode, isTrue);
      expect(pattern.units, contains('piece'));
      expect(pattern.units, contains('box'));
      expect(pattern.subcategories, contains('Chargers & Cables'));
      expect(pattern.suggestedIcons, contains('🔌'));
    });

    test('loads Salon, Spa & Personal Care services pattern with duration & specialist from JSON', () async {
      final pattern = await CatalogJsonLoader.getPatternFor(
        businessType: BusinessType.services,
        category: 'Salon, Spa & Personal Care',
      );

      expect(pattern.icon, '✂️');
      expect(pattern.isService, isTrue);
      expect(pattern.hasMrp, isFalse);
      expect(pattern.hasStock, isFalse);
      expect(pattern.hasDuration, isTrue);
      expect(pattern.durationOptions, contains(30));
      expect(pattern.durationOptions, contains(60));
      expect(pattern.hasSpecialist, isTrue);
      expect(pattern.units, contains('session'));
      expect(pattern.subcategories, contains('Hair Styling'));
      expect(pattern.suggestedIcons, contains('✂️'));
    });

    test('loads Clothing, Apparel & Footwear category pattern from JSON', () async {
      final pattern = await CatalogJsonLoader.getPatternFor(
        businessType: BusinessType.vendor,
        category: 'Clothing, Apparel & Footwear',
      );

      expect(pattern.icon, '👕');
      expect(pattern.isService, isFalse);
      expect(pattern.units, contains('piece'));
      expect(pattern.units, contains('pair'));
      expect(pattern.subcategories, contains("Men's Wear"));
      expect(pattern.suggestedIcons, contains('👗'));
    });
  });

  group('ProductsMockDataSource Dynamic Category Tests', () {
    test('user can dynamically add custom products to any category pattern', () async {
      final dataSource = ProductsMockDataSource();

      // Initially fetch grocery products
      final initialGrocery = await dataSource.getProducts(
        businessType: BusinessType.vendor,
        category: 'Grocery & Supermarket',
      );
      final initialCount = initialGrocery.length;

      // User adds custom product to Grocery
      const customGrocery = ProductItemModel(
        id: 'cust_gro_001',
        name: 'Kerala Matta Rice',
        price: 75.0,
        mrp: 85.0,
        unit: '1 kg',
        stockQuantity: 40,
        category: 'Grocery & Supermarket',
        subCategory: 'Grains & Staples',
        iconEmoji: '🌾',
      );

      await dataSource.addProduct(customGrocery);

      // Verify the added product is immediately present in Grocery products
      final updatedGrocery = await dataSource.getProducts(
        businessType: BusinessType.vendor,
        category: 'Grocery & Supermarket',
      );
      expect(updatedGrocery.length, initialCount + 1);
      expect(updatedGrocery.first.name, 'Kerala Matta Rice');
      expect(updatedGrocery.first.price, 75.0);
      expect(updatedGrocery.first.iconEmoji, '🌾');

      // User adds custom service to Salon
      const customService = ProductItemModel(
        id: 'cust_sal_001',
        name: 'Head Massage with Herbal Oil',
        price: 350.0,
        unit: 'session',
        stockQuantity: 999,
        category: 'Salon, Spa & Personal Care',
        subCategory: 'Hair Spa & Care',
        isService: true,
        durationMinutes: 30,
        specialist: 'Ayurvedic Therapist',
        iconEmoji: '💆',
      );

      await dataSource.addProduct(customService);

      final updatedServices = await dataSource.getProducts(
        businessType: BusinessType.services,
        category: 'Salon, Spa & Personal Care',
      );
      expect(updatedServices.first.name, 'Head Massage with Herbal Oil');
      expect(updatedServices.first.isService, isTrue);
      expect(updatedServices.first.durationMinutes, 30);
    });
  });
}
