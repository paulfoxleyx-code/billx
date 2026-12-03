import '../../../../core/config/feature_flags.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/services/barcode_validator.dart';
import '../models/product_item_model.dart';
import '../models/products_summary_model.dart';
import 'catalog_json_loader.dart';

abstract class ProductsDataSource {
  Future<List<ProductItemModel>> getProducts({
    BusinessType? businessType,
    String? category,
  });
  Future<ProductsSummaryModel> getProductsSummary({
    BusinessType? businessType,
    String? category,
  });
  Future<void> deleteProduct(String productId);
  Future<void> addProduct(ProductItemModel product);
  Future<void> updateProduct(ProductItemModel product);
  Future<ProductItemModel?> findActiveByBarcode(
    String barcode, {
    String? excludeProductId,
  });
  Future<GeneratedBarcode> generateBarcode({
    required BarcodeSettings settings,
    BarcodeType? typeOverride,
    String? excludeProductId,
  });
  Future<BulkBarcodeGenerationResult> generateMissingBarcodes({
    required BarcodeSettings settings,
    Set<String>? targetProductIds,
  });
}

class ProductsMockDataSource implements ProductsDataSource {
  static const List<ProductItemModel> _stationeryProducts = [
    ProductItemModel(
      id: 'prod_1',
      name: 'A4 Copier Paper',
      price: 400.0,
      unit: 'pack',
      stockQuantity: 42,
      category: 'Paper',
      itemCode: 'STA-01',
      iconEmoji: '📄',
    ),
    ProductItemModel(
      id: 'prod_2',
      name: 'Ballpoint Pens',
      price: 100.0,
      unit: 'box',
      stockQuantity: 120,
      category: 'Stationery',
      itemCode: 'STA-02',
      iconEmoji: '🖊️',
    ),
    ProductItemModel(
      id: 'prod_3',
      name: 'Hardbound Notebook',
      price: 85.0,
      unit: 'piece',
      stockQuantity: 68,
      category: 'Stationery',
      itemCode: 'STA-03',
      iconEmoji: '📓',
    ),
    ProductItemModel(
      id: 'prod_4',
      name: 'Packing Tape',
      price: 45.0,
      unit: 'roll',
      stockQuantity: 24,
      category: 'Other',
      itemCode: 'STA-04',
      iconEmoji: '📦',
    ),
    ProductItemModel(
      id: 'prod_5',
      name: 'Sticky Notes 3x3',
      price: 60.0,
      unit: 'pack',
      stockQuantity: 80,
      category: 'Stationery',
      itemCode: 'STA-05',
      iconEmoji: '📝',
    ),
    ProductItemModel(
      id: 'prod_6',
      name: 'Glossy Photo Paper',
      price: 320.0,
      unit: 'pack',
      stockQuantity: 35,
      category: 'Paper',
      itemCode: 'STA-06',
      iconEmoji: '🖨️',
    ),
    ProductItemModel(
      id: 'prod_7',
      name: 'Permanent Markers',
      price: 150.0,
      unit: 'set',
      stockQuantity: 50,
      category: 'Stationery',
      itemCode: 'STA-07',
      iconEmoji: '🖍️',
    ),
    ProductItemModel(
      id: 'prod_8',
      name: 'Bubble Wrap 50m',
      price: 450.0,
      unit: 'roll',
      stockQuantity: 15,
      category: 'Other',
      itemCode: 'STA-08',
      iconEmoji: '🫧',
    ),
  ];

  static const List<ProductItemModel> _groceryProducts = [
    ProductItemModel(
      id: 'gro_1',
      name: 'Daawat Basmati Rice',
      price: 180.0,
      mrp: 220.0,
      unit: '1 kg',
      stockQuantity: 50,
      category: 'Grocery & Supermarket',
      subCategory: 'Grains & Staples',
      itemCode: 'GRO-101',
      iconEmoji: '🌾',
      description: 'Aromatic aged long grain basmati rice',
    ),
    ProductItemModel(
      id: 'gro_2',
      name: 'Aashirvaad Chakki Atta',
      price: 245.0,
      mrp: 290.0,
      unit: '5 kg',
      stockQuantity: 35,
      category: 'Grocery & Supermarket',
      subCategory: 'Grains & Staples',
      itemCode: 'GRO-102',
      iconEmoji: '🌾',
      description: '100% whole wheat flour, rich in natural dietary fiber',
    ),
    ProductItemModel(
      id: 'gro_3',
      name: 'Tata Sampann Toor Dal',
      price: 160.0,
      mrp: 195.0,
      unit: '1 kg',
      stockQuantity: 40,
      category: 'Grocery & Supermarket',
      subCategory: 'Grains & Staples',
      itemCode: 'GRO-103',
      iconEmoji: '🥣',
      description: 'Unpolished protein-rich yellow dal without polish',
    ),
    ProductItemModel(
      id: 'gro_4',
      name: 'Madhur Pure Sugar',
      price: 52.0,
      mrp: 60.0,
      unit: '1 kg',
      stockQuantity: 75,
      category: 'Grocery & Supermarket',
      subCategory: 'Grains & Staples',
      itemCode: 'GRO-104',
      iconEmoji: '🍬',
      description: 'Sulphurless sparkling white refined sugar crystals',
    ),
    ProductItemModel(
      id: 'gro_5',
      name: 'Amul Taaza Fresh Milk',
      price: 72.0,
      mrp: 76.0,
      unit: '1 L',
      stockQuantity: 60,
      category: 'Grocery & Supermarket',
      subCategory: 'Dairy & Eggs',
      itemCode: 'GRO-201',
      iconEmoji: '🥛',
      description: 'Pasteurised homogenized toned milk with 3% fat',
    ),
    ProductItemModel(
      id: 'gro_6',
      name: 'Farm Fresh Brown Eggs',
      price: 84.0,
      mrp: 95.0,
      unit: 'Pack of 6',
      stockQuantity: 28,
      category: 'Grocery & Supermarket',
      subCategory: 'Dairy & Eggs',
      itemCode: 'GRO-202',
      iconEmoji: '🥚',
      description: 'Fresh farm naturally nutritious brown country eggs',
    ),
    ProductItemModel(
      id: 'gro_7',
      name: 'Amul Pasteurised Butter',
      price: 56.0,
      mrp: 60.0,
      unit: '100 g',
      stockQuantity: 45,
      category: 'Grocery & Supermarket',
      subCategory: 'Dairy & Eggs',
      itemCode: 'GRO-203',
      iconEmoji: '🧈',
      description: 'Pure creamy salted table butter made from fresh cream',
    ),
    ProductItemModel(
      id: 'gro_8',
      name: 'Fortune Refined Sunflower Oil',
      price: 145.0,
      mrp: 170.0,
      unit: '1 L',
      stockQuantity: 30,
      category: 'Grocery & Supermarket',
      subCategory: 'Oils & Spices',
      itemCode: 'GRO-301',
      iconEmoji: '🌻',
      description: 'Light healthy cooking oil enriched with vitamins A & D',
    ),
    ProductItemModel(
      id: 'gro_9',
      name: 'Tata Salt Vacuum Evaporated',
      price: 28.0,
      mrp: 30.0,
      unit: '1 kg',
      stockQuantity: 90,
      category: 'Grocery & Supermarket',
      subCategory: 'Oils & Spices',
      itemCode: 'GRO-302',
      iconEmoji: '🧂',
      description: 'Iodised table salt with vacuum evaporated purity',
    ),
    ProductItemModel(
      id: 'gro_10',
      name: 'Everest Pure Turmeric Powder',
      price: 65.0,
      mrp: 75.0,
      unit: '200 g',
      stockQuantity: 55,
      category: 'Grocery & Supermarket',
      subCategory: 'Oils & Spices',
      itemCode: 'GRO-303',
      iconEmoji: '🌶️',
      description: 'Golden aromatic natural curcumin turmeric',
    ),
    ProductItemModel(
      id: 'gro_11',
      name: 'Tata Tea Gold Leaf',
      price: 160.0,
      mrp: 190.0,
      unit: '500 g',
      stockQuantity: 42,
      category: 'Grocery & Supermarket',
      subCategory: 'Beverages & Snacks',
      itemCode: 'GRO-401',
      iconEmoji: '☕',
      description: 'Rich Assam CTC blend with long gently rolled leaves',
    ),
    ProductItemModel(
      id: 'gro_12',
      name: 'Nescafe Classic Instant Coffee',
      price: 185.0,
      mrp: 210.0,
      unit: '100 g',
      stockQuantity: 25,
      category: 'Grocery & Supermarket',
      subCategory: 'Beverages & Snacks',
      itemCode: 'GRO-402',
      iconEmoji: '🧋',
      description: '100% pure premium Robusta blend for signature aroma',
    ),
  ];

  static const List<ProductItemModel> _electronicsProducts = [
    ProductItemModel(
      id: 'elec_1',
      name: 'Samsung 25W USB-C Fast Charger',
      price: 1299.0,
      mrp: 1699.0,
      unit: 'piece',
      stockQuantity: 45,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Chargers & Cables',
      itemCode: 'ELEC-101',
      iconEmoji: '🔌',
      description: 'Super fast charging adapter with Type-C power delivery',
    ),
    ProductItemModel(
      id: 'elec_2',
      name: 'Boat Rockerz Bluetooth Earbuds',
      price: 1499.0,
      mrp: 2990.0,
      unit: 'piece',
      stockQuantity: 30,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Audio & Wearables',
      itemCode: 'ELEC-102',
      iconEmoji: '🎧',
      description: 'True wireless stereo earbuds with 42H playtime & low latency',
    ),
    ProductItemModel(
      id: 'elec_3',
      name: 'Mi 20000mAh Power Bank 3i',
      price: 2199.0,
      mrp: 2499.0,
      unit: 'piece',
      stockQuantity: 25,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Power & Batteries',
      itemCode: 'ELEC-103',
      iconEmoji: '🔋',
      description: 'Triple output port 18W fast charging power bank',
    ),
    ProductItemModel(
      id: 'elec_4',
      name: 'Logitech B170 Wireless Mouse',
      price: 595.0,
      mrp: 895.0,
      unit: 'piece',
      stockQuantity: 50,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Computer Peripherals',
      itemCode: 'ELEC-104',
      iconEmoji: '🖱️',
      description: '2.4 GHz wireless optical mouse with 12 months battery life',
    ),
    ProductItemModel(
      id: 'elec_5',
      name: 'SanDisk 128GB Ultra MicroSD Card',
      price: 849.0,
      mrp: 1400.0,
      unit: 'piece',
      stockQuantity: 60,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Storage & Memory',
      itemCode: 'ELEC-105',
      iconEmoji: '💾',
      description: 'Class 10 UHS-I micro SDXC memory card up to 140MB/s',
    ),
    ProductItemModel(
      id: 'elec_6',
      name: 'Type-C Braided Fast Cable 1.5m',
      price: 299.0,
      mrp: 599.0,
      unit: 'piece',
      stockQuantity: 80,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Chargers & Cables',
      itemCode: 'ELEC-106',
      iconEmoji: '🔌',
      description: 'Durable nylon braided 65W charging & data sync cable',
    ),
    ProductItemModel(
      id: 'elec_7',
      name: 'HP Wireless Multimedia Keyboard',
      price: 1150.0,
      mrp: 1599.0,
      unit: 'piece',
      stockQuantity: 20,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Computer Peripherals',
      itemCode: 'ELEC-107',
      iconEmoji: '⌨️',
      description: 'Spill-resistant slim full-size quiet key wireless keyboard',
    ),
    ProductItemModel(
      id: 'elec_8',
      name: '9H Tempered Glass Screen Guard',
      price: 199.0,
      mrp: 499.0,
      unit: 'piece',
      stockQuantity: 100,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Mobiles & Accessories',
      itemCode: 'ELEC-108',
      iconEmoji: '📱',
      description: 'Ultra-clear edge to edge shatterproof protective screen protector',
    ),
    ProductItemModel(
      id: 'elec_9',
      name: 'Noise ColorFit Smartwatch',
      price: 1999.0,
      mrp: 3999.0,
      unit: 'piece',
      stockQuantity: 22,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Audio & Wearables',
      itemCode: 'ELEC-109',
      iconEmoji: '⌚',
      description: '1.8-inch display Bluetooth calling smartwatch with SpO2 monitor',
    ),
    ProductItemModel(
      id: 'elec_10',
      name: 'Ergonomic Aluminum Laptop Stand',
      price: 999.0,
      mrp: 1899.0,
      unit: 'piece',
      stockQuantity: 18,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Computer Peripherals',
      itemCode: 'ELEC-110',
      iconEmoji: '💻',
      description: 'Adjustable height ventilated notebook desk riser holder',
    ),
    ProductItemModel(
      id: 'elec_11',
      name: '4-Port High Speed USB 3.0 Hub',
      price: 499.0,
      mrp: 899.0,
      unit: 'piece',
      stockQuantity: 35,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Computer Peripherals',
      itemCode: 'ELEC-111',
      iconEmoji: '🖨️',
      description: 'Slim multiport adapter with 5Gbps fast data transfer',
    ),
    ProductItemModel(
      id: 'elec_12',
      name: 'Shockproof Silicone Phone Case',
      price: 249.0,
      mrp: 499.0,
      unit: 'piece',
      stockQuantity: 70,
      category: 'Mobile, Electronics & Computers',
      subCategory: 'Mobiles & Accessories',
      itemCode: 'ELEC-112',
      iconEmoji: '🛡️',
      description: 'Anti-drop matte finish protective mobile phone back cover',
    ),
  ];

  static const List<ProductItemModel> _salonServices = [
    ProductItemModel(
      id: 'sal_1',
      name: 'Men\'s Classic Haircut & Style',
      price: 250.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Hair Styling',
      durationMinutes: 30,
      specialist: 'Senior Barber',
      itemCode: 'SAL-101',
      iconEmoji: '✂️',
      description: 'Precision scissors cut, hair wash, scalp tonic & blow dry styling',
    ),
    ProductItemModel(
      id: 'sal_2',
      name: 'Women\'s Layered Cut & Blow Dry',
      price: 650.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Hair Styling',
      durationMinutes: 45,
      specialist: 'Creative Stylist',
      itemCode: 'SAL-102',
      iconEmoji: '💇‍♀️',
      description: 'Customized layers, feather finish, split end trim & bouncy blow dry',
    ),
    ProductItemModel(
      id: 'sal_3',
      name: 'Beard Sculpting & Hot Towel Trim',
      price: 180.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Hair Styling',
      durationMinutes: 25,
      specialist: 'Grooming Specialist',
      itemCode: 'SAL-103',
      iconEmoji: '🧔',
      description: 'Razor-sharp contouring, hot towel herbal steam & nourishing beard oil',
    ),
    ProductItemModel(
      id: 'sal_4',
      name: 'Hydra-Glow Deep Cleanse Facial',
      price: 1200.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Facial & Skin',
      durationMinutes: 60,
      specialist: 'Aesthetician',
      itemCode: 'SAL-201',
      iconEmoji: '🧖‍♀️',
      description: 'Ultrasonic pore cleansing, hydra aqua peel, vitamin infusion & soothing mask',
    ),
    ProductItemModel(
      id: 'sal_5',
      name: 'Charcoal Detox Clean-up',
      price: 550.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Facial & Skin',
      durationMinutes: 35,
      specialist: 'Skin Therapist',
      itemCode: 'SAL-202',
      iconEmoji: '✨',
      description: 'Activated bamboo charcoal mask, deep blackhead extraction & herbal astringent',
    ),
    ProductItemModel(
      id: 'sal_6',
      name: 'Insta-Radiance 24K Gold Facial',
      price: 1800.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Facial & Skin',
      durationMinutes: 75,
      specialist: 'Senior Aesthetician',
      itemCode: 'SAL-203',
      iconEmoji: '🌟',
      description: '24k gold leaf facial massage, collagen firming therapy & radiant illumination pack',
    ),
    ProductItemModel(
      id: 'sal_7',
      name: 'Moroccan Argan Oil Hair Spa',
      price: 950.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Hair Spa & Care',
      durationMinutes: 50,
      specialist: 'Hair Therapist',
      itemCode: 'SAL-301',
      iconEmoji: '💆‍♂️',
      description: 'Deep conditioning cream bath, intensive scalp acupressure & micro-ozone steam',
    ),
    ProductItemModel(
      id: 'sal_8',
      name: 'Keratin Smooth Therapy',
      price: 2800.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Hair Spa & Care',
      durationMinutes: 90,
      specialist: 'Master Stylist',
      itemCode: 'SAL-302',
      iconEmoji: '💆‍♀️',
      description: 'Anti-frizz protein locking therapy providing silky mirror shine for 3 months',
    ),
    ProductItemModel(
      id: 'sal_9',
      name: 'Anti-Dandruff Scalp Treatment',
      price: 750.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Hair Spa & Care',
      durationMinutes: 40,
      specialist: 'Trichologist',
      itemCode: 'SAL-303',
      iconEmoji: '🌿',
      description: 'Tea tree purifying scrub, cooling menthol pack & high-frequency scalp stimulation',
    ),
    ProductItemModel(
      id: 'sal_10',
      name: 'Deluxe Pedicure & Foot Massage',
      price: 600.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Nail Care & Massage',
      durationMinutes: 45,
      specialist: 'Nail Artist',
      itemCode: 'SAL-401',
      iconEmoji: '💅',
      description: 'Aromatic sea salt soak, callous scraping, apricot scrub, nail shaping & foot massage',
    ),
    ProductItemModel(
      id: 'sal_11',
      name: 'Express Manicure & Gel Polish',
      price: 450.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Nail Care & Massage',
      durationMinutes: 30,
      specialist: 'Nail Artist',
      itemCode: 'SAL-402',
      iconEmoji: '💅',
      description: 'Cuticle trimming, nail buffing & chip-resistant UV gel polish of your choice',
    ),
    ProductItemModel(
      id: 'sal_12',
      name: 'Stress-Relief Head & Neck Massage',
      price: 350.0,
      unit: 'session',
      stockQuantity: 99,
      category: 'Salon, Spa & Personal Care',
      isService: true,
      subCategory: 'Nail Care & Massage',
      durationMinutes: 25,
      specialist: 'Massage Therapist',
      itemCode: 'SAL-403',
      iconEmoji: '💆',
      description: 'Warm herbal Brahmi oil therapy relieving tension from crown, neck and shoulders',
    ),
  ];

  static bool _enableDemoProducts = false;

  /// Controls whether hardcoded demo products are returned.
  /// Only active in debug/test builds; always false in release builds.
  static bool get enableDemoProducts =>
      !FeatureFlags.isReleaseBuild &&
      (_enableDemoProducts || FeatureFlags.enableDemoData);
  static set enableDemoProducts(bool value) {
    if (FeatureFlags.isReleaseBuild) return;
    _enableDemoProducts = value;
  }

  static List<ProductItemModel> get stationeryProducts =>
      List.unmodifiable(_stationeryProducts);
  static List<ProductItemModel> get groceryProducts =>
      List.unmodifiable(_groceryProducts);
  static List<ProductItemModel> get electronicsProducts =>
      List.unmodifiable(_electronicsProducts);
  static List<ProductItemModel> get salonServices =>
      List.unmodifiable(_salonServices);

  late final List<ProductItemModel> _products;
  final Map<String, List<ProductItemModel>> _categoryProductsMap = {};
  int _barcodeCounter = 0;

  ProductsMockDataSource() {
    _products = enableDemoProducts
        ? List<ProductItemModel>.from(_stationeryProducts)
        : <ProductItemModel>[];
  }

  @override
  Future<List<ProductItemModel>> getProducts({
    BusinessType? businessType,
    String? category,
  }) async {
    await Future.delayed(const Duration(milliseconds: 50));
    final catKey = category?.trim() ??
        (businessType == BusinessType.services
            ? 'Salon, Spa & Personal Care'
            : 'All');

    if (catKey == 'All') {
      if (!_categoryProductsMap.containsKey('All')) {
        _categoryProductsMap['All'] = List<ProductItemModel>.from(_products);
      }
      return List.unmodifiable(_categoryProductsMap['All']!);
    }

    if (!_categoryProductsMap.containsKey(catKey)) {
      List<ProductItemModel> loaded = await CatalogJsonLoader.getProducts(
        businessType: businessType,
        category: category,
      );

      // Fallback if asset loading is empty (only when demo products are enabled, e.g. tests)
      if (loaded.isEmpty && enableDemoProducts) {
        if (businessType == BusinessType.services ||
            category == 'Salon, Spa & Personal Care' ||
            category == 'Salon & Spa Services' ||
            category == 'Services') {
          loaded = _salonServices;
        } else if (category == 'Grocery & Supermarket') {
          loaded = _groceryProducts;
        } else if (category == 'Mobile, Electronics & Computers') {
          loaded = _electronicsProducts;
        } else {
          loaded = _stationeryProducts;
        }
      }
      _categoryProductsMap[catKey] = List<ProductItemModel>.from(loaded);
    }

    final matchingUserProducts = _products.where((p) =>
      p.category.toLowerCase().trim() == catKey.toLowerCase().trim() ||
      (p.subCategory?.toLowerCase().trim() == catKey.toLowerCase().trim()) ||
      (businessType == BusinessType.services && p.isService)
    ).toList();
    for (final up in matchingUserProducts) {
      if (!_categoryProductsMap[catKey]!.any((p) => p.id == up.id)) {
        _categoryProductsMap[catKey]!.insert(0, up);
      }
    }

    return List.unmodifiable(_categoryProductsMap[catKey]!);
  }

  @override
  Future<ProductsSummaryModel> getProductsSummary({
    BusinessType? businessType,
    String? category,
  }) async {
    await Future.delayed(const Duration(milliseconds: 50));
    final items = await getProducts(businessType: businessType, category: category);
    double totalStock = 0.0;
    final Map<String, int> counts = {'All': items.length};

    for (final p in items) {
      if (!p.isService) {
        totalStock += p.price * p.stockQuantity;
      }
      final sub = p.subCategory ?? p.category;
      if (sub.isNotEmpty) {
        counts[sub] = (counts[sub] ?? 0) + 1;
      }
    }

    return ProductsSummaryModel(
      totalStockValue: totalStock,
      totalProductsCount: items.length,
      categoryCounts: counts,
    );
  }

  @override
  Future<void> deleteProduct(String productId) async {
    await Future.delayed(const Duration(milliseconds: 50));
    for (final list in _categoryProductsMap.values) {
      list.removeWhere((p) => p.id == productId);
    }
    _products.removeWhere((p) => p.id == productId);
  }

  @override
  Future<void> addProduct(ProductItemModel product) async {
    await Future.delayed(const Duration(milliseconds: 50));
    await _ensureNoActiveDuplicateBarcode(product);
    final catKey = product.category.trim();
    if (_categoryProductsMap.containsKey(catKey)) {
      _categoryProductsMap[catKey]!.insert(0, product);
    } else {
      _categoryProductsMap[catKey] = [product];
    }
    if (_categoryProductsMap.containsKey('All') && catKey != 'All') {
      _categoryProductsMap['All']!.insert(0, product);
    }
    _products.insert(0, product);
  }

  @override
  Future<void> updateProduct(ProductItemModel product) async {
    await Future.delayed(const Duration(milliseconds: 50));
    await _ensureNoActiveDuplicateBarcode(product);
    for (final list in _categoryProductsMap.values) {
      final index = list.indexWhere((p) => p.id == product.id);
      if (index != -1) {
        list[index] = product;
      }
    }
    final index = _products.indexWhere((p) => p.id == product.id);
    if (index != -1) {
      _products[index] = product;
    }
  }

  Future<void> _ensureNoActiveDuplicateBarcode(ProductItemModel product) async {
    final code = product.barcode?.trim() ?? '';
    if (code.isEmpty) return;
    final conflict = await findActiveByBarcode(
      code,
      excludeProductId: product.id,
    );
    if (conflict != null) {
      throw DuplicateBarcodeException(
        barcode: code,
        existingProductId: conflict.id,
        existingProductName: conflict.name,
      );
    }
  }

  Map<String, ProductItemModel> _activeProductsById() {
    final byId = <String, ProductItemModel>{};
    for (final p in _products) {
      if (p.archivedAt == null) byId[p.id] = p;
    }
    for (final list in _categoryProductsMap.values) {
      for (final p in list) {
        if (p.archivedAt == null) byId.putIfAbsent(p.id, () => p);
      }
    }
    return byId;
  }

  @override
  Future<ProductItemModel?> findActiveByBarcode(
    String barcode, {
    String? excludeProductId,
  }) async {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return null;
    for (final p in _activeProductsById().values) {
      if (excludeProductId != null && p.id == excludeProductId) continue;
      if (p.barcode?.trim() == trimmed) {
        return p;
      }
    }
    return null;
  }

  @override
  Future<GeneratedBarcode> generateBarcode({
    required BarcodeSettings settings,
    BarcodeType? typeOverride,
    String? excludeProductId,
  }) async {
    final resolvedType = BarcodeValidator.resolveGeneratableType(
      typeOverride ?? settings.defaultType,
    );
    while (true) {
      _barcodeCounter++;
      final candidate = BarcodeValidator.buildGeneratedCode(
        type: resolvedType,
        code128Prefix: settings.code128Prefix,
        sequence: _barcodeCounter,
      );
      final conflict = await findActiveByBarcode(
        candidate,
        excludeProductId: excludeProductId,
      );
      if (conflict == null) {
        return GeneratedBarcode(value: candidate, type: resolvedType);
      }
    }
  }

  @override
  Future<BulkBarcodeGenerationResult> generateMissingBarcodes({
    required BarcodeSettings settings,
    Set<String>? targetProductIds,
  }) async {
    final active = _activeProductsById().values.toList();
    final updated = <ProductItemModel>[];
    for (final p in active) {
      if (p.isService) continue;
      if (p.barcode != null && p.barcode!.trim().isNotEmpty) continue;
      if (targetProductIds != null && !targetProductIds.contains(p.id)) {
        continue;
      }
      final generated = await generateBarcode(settings: settings);
      final updatedModel = ProductItemModel.fromEntity(
        p.copyWith(
          barcode: generated.value,
          barcodeType: generated.type.storageKey,
        ),
      );
      for (final list in _categoryProductsMap.values) {
        final idx = list.indexWhere((item) => item.id == p.id);
        if (idx != -1) list[idx] = updatedModel;
      }
      final idx = _products.indexWhere((item) => item.id == p.id);
      if (idx != -1) _products[idx] = updatedModel;
      updated.add(updatedModel);
    }
    return BulkBarcodeGenerationResult(
      updatedCount: updated.length,
      updatedProducts: updated,
    );
  }
}
