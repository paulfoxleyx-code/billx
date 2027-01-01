import 'package:flutter/material.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../data/datasources/catalog_categories_datasource.dart';
import 'catalog_category_models.dart';

/// Represents a single subcategory entry linked to a parent [catId] and carrying its own [image].
class QuickBillSubCategoryItem {
  final int subCatId;
  final int catId;
  final String name;
  final String image;

  const QuickBillSubCategoryItem({
    required this.subCatId,
    required this.catId,
    required this.name,
    required this.image,
  });
}

/// Represents a single category item within a 4-column quick bill category section.
class QuickBillCategoryItem {
  final String id;
  final int? catId;
  final String title;
  final String iconEmoji;
  final String? categoryImage;
  final Color backgroundColor;
  final String filterKey;
  final List<String> subCategories;
  final List<QuickBillSubCategoryItem> subCategoryItems;
  final String? badge;

  const QuickBillCategoryItem({
    required this.id,
    this.catId,
    required this.title,
    required this.iconEmoji,
    this.categoryImage,
    required this.backgroundColor,
    required this.filterKey,
    this.subCategories = const ['All'],
    this.subCategoryItems = const [],
    this.badge,
  });

  /// Effective category image string (prefers JSON [categoryImage] over [iconEmoji]).
  String get effectiveImage {
    final img = categoryImage?.trim();
    if (img != null && img.isNotEmpty) return img;
    return iconEmoji;
  }

  /// Resolves the image string for a given [subCategoryName] from [subCategoryItems].
  /// Returns empty string when a custom subcategory explicitly has no image.
  String subCategoryImageFor(String subCategoryName) {
    final lower = subCategoryName.toLowerCase().trim();
    if (lower == 'all') {
      return effectiveImage;
    }
    if (subCategoryItems.isNotEmpty) {
      for (final sub in subCategoryItems) {
        if (sub.name.toLowerCase().trim() == lower) {
          return sub.image;
        }
      }
    }
    return effectiveImage;
  }
}

/// Represents a banner item in the top horizontal carousel of AddProductsPage.
class QuickBillBannerItem {
  final String title;
  final String emoji;
  final List<Color> colors;
  final String targetItemId;
  final int? targetCatId;

  const QuickBillBannerItem({
    required this.title,
    required this.emoji,
    required this.colors,
    required this.targetItemId,
    this.targetCatId,
  });

  String get image => emoji;
}

/// Represents a section of quick bill categories containing rows of 4 items each.
class QuickBillCategorySection {
  final String sectionTitle;
  final List<QuickBillCategoryItem> items; // Multiples of 4 items for 4 columns

  const QuickBillCategorySection({
    required this.sectionTitle,
    required this.items,
  });
}

/// Curated category datasets for Retail/Vendor and Services models.
class QuickBillCategoriesData {
  static Map<String, BusinessCatalogBundle>? _externalBundles;

  /// Registers parsed bundles from `assets/data/business_catalog_categories.json`.
  static void registerExternalBundles(
    Map<String, BusinessCatalogBundle> bundles,
  ) {
    _externalBundles = Map<String, BusinessCatalogBundle>.unmodifiable(bundles);
  }

  static void clearExternalBundles() {
    _externalBundles = null;
  }

  static BusinessCatalogBundle? getExternalBundleFor(
    String category,
    BusinessType businessType, {
    bool isCustomCategory = false,
  }) {
    if (isCustomCategory) return null;
    final bundles = _externalBundles;
    if (bundles == null) return null;
    final resolvedKey = CatalogCategoriesDataSource.resolveCuratedCategoryKey(
      category,
      businessType,
    );
    if (resolvedKey == null) return null;
    final modelKey =
        businessType == BusinessType.services ? 'services' : 'vendor';
    return bundles['$modelKey::${resolvedKey.toLowerCase()}'];
  }

  /// Returns `true` only when [category] is a hardcoded/curated business type.
  static bool isCuratedBusinessCategory(
    String category,
    BusinessType businessType, {
    bool isCustomCategory = false,
  }) {
    return CatalogCategoriesDataSource.isCuratedBusinessCategory(
      category,
      businessType,
      isCustomCategory: isCustomCategory,
    );
  }
  // ──────────────────────────────────────────────────────────────────────────
  // VENDOR / RETAIL CATEGORIES
  // ──────────────────────────────────────────────────────────────────────────

  static List<QuickBillCategorySection> getCosmeticsSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Skincare & Makeup',
        items: [
          QuickBillCategoryItem(
            id: 'cos_skincare',
            catId: 951,
            title: 'Skincare & Serums',
            iconEmoji: '🧴',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Skincare & Serums',
            subCategories: [
              'All',
              'Face Serums & Actives',
              'Moisturizers & Gels',
              'Sunscreens (SPF)',
            ],
            badge: 'POPULAR',
          ),
          QuickBillCategoryItem(
            id: 'cos_lip_cheek',
            catId: 952,
            title: 'Lip & Cheek Makeup',
            iconEmoji: '💄',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Makeup & Color Cosmetics',
            subCategories: [
              'All',
              'Matte & Liquid Lipsticks',
              'Lip Balms & Tints',
              'Blush & Highlighters',
            ],
          ),
          QuickBillCategoryItem(
            id: 'cos_face_eye',
            catId: 953,
            title: 'Face & Eye Makeup',
            iconEmoji: '✨',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Makeup & Color Cosmetics',
            subCategories: [
              'All',
              'Foundations & Concealers',
              'Kajal, Mascara & Liners',
              'Compacts & Primers',
            ],
          ),
          QuickBillCategoryItem(
            id: 'cos_tools',
            catId: 954,
            title: 'Beauty Tools & Nails',
            iconEmoji: '🖌️',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Beauty Tools & Brushes',
            subCategories: [
              'All',
              'Makeup Brushes & Sponges',
              'Nail Polish & Removers',
            ],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Hair, Fragrance & Grooming',
        items: [
          QuickBillCategoryItem(
            id: 'cos_haircare',
            catId: 955,
            title: 'Haircare & Oils',
            iconEmoji: '💆',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Haircare',
            subCategories: [
              'All',
              'Hair Serums & Oils',
              'Shampoos & Masks',
            ],
          ),
          QuickBillCategoryItem(
            id: 'cos_fragrance',
            catId: 956,
            title: 'Fragrances & Mists',
            iconEmoji: '🌸',
            backgroundColor: Color(0xFFFFE4E6),
            filterKey: 'Fragrances & Perfumes',
            subCategories: [
              'All',
              'EDP & EDT Perfumes',
              'Body Mists & Deos',
            ],
          ),
          QuickBillCategoryItem(
            id: 'cos_bath',
            catId: 957,
            title: 'Bath & Body',
            iconEmoji: '🫧',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Bath & Body',
            subCategories: [
              'All',
              'Body Washes & Scrubs',
              'Body Lotions & Butters',
            ],
          ),
          QuickBillCategoryItem(
            id: 'cos_grooming',
            catId: 958,
            title: 'Men\'s Grooming & Kits',
            iconEmoji: '🎁',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Gift Sets & Combos',
            subCategories: [
              'All',
              'Beard & Shave Care',
              'Bridal & Gift Sets',
            ],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getGrocerySections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Fresh items',
        items: [
          QuickBillCategoryItem(
            id: 'fresh_veg',
            title: 'Fresh Vegetables',
            iconEmoji: '🥦',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Fresh Vegetables',
            subCategories: [
              'All',
              'Fresh Vegetables',
              'Leafy and Seasonings',
              'Exotic Vegetables',
              'Roots & Daily',
              'Pooja & Festive',
              'Frozen Vegetables',
            ],
            badge: 'FRESH',
          ),
          QuickBillCategoryItem(
            id: 'fresh_fruit',
            title: 'Fresh Fruits',
            iconEmoji: '🍎',
            backgroundColor: Color(0xFFFEE2E2),
            filterKey: 'Fresh Fruits',
            subCategories: [
              'All',
              'Fresh Fruits',
              'Citrus & Apples',
              'Melons & Papaya',
              'Bananas & Pears',
              'Exotic Fruits',
            ],
          ),
          QuickBillCategoryItem(
            id: 'dairy_eggs',
            title: 'Dairy, Bread & Eggs',
            iconEmoji: '🥛',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Dairy & Eggs',
            subCategories: [
              'All',
              'Dairy & Eggs',
              'Milk & Curd',
              'Bread & Buns',
              'Farm Eggs',
              'Butter & Cheese',
            ],
          ),
          QuickBillCategoryItem(
            id: 'meat_seafood',
            title: 'Meat and Seafood',
            iconEmoji: '🥩',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Meat and Seafood',
            subCategories: [
              'All',
              'Fresh Chicken',
              'Mutton & Lamb',
              'Fresh Fish & Seafood',
            ],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Grocery & Kitchen',
        items: [
          QuickBillCategoryItem(
            id: 'atta_rice',
            title: 'Atta, Rice and Dal',
            iconEmoji: '🌾',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Grains & Staples',
            subCategories: [
              'All',
              'Grains & Staples',
              'Atta & Flours',
              'Rice & Grains',
              'Dals & Pulses',
              'Sugar & Salt',
            ],
          ),
          QuickBillCategoryItem(
            id: 'masalas',
            title: 'Masalas & Spices',
            iconEmoji: '🌶️',
            backgroundColor: Color(0xFFFFE4E6),
            filterKey: 'Oils & Spices',
            subCategories: [
              'All',
              'Oils & Spices',
              'Whole Spices',
              'Powdered Masala',
              'Cooking Pastes',
            ],
          ),
          QuickBillCategoryItem(
            id: 'oils_ghee',
            title: 'Oils and Ghee',
            iconEmoji: '🌻',
            backgroundColor: Color(0xFFFEF9C3),
            filterKey: 'Oils & Spices',
            subCategories: [
              'All',
              'Oils & Spices',
              'Sunflower Oil',
              'Mustard Oil',
              'Pure Desi Ghee',
            ],
          ),
          QuickBillCategoryItem(
            id: 'cereals',
            title: 'Cereals & Breakfast',
            iconEmoji: '🥣',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Beverages & Snacks',
            subCategories: [
              'All',
              'Oats & Muesli',
              'Corn Flakes',
              'Poha & Vermicelli',
            ],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Snacks & drinks',
        items: [
          QuickBillCategoryItem(
            id: 'biscuits',
            title: 'Biscuits & Cookies',
            iconEmoji: '🍪',
            backgroundColor: Color(0xFFF3E8FF),
            filterKey: 'Beverages & Snacks',
            subCategories: [
              'All',
              'Glucose & Marie',
              'Cream Biscuits',
              'Bakery Cookies',
            ],
          ),
          QuickBillCategoryItem(
            id: 'tea_coffee',
            title: 'Tea & Coffee',
            iconEmoji: '☕',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Beverages & Snacks',
            subCategories: [
              'All',
              'Leaf Tea',
              'Instant Coffee',
              'Green Tea',
            ],
          ),
          QuickBillCategoryItem(
            id: 'cold_drinks',
            title: 'Cold Drinks & Juices',
            iconEmoji: '🥤',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Beverages & Snacks',
            subCategories: [
              'All',
              'Soft Drinks',
              'Real Fruit Juices',
              'Energy Drinks',
            ],
          ),
          QuickBillCategoryItem(
            id: 'namkeen',
            title: 'Namkeen & Chips',
            iconEmoji: '🍿',
            backgroundColor: Color(0xFFFED7AA),
            filterKey: 'Beverages & Snacks',
            subCategories: [
              'All',
              'Potato Chips',
              'Traditional Namkeen',
              'Roasted Snacks',
            ],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Personal & Home Care',
        items: [
          QuickBillCategoryItem(
            id: 'soaps',
            title: 'Soaps & Body Wash',
            iconEmoji: '🧼',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Household & Cleaning',
            subCategories: ['All', 'Bathing Soaps', 'Body Wash', 'Handwash'],
          ),
          QuickBillCategoryItem(
            id: 'cleaning',
            title: 'Cleaning Essentials',
            iconEmoji: '🧹',
            backgroundColor: Color(0xFFF3E8FF),
            filterKey: 'Household & Cleaning',
            subCategories: ['All', 'Detergent', 'Dishwash', 'Floor Cleaners'],
          ),
          QuickBillCategoryItem(
            id: 'oral_care',
            title: 'Oral Care & Health',
            iconEmoji: '🪥',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Household & Cleaning',
            subCategories: ['All', 'Toothpaste', 'Toothbrushes', 'Mouthwash'],
          ),
          QuickBillCategoryItem(
            id: 'hair_skin',
            title: 'Hair & Skin Care',
            iconEmoji: '💆',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Household & Cleaning',
            subCategories: ['All', 'Shampoos', 'Hair Oil', 'Face Creams'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getElectronicsSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Mobiles & Accessories',
        items: [
          QuickBillCategoryItem(
            id: 'elec_mobiles',
            title: 'Mobiles & Tabs',
            iconEmoji: '📱',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Chargers & Cables',
            subCategories: ['All', 'Smartphones', 'Tablets', 'Feature Phones'],
            badge: 'POPULAR',
          ),
          QuickBillCategoryItem(
            id: 'elec_chargers',
            title: 'Chargers & Cables',
            iconEmoji: '🔌',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Chargers & Cables',
            subCategories: ['All', 'Fast Chargers', 'Type-C Cables', 'Wireless Pads'],
          ),
          QuickBillCategoryItem(
            id: 'elec_cases',
            title: 'Covers & Glass',
            iconEmoji: '🛡️',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Cases & Screen Guards',
            subCategories: ['All', 'Tempered Glass', 'Back Covers', 'Camera Rings'],
          ),
          QuickBillCategoryItem(
            id: 'elec_power',
            title: 'Power Banks',
            iconEmoji: '🔋',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Chargers & Cables',
            subCategories: ['All', '10000mAh', '20000mAh', 'Magnetic Banks'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Computers & Peripherals',
        items: [
          QuickBillCategoryItem(
            id: 'elec_laptop_acc',
            title: 'Laptop Accessories',
            iconEmoji: '💻',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Computer Peripherals',
            subCategories: ['All', 'Laptop Stands', 'Cooling Pads', 'Sleeves & Bags'],
          ),
          QuickBillCategoryItem(
            id: 'elec_mice_kbd',
            title: 'Mice & Keyboards',
            iconEmoji: '⌨️',
            backgroundColor: Color(0xFFF1F5F9),
            filterKey: 'Computer Peripherals',
            subCategories: ['All', 'Wireless Mice', 'Mechanical Keyboards', 'Mouse Pads'],
          ),
          QuickBillCategoryItem(
            id: 'elec_storage',
            title: 'Storage & Drives',
            iconEmoji: '💾',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Storage & Memory',
            subCategories: ['All', 'MicroSD Cards', 'Pen Drives', 'External SSDs'],
          ),
          QuickBillCategoryItem(
            id: 'elec_audio',
            title: 'Audio & Wearables',
            iconEmoji: '🎧',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Audio & Wearables',
            subCategories: ['All', 'TWS Earbuds', 'Neckbands', 'Smartwatches'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getClothingSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Men & Women Apparel',
        items: [
          QuickBillCategoryItem(
            id: 'app_m_shirts',
            title: 'Shirts & Tees',
            iconEmoji: '👔',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: "Men's Wear",
            subCategories: ['All', 'Formal Shirts', 'Casual Tees', 'Polo T-Shirts'],
          ),
          QuickBillCategoryItem(
            id: 'app_m_jeans',
            title: 'Pants & Jeans',
            iconEmoji: '👖',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: "Men's Wear",
            subCategories: ['All', 'Denim Jeans', 'Chinos', 'Formal Trousers'],
          ),
          QuickBillCategoryItem(
            id: 'app_w_ethnic',
            title: 'Kurtis & Ethnic',
            iconEmoji: '👗',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: "Women's Wear",
            subCategories: ['All', 'Cotton Kurtis', 'Anarkali', 'Party Wear'],
          ),
          QuickBillCategoryItem(
            id: 'app_w_sarees',
            title: 'Sarees & Dresses',
            iconEmoji: '👘',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: "Women's Wear",
            subCategories: ['All', 'Silk Sarees', 'Casual Tops', 'Maxi Dresses'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Kids Wear & Footwear',
        items: [
          QuickBillCategoryItem(
            id: 'app_kids',
            title: 'Kids & Infants',
            iconEmoji: '👶',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Kids & Infants',
            subCategories: ['All', 'Infant Bodysuits', 'Boys Wear', 'Girls Frocks'],
          ),
          QuickBillCategoryItem(
            id: 'app_shoes',
            title: 'Casual Shoes',
            iconEmoji: '👟',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Footwear & Accessories',
            subCategories: ['All', 'Sneakers', 'Loafers', 'Running Shoes'],
          ),
          QuickBillCategoryItem(
            id: 'app_sandals',
            title: 'Sandals & Flats',
            iconEmoji: '🩴',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Footwear & Accessories',
            subCategories: ['All', 'Leather Slippers', 'Flip Flops', 'Ethnic Juttis'],
          ),
          QuickBillCategoryItem(
            id: 'app_acc',
            title: 'Bags & Belts',
            iconEmoji: '👜',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Footwear & Accessories',
            subCategories: ['All', 'Leather Belts', 'Wallets', 'Handbags'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getHardwareSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Tools & Fasteners',
        items: [
          QuickBillCategoryItem(
            id: 'hard_hand_tools',
            title: 'Hand Tools',
            iconEmoji: '🔨',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Hand & Power Tools',
            subCategories: ['All', 'Hammers', 'Screwdrivers', 'Pliers & Wrenches'],
          ),
          QuickBillCategoryItem(
            id: 'hard_power_tools',
            title: 'Power Tools',
            iconEmoji: '🪚',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Hand & Power Tools',
            subCategories: ['All', 'Drill Machines', 'Angle Grinders', 'Cutting Wheels'],
          ),
          QuickBillCategoryItem(
            id: 'hard_fasteners',
            title: 'Fasteners & Bolts',
            iconEmoji: '🔩',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Hand & Power Tools',
            subCategories: ['All', 'Drywall Screws', 'Anchor Bolts', 'Washers & Nuts'],
          ),
          QuickBillCategoryItem(
            id: 'hard_locks',
            title: 'Locks & Handles',
            iconEmoji: '🔐',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Hand & Power Tools',
            subCategories: ['All', 'Padlocks', 'Mortise Handles', 'Hinges & Tower Bolts'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Electricals, Paints & Sanitary',
        items: [
          QuickBillCategoryItem(
            id: 'hard_wires',
            title: 'Wires & Switches',
            iconEmoji: '⚡',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Electrical & Lighting',
            subCategories: ['All', 'Copper Wires', 'Modular Switches', 'MCB & Distribution'],
          ),
          QuickBillCategoryItem(
            id: 'hard_lighting',
            title: 'LED & Lighting',
            iconEmoji: '💡',
            backgroundColor: Color(0xFFFEF9C3),
            filterKey: 'Electrical & Lighting',
            subCategories: ['All', 'LED Bulbs', 'Battens & Tubes', 'Ceiling Fans'],
          ),
          QuickBillCategoryItem(
            id: 'hard_paints',
            title: 'Paints & Adhesives',
            iconEmoji: '🎨',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Paints & Adhesives',
            subCategories: ['All', 'Emulsion Paints', 'Primer & Putty', 'Silicone & Fevicol'],
          ),
          QuickBillCategoryItem(
            id: 'hard_plumbing',
            title: 'Pipes & Sanitary',
            iconEmoji: '🚿',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Pipes & Sanitary',
            subCategories: ['All', 'CPVC/UPVC Pipes', 'Brass Taps', 'Showers & Drains'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getPharmacySections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Medicines & Relief',
        items: [
          QuickBillCategoryItem(
            id: 'rx_medicines',
            title: 'Prescription Rx',
            iconEmoji: '💊',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Prescription Medicines',
            subCategories: ['All', 'Antibiotics', 'BP & Cardiac', 'Diabetes Care'],
          ),
          QuickBillCategoryItem(
            id: 'rx_fever',
            title: 'Pain & Fever',
            iconEmoji: '🌡️',
            backgroundColor: Color(0xFFFEE2E2),
            filterKey: 'OTC & First Aid',
            subCategories: ['All', 'Paracetamol', 'Pain Relief Sprays', 'Ointments'],
          ),
          QuickBillCategoryItem(
            id: 'rx_cold',
            title: 'Cold & Cough',
            iconEmoji: '🍵',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'OTC & First Aid',
            subCategories: ['All', 'Cough Syrups', 'Vaporubs', 'Lozenges & Inhalers'],
          ),
          QuickBillCategoryItem(
            id: 'rx_digestion',
            title: 'Digestive Care',
            iconEmoji: '🍃',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'OTC & First Aid',
            subCategories: ['All', 'Antacid Liquids', 'Gas Relief Tabs', 'Probiotics'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Wellness & First Aid',
        items: [
          QuickBillCategoryItem(
            id: 'rx_vitamins',
            title: 'Vitamins & Zinc',
            iconEmoji: '🌿',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Supplements & Vitamins',
            subCategories: ['All', 'Multivitamins', 'Vitamin C & D3', 'Calcium Tablets'],
          ),
          QuickBillCategoryItem(
            id: 'rx_first_aid',
            title: 'First Aid & Cotton',
            iconEmoji: '🩹',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'OTC & First Aid',
            subCategories: ['All', 'Band-Aids', 'Crepe Bandages', 'Antiseptic Liquid'],
          ),
          QuickBillCategoryItem(
            id: 'rx_baby',
            title: 'Mother & Baby',
            iconEmoji: '🍼',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Personal Hygiene',
            subCategories: ['All', 'Baby Diapers', 'Baby Lotion', 'Feeding Bottles'],
          ),
          QuickBillCategoryItem(
            id: 'rx_devices',
            title: 'Medical Devices',
            iconEmoji: '🩺',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Personal Hygiene',
            subCategories: ['All', 'BP Monitor', 'Digital Thermometer', 'Pulse Oximeter'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getCafeSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Coffee, Tea & Drinks',
        items: [
          QuickBillCategoryItem(
            id: 'cafe_hot_coffee',
            title: 'Espresso & Hot Coffee',
            iconEmoji: '☕',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Hot Coffee & Espresso',
            subCategories: ['All', 'Cappuccino', 'Latte', 'Americano', 'Filter Coffee'],
          ),
          QuickBillCategoryItem(
            id: 'cafe_tea',
            title: 'Chai & Specialty Tea',
            iconEmoji: '🍵',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Tea & Chai',
            subCategories: ['All', 'Masala Chai', 'Green Tea', 'Iced Lemon Tea', 'Matcha Latte'],
          ),
          QuickBillCategoryItem(
            id: 'cafe_cold_drinks',
            title: 'Cold Coffee & Shakes',
            iconEmoji: '🧋',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Cold Beverages & Shakes',
            subCategories: ['All', 'Iced Latte', 'Classic Cold Coffee', 'Chocolate Shake', 'Fresh Smoothies'],
          ),
          QuickBillCategoryItem(
            id: 'cafe_juices',
            title: 'Juices & Mocktails',
            iconEmoji: '🧃',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Cold Beverages & Shakes',
            subCategories: ['All', 'Fresh Lime Soda', 'Mint Mojito', 'Orange Juice', 'Mango Smoothie'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Snacks, Bites & Bakery',
        items: [
          QuickBillCategoryItem(
            id: 'cafe_sandwiches',
            title: 'Sandwiches & Wraps',
            iconEmoji: '🥪',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Sandwiches & Snacks',
            subCategories: ['All', 'Grilled Cheese Sandwich', 'Veg Club Sandwich', 'Paneer Tikka Wrap', 'Toasted Panini'],
          ),
          QuickBillCategoryItem(
            id: 'cafe_snacks',
            title: 'Fries, Nachos & Snacks',
            iconEmoji: '🍟',
            backgroundColor: Color(0xFFFEE2E2),
            filterKey: 'Sandwiches & Snacks',
            subCategories: ['All', 'Peri Peri Fries', 'Loaded Nachos', 'Samosa & Puffs', 'Cheese Garlic Bread'],
          ),
          QuickBillCategoryItem(
            id: 'cafe_pastries',
            title: 'Cakes, Muffins & Pastries',
            iconEmoji: '🥐',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Pastries & Desserts',
            subCategories: ['All', 'Butter Croissant', 'Chocolate Brownie', 'Blueberry Muffin', 'Red Velvet Pastry'],
          ),
          QuickBillCategoryItem(
            id: 'cafe_combos',
            title: 'Breakfast & Combos',
            iconEmoji: '🧇',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Breakfast & Combos',
            subCategories: ['All', 'Coffee + Croissant Combo', 'Sandwich + Cold Coffee', 'Belgian Waffles', 'Pancakes'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getRestaurantSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Beverages & Quick Bites',
        items: [
          QuickBillCategoryItem(
            id: 'rest_hot_drinks',
            title: 'Teas & Coffees',
            iconEmoji: '☕',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Hot & Cold Beverages',
            subCategories: ['All', 'Filter Coffee', 'Masala Chai', 'Cappuccino', 'Green Tea'],
          ),
          QuickBillCategoryItem(
            id: 'rest_cold_drinks',
            title: 'Shakes & Juices',
            iconEmoji: '🥤',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Hot & Cold Beverages',
            subCategories: ['All', 'Cold Coffee', 'Fruit Juices', 'Thick Shakes'],
          ),
          QuickBillCategoryItem(
            id: 'rest_burgers',
            title: 'Burgers & Sandwiches',
            iconEmoji: '🥪',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Quick Bites & Fast Food',
            subCategories: ['All', 'Veg Club Sandwich', 'Grilled Cheese', 'Crispy Burger'],
          ),
          QuickBillCategoryItem(
            id: 'rest_starters',
            title: 'Fries & Starters',
            iconEmoji: '🍟',
            backgroundColor: Color(0xFFFEE2E2),
            filterKey: 'Quick Bites & Fast Food',
            subCategories: ['All', 'French Fries', 'Paneer Tikka', 'Chicken Wings'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Meals & Bakery',
        items: [
          QuickBillCategoryItem(
            id: 'rest_pizza',
            title: 'Pizzas & Pastas',
            iconEmoji: '🍕',
            backgroundColor: Color(0xFFFEF9C3),
            filterKey: 'Main Courses',
            subCategories: ['All', 'Margherita Pizza', 'Veggie Feast', 'White Sauce Pasta'],
          ),
          QuickBillCategoryItem(
            id: 'rest_biryani',
            title: 'Biryani & Meals',
            iconEmoji: '🍲',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Main Courses',
            subCategories: ['All', 'Hyderabadi Biryani', 'Butter Naan', 'Paneer Butter Masala'],
          ),
          QuickBillCategoryItem(
            id: 'rest_bakery',
            title: 'Breads & Pastries',
            iconEmoji: '🥐',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Bakery & Pastries',
            subCategories: ['All', 'Croissants', 'Garlic Bread', 'Muffins & Puffs'],
          ),
          QuickBillCategoryItem(
            id: 'rest_desserts',
            title: 'Desserts & Cakes',
            iconEmoji: '🍰',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Desserts',
            subCategories: ['All', 'Chocolate Pastry', 'Cheesecake', 'Ice Cream Sundae'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getWholesaleSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Bulk Staples & Grains',
        items: [
          QuickBillCategoryItem(
            id: 'wh_grain_bags',
            title: 'Grain Sacks',
            iconEmoji: '🌾',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Bulk Staples & Grains',
            subCategories: ['All', 'Basmati Sacks', 'Raw Rice 25kg', 'Atta 50kg Bags'],
          ),
          QuickBillCategoryItem(
            id: 'wh_pulses',
            title: 'Pulses & Dals',
            iconEmoji: '🥜',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Bulk Staples & Grains',
            subCategories: ['All', 'Toor Dal 30kg', 'Moong Dal 30kg', 'Chana Wholesale'],
          ),
          QuickBillCategoryItem(
            id: 'wh_oils',
            title: 'Oil Tins & Jars',
            iconEmoji: '🛢️',
            backgroundColor: Color(0xFFFEF9C3),
            filterKey: 'Bulk Staples & Grains',
            subCategories: ['All', 'Sunflower 15L Tin', 'Mustard 15L Tin', 'Palm Oil Cans'],
          ),
          QuickBillCategoryItem(
            id: 'wh_sugar',
            title: 'Sugar & Salt Sacks',
            iconEmoji: '🧂',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Bulk Staples & Grains',
            subCategories: ['All', 'Sugar 50kg Sack', 'Salt 25kg Bag', 'Jaggery Boxes'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'FMCG Cartons & Cases',
        items: [
          QuickBillCategoryItem(
            id: 'wh_biscuits',
            title: 'Snack Cartons',
            iconEmoji: '📦',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Packaged Food Cartons',
            subCategories: ['All', 'Parle-G Master Box', 'Britannia Cases', 'Chips Crates'],
          ),
          QuickBillCategoryItem(
            id: 'wh_noodles',
            title: 'Noodles & Pasta',
            iconEmoji: '🍜',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Packaged Food Cartons',
            subCategories: ['All', 'Maggi 96-Pack Carton', 'Pasta 10kg Carton', 'Sauce Cases'],
          ),
          QuickBillCategoryItem(
            id: 'wh_drinks',
            title: 'Beverage Crates',
            iconEmoji: '🥤',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Beverage Crates',
            subCategories: ['All', 'Cola Pet Crates', 'Fruit Juice Cases', 'Energy Drink Packs'],
          ),
          QuickBillCategoryItem(
            id: 'wh_soaps',
            title: 'Soaps & Cases',
            iconEmoji: '🧼',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Personal Care Cases',
            subCategories: ['All', 'Detergent 50kg Sack', 'Bathing Soap Cases', 'Floor Cleaner Cans'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getBooksStationerySections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Paper & Notebooks',
        items: [
          QuickBillCategoryItem(
            id: 'bs_copier',
            title: 'Copier Paper',
            iconEmoji: '📄',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Paper',
            subCategories: ['All', 'A4 75GSM Ream', 'A4 80GSM Ream', 'A3 Ream', 'Legal Size'],
          ),
          QuickBillCategoryItem(
            id: 'bs_notebooks',
            title: 'Notebooks & Registers',
            iconEmoji: '📓',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Notebooks & Registers',
            subCategories: ['All', 'Long Notebooks', 'Hardbound Registers', 'Spiral Diaries'],
          ),
          QuickBillCategoryItem(
            id: 'bs_files',
            title: 'Files & Folders',
            iconEmoji: '📁',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Stationery',
            subCategories: ['All', 'Ring Binders', 'Clip Boards', 'Display Folders', 'Document Bags'],
          ),
          QuickBillCategoryItem(
            id: 'bs_ledgers',
            title: 'Account Ledgers',
            iconEmoji: '📑',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Notebooks & Registers',
            subCategories: ['All', 'Cash Books', 'Day Books', 'Stock Register'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Writing, Art & Supplies',
        items: [
          QuickBillCategoryItem(
            id: 'bs_pens',
            title: 'Pens & Markers',
            iconEmoji: '✏️',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Stationery',
            subCategories: ['All', 'Ballpoint Pens', 'Gel Pens', 'Whiteboard Markers', 'Highlighters'],
          ),
          QuickBillCategoryItem(
            id: 'bs_art',
            title: 'Art & Drawing Kits',
            iconEmoji: '🎨',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Art & Craft',
            subCategories: ['All', 'Acrylic Paints', 'Watercolor Cakes', 'Canvas Boards', 'Sketch Pens'],
          ),
          QuickBillCategoryItem(
            id: 'bs_adhesives',
            title: 'Tapes & Glues',
            iconEmoji: '📦',
            backgroundColor: Color(0xFFFEF9C3),
            filterKey: 'Stationery',
            subCategories: ['All', 'Packing Brown Tape', 'Transparent Tape', 'Fevicol Glue', 'Sticky Notes'],
          ),
          QuickBillCategoryItem(
            id: 'bs_tools',
            title: 'Calculators & Tools',
            iconEmoji: '📐',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Stationery',
            subCategories: ['All', 'Citizen Calculators', 'Geometry Boxes', 'Craft Scissors', 'Staplers & Pins'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getOtherVendorSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Inventory Catalogue',
        items: [
          QuickBillCategoryItem(
            id: 'oth_v_gen',
            title: 'General Stock',
            iconEmoji: '🏬',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'General Items',
            subCategories: ['All', 'Standard Items', 'Daily Stock', 'Fast Moving'],
          ),
          QuickBillCategoryItem(
            id: 'oth_v_pack',
            title: 'Packaging Supplies',
            iconEmoji: '📦',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Packaging & Supplies',
            subCategories: ['All', 'Corrugated Boxes', 'Carry Bags', 'Bubble Wrap'],
          ),
          QuickBillCategoryItem(
            id: 'oth_v_disp',
            title: 'Display & Tags',
            iconEmoji: '🏷️',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'General Items',
            subCategories: ['All', 'Price Tags', 'Stands', 'Barcodes'],
          ),
          QuickBillCategoryItem(
            id: 'oth_v_misc',
            title: 'Store Utilities',
            iconEmoji: '🛒',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Miscellaneous',
            subCategories: ['All', 'Cleaning Rolls', 'Battery', 'Accessories'],
          ),
        ],
      ),
    ];
  }

  // ──────────────────────────────────────────────────────────────────────────
  // SERVICES CATEGORIES
  // ──────────────────────────────────────────────────────────────────────────

  static List<QuickBillCategorySection> getServicesSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Hair Styling & Treatments',
        items: [
          QuickBillCategoryItem(
            id: 'serv_men_style',
            title: 'Men\'s Styling',
            iconEmoji: '✂️',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Hair Styling',
            subCategories: ['All', 'Haircut', 'Hair Wash', 'Styling Tonic'],
          ),
          QuickBillCategoryItem(
            id: 'serv_women_style',
            title: 'Women\'s Styling',
            iconEmoji: '💇‍♀️',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Hair Styling',
            subCategories: ['All', 'Layered Cut', 'Blow Dry', 'Feather Finish'],
          ),
          QuickBillCategoryItem(
            id: 'serv_hair_spa',
            title: 'Hair Spa & Care',
            iconEmoji: '💆‍♂️',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Hair Spa & Care',
            subCategories: ['All', 'Argan Spa', 'Keratin Therapy', 'Anti-Dandruff'],
          ),
          QuickBillCategoryItem(
            id: 'serv_hair_color',
            title: 'Color & Highlights',
            iconEmoji: '🎨',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Hair Spa & Care',
            subCategories: ['All', 'Global Color', 'Root Touch-up', 'Highlights'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Facial, Skin & Wellness',
        items: [
          QuickBillCategoryItem(
            id: 'serv_facial',
            title: 'Glow Facials',
            iconEmoji: '🌟',
            backgroundColor: Color(0xFFFEF9C3),
            filterKey: 'Facial & Skin',
            subCategories: ['All', 'Hydra Glow', '24K Gold', 'Detox Cleanup'],
          ),
          QuickBillCategoryItem(
            id: 'serv_cleanup',
            title: 'Clean-up & Detan',
            iconEmoji: '✨',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Facial & Skin',
            subCategories: ['All', 'Charcoal Detox', 'Herbal Cleanup', 'Oxy Detan'],
          ),
          QuickBillCategoryItem(
            id: 'serv_pedicure',
            title: 'Nail Care & Mani',
            iconEmoji: '💅',
            backgroundColor: Color(0xFFFFE4E6),
            filterKey: 'Nail Care & Massage',
            subCategories: ['All', 'Deluxe Pedicure', 'Gel Manicure', 'Nail Art'],
          ),
          QuickBillCategoryItem(
            id: 'serv_massage',
            title: 'Head & Neck Spa',
            iconEmoji: '💆',
            backgroundColor: Color(0xFFE0E7FF),
            filterKey: 'Nail Care & Massage',
            subCategories: ['All', 'Head Massage', 'Neck & Shoulder', 'Reflexology'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getSalonSpaSections() => getServicesSections();

  static List<QuickBillCategorySection> getItCreativeSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Web & Software Development',
        items: [
          QuickBillCategoryItem(
            id: 'it_web',
            title: 'Web Development',
            iconEmoji: '💻',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Web Development',
            subCategories: ['All', 'Frontend', 'Backend', 'Fullstack', 'WordPress', 'Landing Page'],
            badge: 'POPULAR',
          ),
          QuickBillCategoryItem(
            id: 'it_mobile',
            title: 'Mobile App Dev',
            iconEmoji: '📱',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Web Development',
            subCategories: ['All', 'Flutter App', 'iOS App', 'Android App', 'React Native'],
          ),
          QuickBillCategoryItem(
            id: 'it_software',
            title: 'Custom Software',
            iconEmoji: '🧑‍💻',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Web Development',
            subCategories: ['All', 'SaaS App', 'REST API', 'Database Design'],
          ),
          QuickBillCategoryItem(
            id: 'it_cloud',
            title: 'Cloud & DevOps',
            iconEmoji: '☁️',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Web Development',
            subCategories: ['All', 'AWS Setup', 'Docker', 'CI/CD Pipeline', 'Domain & SSL'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Design & Marketing Services',
        items: [
          QuickBillCategoryItem(
            id: 'it_uiux',
            title: 'UI/UX Design',
            iconEmoji: '🎨',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'UI/UX & Graphic Design',
            subCategories: ['All', 'Figma Design', 'Mobile UI', 'Web Wireframes', 'Design System'],
          ),
          QuickBillCategoryItem(
            id: 'it_brand',
            title: 'Brand & Logo Kit',
            iconEmoji: '✨',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'UI/UX & Graphic Design',
            subCategories: ['All', 'Logo Design', 'Brand Identity', 'Social Media Kit', 'Brochures'],
          ),
          QuickBillCategoryItem(
            id: 'it_marketing',
            title: 'Digital Marketing',
            iconEmoji: '🚀',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Digital Marketing & SEO',
            subCategories: ['All', 'SEO Audit', 'Google Ads', 'Meta Ads', 'Social Media Management'],
          ),
          QuickBillCategoryItem(
            id: 'it_support',
            title: 'IT Support & Security',
            iconEmoji: '🔒',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'IT Support & Security',
            subCategories: ['All', 'Security Audit', 'Server Maintenance', 'Bug Fixing', 'Data Backup'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getRepairSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Automotive & Mechanical',
        items: [
          QuickBillCategoryItem(
            id: 'rep_car',
            title: 'Car Full Service',
            iconEmoji: '🚗',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Vehicle Service',
            subCategories: ['All', 'Periodic Service', 'Oil Change', 'Wheel Alignment'],
          ),
          QuickBillCategoryItem(
            id: 'rep_bike',
            title: 'Bike Service',
            iconEmoji: '🏍️',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Vehicle Service',
            subCategories: ['All', 'General Service', 'Brake Pads', 'Engine Tuning'],
          ),
          QuickBillCategoryItem(
            id: 'rep_battery',
            title: 'Battery & Electrical',
            iconEmoji: '🔋',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Vehicle Service',
            subCategories: ['All', 'Battery Jumpstart', 'Wiring Repair', 'Headlights'],
          ),
          QuickBillCategoryItem(
            id: 'rep_tire',
            title: 'Tire & Wheel Care',
            iconEmoji: '🛞',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Vehicle Service',
            subCategories: ['All', 'Puncture Repair', 'Tire Rotation', 'Air/Nitrogen'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Home & Appliance Repair',
        items: [
          QuickBillCategoryItem(
            id: 'rep_ac',
            title: 'AC Repair & Gas',
            iconEmoji: '❄️',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Home Appliance Repair',
            subCategories: ['All', 'AC Servicing', 'Gas Refill', 'Installation'],
          ),
          QuickBillCategoryItem(
            id: 'rep_appliance',
            title: 'Appliance Service',
            iconEmoji: '🧊',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Home Appliance Repair',
            subCategories: ['All', 'Refrigerator', 'Washing Machine', 'Microwave'],
          ),
          QuickBillCategoryItem(
            id: 'rep_plumbing',
            title: 'Plumbing Service',
            iconEmoji: '🔧',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Plumbing & Electrical',
            subCategories: ['All', 'Pipe Leakage', 'Tap Fitting', 'Drainage'],
          ),
          QuickBillCategoryItem(
            id: 'rep_electric',
            title: 'Electrician Works',
            iconEmoji: '⚡',
            backgroundColor: Color(0xFFFEE2E2),
            filterKey: 'Plumbing & Electrical',
            subCategories: ['All', 'Switchboard', 'Fan Installation', 'Short Circuit'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getAccountingSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Taxation & Accounting',
        items: [
          QuickBillCategoryItem(
            id: 'acc_gst',
            title: 'GST Return Filing',
            iconEmoji: '📑',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'GST & Tax Filing',
            subCategories: ['All', 'GSTR-1', 'GSTR-3B', 'Annual Return'],
          ),
          QuickBillCategoryItem(
            id: 'acc_itr',
            title: 'Income Tax / ITR',
            iconEmoji: '🧾',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'GST & Tax Filing',
            subCategories: ['All', 'Individual ITR', 'Business ITR', 'Tax Audit'],
          ),
          QuickBillCategoryItem(
            id: 'acc_bookkeeping',
            title: 'Bookkeeping',
            iconEmoji: '📚',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Auditing & Bookkeeping',
            subCategories: ['All', 'Ledger Updates', 'Bank Reconcile', 'Tally Entry'],
          ),
          QuickBillCategoryItem(
            id: 'acc_audit',
            title: 'Financial Auditing',
            iconEmoji: '📊',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Auditing & Bookkeeping',
            subCategories: ['All', 'Internal Audit', 'Statutory Audit', 'Stock Audit'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Corporate & Legal Advisory',
        items: [
          QuickBillCategoryItem(
            id: 'acc_company',
            title: 'Company Setup',
            iconEmoji: '🏢',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Company Registration',
            subCategories: ['All', 'Pvt Ltd', 'LLP Registration', 'MSME/Udyam'],
          ),
          QuickBillCategoryItem(
            id: 'acc_trademark',
            title: 'Trademark & IP',
            iconEmoji: '🛡️',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Company Registration',
            subCategories: ['All', 'Trademark Search', 'Brand Filing', 'Copyright'],
          ),
          QuickBillCategoryItem(
            id: 'acc_legal_doc',
            title: 'Legal Drafting',
            iconEmoji: '✍️',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Legal Drafting',
            subCategories: ['All', 'Vendor Contract', 'NDA Agreement', 'Employment Terms'],
          ),
          QuickBillCategoryItem(
            id: 'acc_consult',
            title: 'Business Advisory',
            iconEmoji: '💼',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Accounting, Legal & Consulting',
            subCategories: ['All', 'Startup Pitch', 'Valuation', 'Compliance Review'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getEducationSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Academic Tutoring & Prep',
        items: [
          QuickBillCategoryItem(
            id: 'edu_math',
            title: 'Maths & Science',
            iconEmoji: '📐',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Academic Tutoring',
            subCategories: ['All', 'High School', 'Middle School', 'Primary'],
          ),
          QuickBillCategoryItem(
            id: 'edu_board',
            title: 'Board Exam Prep',
            iconEmoji: '📝',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Academic Tutoring',
            subCategories: ['All', 'CBSE/ICSE', 'State Board', 'Mock Tests'],
          ),
          QuickBillCategoryItem(
            id: 'edu_test',
            title: 'Test Preparation',
            iconEmoji: '🎯',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Test Preparation',
            subCategories: ['All', 'JEE / NEET', 'Civil Services', 'Foundation'],
          ),
          QuickBillCategoryItem(
            id: 'edu_online',
            title: 'Online Classes',
            iconEmoji: '💻',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Academic Tutoring',
            subCategories: ['All', '1-on-1 Mentoring', 'Batch Classes', 'Doubt Clearing'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Languages & Special Skills',
        items: [
          QuickBillCategoryItem(
            id: 'edu_english',
            title: 'Spoken English',
            iconEmoji: '🗣️',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Language Learning',
            subCategories: ['All', 'Beginner English', 'IELTS / TOEFL', 'Business Communication'],
          ),
          QuickBillCategoryItem(
            id: 'edu_coding',
            title: 'Coding for Students',
            iconEmoji: '🧑‍💻',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Education, Tuition & Coaching',
            subCategories: ['All', 'Python Basics', 'Scratch & Logic', 'Web Basics'],
          ),
          QuickBillCategoryItem(
            id: 'edu_music',
            title: 'Music & Instruments',
            iconEmoji: '🎸',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Music & Performing Arts',
            subCategories: ['All', 'Guitar', 'Keyboard / Piano', 'Vocal Music'],
          ),
          QuickBillCategoryItem(
            id: 'edu_arts',
            title: 'Arts & Creative',
            iconEmoji: '🎨',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Music & Performing Arts',
            subCategories: ['All', 'Drawing & Painting', 'Calligraphy', 'Drama & Speech'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getHealthcareSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Doctor & Clinical OPD',
        items: [
          QuickBillCategoryItem(
            id: 'health_opd',
            title: 'General OPD',
            iconEmoji: '🩺',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Doctor Consultation',
            subCategories: ['All', 'Physician Consult', 'Fever & Infection', 'Follow-up'],
          ),
          QuickBillCategoryItem(
            id: 'health_specialist',
            title: 'Specialist Consult',
            iconEmoji: '👨‍⚕️',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Doctor Consultation',
            subCategories: ['All', 'Cardiologist', 'Dermatologist', 'Pediatrician'],
          ),
          QuickBillCategoryItem(
            id: 'health_checkup',
            title: 'Health Checkup',
            iconEmoji: '📋',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Doctor Consultation',
            subCategories: ['All', 'Executive Check', 'Senior Citizen', 'Women Health'],
          ),
          QuickBillCategoryItem(
            id: 'health_emergency',
            title: 'Emergency Care',
            iconEmoji: '🚑',
            backgroundColor: Color(0xFFFEE2E2),
            filterKey: 'Doctor Consultation',
            subCategories: ['All', 'Wound Dressing', 'IV Infusion', 'Nebulization'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Diagnostics & Specialized Care',
        items: [
          QuickBillCategoryItem(
            id: 'health_lab',
            title: 'Lab & Blood Tests',
            iconEmoji: '🔬',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Diagnostic Lab Tests',
            subCategories: ['All', 'CBC Blood Test', 'Lipid Profile', 'Thyroid Profile', 'Blood Sugar'],
          ),
          QuickBillCategoryItem(
            id: 'health_dental',
            title: 'Dental Clinic',
            iconEmoji: '🦷',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Dental Procedures',
            subCategories: ['All', 'Root Canal', 'Teeth Cleaning', 'Extraction', 'Fillings'],
          ),
          QuickBillCategoryItem(
            id: 'health_physio',
            title: 'Physiotherapy',
            iconEmoji: '🏃‍♂️',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Physiotherapy',
            subCategories: ['All', 'Back Pain Rehab', 'Post Surgery', 'Sports Injury'],
          ),
          QuickBillCategoryItem(
            id: 'health_eye',
            title: 'Eye & Vision Care',
            iconEmoji: '👓',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Doctor Consultation',
            subCategories: ['All', 'Refraction Check', 'Eye Drop Test', 'Spectacle Check'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getLogisticsSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Courier & Delivery Services',
        items: [
          QuickBillCategoryItem(
            id: 'log_express',
            title: 'Local Express',
            iconEmoji: '⚡',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Local Delivery',
            subCategories: ['All', '2-Hour Delivery', 'Same Day', 'Document Dispatch'],
          ),
          QuickBillCategoryItem(
            id: 'log_parcel',
            title: 'Parcel Dispatch',
            iconEmoji: '📬',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Local Delivery',
            subCategories: ['All', 'Under 5kg', '5-20kg Box', 'Fragile Goods'],
          ),
          QuickBillCategoryItem(
            id: 'log_fleet',
            title: 'Fleet Booking',
            iconEmoji: '🚚',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Local Delivery',
            subCategories: ['All', 'Mini Truck', 'Tempo 3-Wheeler', 'Pickup Truck'],
          ),
          QuickBillCategoryItem(
            id: 'log_freight',
            title: 'Intercity Freight',
            iconEmoji: '🚛',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Intercity Freight',
            subCategories: ['All', 'Full Truck Load', 'Part Load / LTL', 'Container Freight'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Relocation & Warehousing',
        items: [
          QuickBillCategoryItem(
            id: 'log_home_move',
            title: 'Home Relocation',
            iconEmoji: '📦',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Packing & Moving',
            subCategories: ['All', '1BHK Shifting', '2/3BHK Shifting', 'Furniture Packing'],
          ),
          QuickBillCategoryItem(
            id: 'log_office_move',
            title: 'Office Shifting',
            iconEmoji: '🏢',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Packing & Moving',
            subCategories: ['All', 'IT Hardware Move', 'Workstations', 'Files & Records'],
          ),
          QuickBillCategoryItem(
            id: 'log_storage',
            title: 'Warehouse Storage',
            iconEmoji: '🏭',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Warehousing',
            subCategories: ['All', 'Pallet Storage', 'Short-term Vault', 'Fulfillment'],
          ),
          QuickBillCategoryItem(
            id: 'log_cold',
            title: 'Cold Chain Cargo',
            iconEmoji: '❄️',
            backgroundColor: Color(0xFFFEE2E2),
            filterKey: 'Intercity Freight',
            subCategories: ['All', 'Temperature Controlled', 'Pharma Cargo', 'Dairy Transport'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getCleaningSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'Home & Residential Cleaning',
        items: [
          QuickBillCategoryItem(
            id: 'clean_home',
            title: 'Full Home Clean',
            iconEmoji: '✨',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Deep Cleaning',
            subCategories: ['All', 'Complete Villa', 'Apartment Deep Clean', 'Move-in Cleaning'],
          ),
          QuickBillCategoryItem(
            id: 'clean_kitchen',
            title: 'Kitchen & Bath',
            iconEmoji: '🧼',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Deep Cleaning',
            subCategories: ['All', 'Chimney Degreasing', 'Tile Scrubbing', 'Sanitary Descaling'],
          ),
          QuickBillCategoryItem(
            id: 'clean_sofa',
            title: 'Sofa & Carpet',
            iconEmoji: '🛋️',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'Carpet & Sofa Shampoo',
            subCategories: ['All', 'Fabric Sofa Shampoo', 'Leather Care', 'Area Rug Deep Clean'],
          ),
          QuickBillCategoryItem(
            id: 'clean_floor',
            title: 'Floor Polishing',
            iconEmoji: '🪣',
            backgroundColor: Color(0xFFFFEDD5),
            filterKey: 'Deep Cleaning',
            subCategories: ['All', 'Marble Buffing', 'Granite Polish', 'Machine Scrubbing'],
          ),
        ],
      ),
      QuickBillCategorySection(
        sectionTitle: 'Facility & Pest Management',
        items: [
          QuickBillCategoryItem(
            id: 'clean_pest',
            title: 'Pest Control',
            iconEmoji: '🛡️',
            backgroundColor: Color(0xFFE0F2FE),
            filterKey: 'Pest Control',
            subCategories: ['All', 'Cockroach Herbal', 'Termite Treatment', 'Bedbug Eradication'],
          ),
          QuickBillCategoryItem(
            id: 'clean_tank',
            title: 'Water Tank Clean',
            iconEmoji: '💧',
            backgroundColor: Color(0xFFCCFBF1),
            filterKey: 'Office Sanitization',
            subCategories: ['All', 'Overhead Tank', 'Underground Sump', 'UV Sterilization'],
          ),
          QuickBillCategoryItem(
            id: 'clean_office',
            title: 'Commercial Clean',
            iconEmoji: '🏢',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Office Sanitization',
            subCategories: ['All', 'Daily Janitorial', 'Weekend Deep Clean', 'Desk Sanitization'],
          ),
          QuickBillCategoryItem(
            id: 'clean_glass',
            title: 'Glass & Windows',
            iconEmoji: '🪟',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Deep Cleaning',
            subCategories: ['All', 'Window Panes', 'Balcony Glass', 'High Reach Glass'],
          ),
        ],
      ),
    ];
  }

  static List<QuickBillCategorySection> getOtherServicesSections() {
    return const [
      QuickBillCategorySection(
        sectionTitle: 'General & On-Demand Services',
        items: [
          QuickBillCategoryItem(
            id: 'oth_s_hourly',
            title: 'Hourly Services',
            iconEmoji: '⏱️',
            backgroundColor: Color(0xFFEFF6FF),
            filterKey: 'Hourly Labor',
            subCategories: ['All', '1 Hour Task', 'Half Day', 'Full Day Assistance'],
          ),
          QuickBillCategoryItem(
            id: 'oth_s_consult',
            title: 'Consultation',
            iconEmoji: '💼',
            backgroundColor: Color(0xFFFEF3C7),
            filterKey: 'General Service',
            subCategories: ['All', 'Initial Assessment', 'Strategy Call', 'Expert Advice'],
          ),
          QuickBillCategoryItem(
            id: 'oth_s_custom',
            title: 'Custom Project',
            iconEmoji: '📋',
            backgroundColor: Color(0xFFEDE9FE),
            filterKey: 'Custom Work',
            subCategories: ['All', 'Fixed Milestone', 'Deliverable Based', 'Contract Work'],
          ),
          QuickBillCategoryItem(
            id: 'oth_s_support',
            title: 'Support & Help',
            iconEmoji: '🤝',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'General Service',
            subCategories: ['All', 'Onsite Support', 'Remote Help', 'Troubleshooting'],
          ),
        ],
      ),
    ];
  }

  // ──────────────────────────────────────────────────────────────────────────
  // DYNAMIC SECTION RESOLVER
  // ──────────────────────────────────────────────────────────────────────────

  static List<QuickBillCategorySection> getSectionsForCategory(
    String category,
    BusinessType businessType, {
    bool isCustomCategory = false,
  }) {
    if (isCustomCategory) {
      return const [];
    }

    final extBundle = getExternalBundleFor(
      category,
      businessType,
      isCustomCategory: isCustomCategory,
    );
    if (extBundle != null) {
      return CatalogCategoriesDataSource.bundleToSections(extBundle);
    }

    final cat = category.toLowerCase().trim();

    if (businessType == BusinessType.services) {
      if (cat == 'it, creative, freelance & web' ||
          cat.contains('it, creative') ||
          cat.contains('freelance') ||
          cat == 'web development') {
        return getItCreativeSections();
      }
      if (cat == 'salon, spa & personal care' ||
          cat == 'salon & spa services' ||
          cat.contains('salon') ||
          cat.contains('spa')) {
        return getServicesSections();
      }
      if (cat == 'repair & maintenance (auto/home)' ||
          cat.contains('repair & maintenance')) {
        return getRepairSections();
      }
      if (cat == 'accounting, legal & consulting' ||
          cat.contains('accounting, legal')) {
        return getAccountingSections();
      }
      if (cat == 'education, tuition & coaching' ||
          cat.contains('education, tuition')) {
        return getEducationSections();
      }
      if (cat == 'healthcare, clinic & diagnostics' ||
          cat.contains('healthcare, clinic')) {
        return getHealthcareSections();
      }
      if (cat == 'logistics, transport & delivery' ||
          cat.contains('logistics, transport')) {
        return getLogisticsSections();
      }
      if (cat == 'cleaning & facility services' ||
          cat.contains('cleaning & facility')) {
        return getCleaningSections();
      }
      if (cat == 'other') {
        return getOtherServicesSections();
      }
      return const [];
    }

    // Vendor / Retail model
    if (cat == 'grocery & supermarket' || cat.contains('grocery')) {
      return getGrocerySections();
    }
    if (cat == 'mobile, electronics & computers' ||
        cat.contains('mobile, electronics')) {
      return getElectronicsSections();
    }
    if (cat == 'clothing, apparel & footwear' ||
        cat.contains('clothing, apparel')) {
      return getClothingSections();
    }
    if (cat == 'hardware, electrical & sanitary' ||
        cat.contains('hardware, electrical')) {
      return getHardwareSections();
    }
    if (cat == 'pharmacy & medical store' ||
        cat.contains('pharmacy & medical')) {
      return getPharmacySections();
    }
    if (cat.contains('cosmetic') ||
        cat.contains('beauty store') ||
        cat.contains('skincare') ||
        cat.contains('fragrance')) {
      return getCosmeticsSections();
    }

    if (!cat.contains('internet') &&
        (cat == 'cafe, coffee & snacks' ||
            cat.contains('coffee & snacks') ||
            (cat.contains('cafe') && !cat.contains('restaurant')))) {
      return getCafeSections();
    }
    if (cat == 'restaurant, bakery & cafe' ||
        cat.contains('restaurant, bakery')) {
      return getRestaurantSections();
    }
    if (cat == 'wholesale distributor & fmcg' ||
        cat.contains('wholesale distributor')) {
      return getWholesaleSections();
    }
    if (cat == 'books & stationery store' ||
        cat.contains('books & stationery')) {
      return getBooksStationerySections();
    }
    if (cat == 'other') {
      return getOtherVendorSections();
    }

    return const [];
  }

  // ──────────────────────────────────────────────────────────────────────────
  // DYNAMIC FEATURED BANNERS RESOLVER
  // ──────────────────────────────────────────────────────────────────────────

  static List<QuickBillBannerItem> getBannersForCategory(
    String category,
    BusinessType businessType, {
    bool isCustomCategory = false,
  }) {
    if (isCustomCategory) {
      return const [];
    }

    final extBundle = getExternalBundleFor(
      category,
      businessType,
      isCustomCategory: isCustomCategory,
    );
    if (extBundle != null) {
      return CatalogCategoriesDataSource.bundleToBanners(extBundle);
    }

    final cat = category.toLowerCase().trim();

    if (businessType == BusinessType.services) {
      if (cat == 'it, creative, freelance & web' ||
          cat.contains('it, creative') ||
          cat.contains('freelance') ||
          cat == 'web development') {
        return const [
          QuickBillBannerItem(
            title: 'Web & App\nDevelopment',
            emoji: '💻',
            colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
            targetItemId: 'it_web',
          ),
          QuickBillBannerItem(
            title: 'UI/UX & Brand\nDesign',
            emoji: '🎨',
            colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
            targetItemId: 'it_uiux',
          ),
          QuickBillBannerItem(
            title: 'Digital Marketing\n& SEO',
            emoji: '🚀',
            colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
            targetItemId: 'it_marketing',
          ),
          QuickBillBannerItem(
            title: 'Cloud, DevOps\n& Security',
            emoji: '🔒',
            colors: [Color(0xFF10B981), Color(0xFF047857)],
            targetItemId: 'it_support',
          ),
        ];
      }

      if (cat == 'salon, spa & personal care' ||
          cat == 'salon & spa services' ||
          cat.contains('salon') ||
          cat.contains('spa')) {
        return const [
          QuickBillBannerItem(
            title: 'Hair & Scalp\nSpecialist',
            emoji: '✂️',
            colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
            targetItemId: 'serv_men_style',
          ),
          QuickBillBannerItem(
            title: 'Glow & Bridal\nFacials',
            emoji: '🌟',
            colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
            targetItemId: 'serv_facial',
          ),
          QuickBillBannerItem(
            title: 'Full Body\nRelax Spa',
            emoji: '🌿',
            colors: [Color(0xFF10B981), Color(0xFF047857)],
            targetItemId: 'serv_massage',
          ),
        ];
      }

      if (cat == 'repair & maintenance (auto/home)' ||
          cat.contains('repair & maintenance')) {
        return const [
          QuickBillBannerItem(
            title: 'Auto & Bike\nCare Center',
            emoji: '🚗',
            colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
            targetItemId: 'rep_car',
          ),
          QuickBillBannerItem(
            title: 'Appliance Repair\n& Service',
            emoji: '🧊',
            colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
            targetItemId: 'rep_appliance',
          ),
          QuickBillBannerItem(
            title: 'Plumbing &\nElectrical',
            emoji: '⚡',
            colors: [Color(0xFF10B981), Color(0xFF047857)],
            targetItemId: 'rep_electric',
          ),
        ];
      }

      if (cat == 'accounting, legal & consulting' ||
          cat.contains('accounting, legal')) {
        return const [
          QuickBillBannerItem(
            title: 'GST & Tax\nFiling',
            emoji: '📑',
            colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
            targetItemId: 'acc_gst',
          ),
          QuickBillBannerItem(
            title: 'Auditing &\nBookkeeping',
            emoji: '📊',
            colors: [Color(0xFF10B981), Color(0xFF047857)],
            targetItemId: 'acc_audit',
          ),
          QuickBillBannerItem(
            title: 'Company Setup\n& Legal',
            emoji: '🏢',
            colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
            targetItemId: 'acc_company',
          ),
        ];
      }

      if (cat == 'education, tuition & coaching' ||
          cat.contains('education, tuition')) {
        return const [
          QuickBillBannerItem(
            title: 'Academic Coaching\n& Tuition',
            emoji: '📚',
            colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
            targetItemId: 'edu_math',
          ),
          QuickBillBannerItem(
            title: 'Exam Prep &\nEntrance',
            emoji: '🎯',
            colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
            targetItemId: 'edu_test',
          ),
          QuickBillBannerItem(
            title: 'Languages &\nEnglish',
            emoji: '🗣️',
            colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
            targetItemId: 'edu_english',
          ),
        ];
      }

      if (cat == 'healthcare, clinic & diagnostics' ||
          cat.contains('healthcare, clinic')) {
        return const [
          QuickBillBannerItem(
            title: 'Doctor & Clinic\nConsultations',
            emoji: '🩺',
            colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
            targetItemId: 'health_opd',
          ),
          QuickBillBannerItem(
            title: 'Lab Tests &\nDiagnostics',
            emoji: '🔬',
            colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
            targetItemId: 'health_lab',
          ),
          QuickBillBannerItem(
            title: 'Dental & Therapy\nCare',
            emoji: '🦷',
            colors: [Color(0xFF10B981), Color(0xFF047857)],
            targetItemId: 'health_dental',
          ),
        ];
      }

      if (cat == 'logistics, transport & delivery' ||
          cat.contains('logistics, transport')) {
        return const [
          QuickBillBannerItem(
            title: 'Local & Express\nDelivery',
            emoji: '⚡',
            colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
            targetItemId: 'log_express',
          ),
          QuickBillBannerItem(
            title: 'Intercity Freight\n& Cargo',
            emoji: '🚛',
            colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
            targetItemId: 'log_freight',
          ),
          QuickBillBannerItem(
            title: 'Packers &\nMovers',
            emoji: '📦',
            colors: [Color(0xFF10B981), Color(0xFF047857)],
            targetItemId: 'log_home_move',
          ),
        ];
      }

      if (cat == 'cleaning & facility services' ||
          cat.contains('cleaning & facility')) {
        return const [
          QuickBillBannerItem(
            title: 'Home & Villa\nDeep Clean',
            emoji: '✨',
            colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
            targetItemId: 'clean_home',
          ),
          QuickBillBannerItem(
            title: 'Pest & Termite\nControl',
            emoji: '🛡️',
            colors: [Color(0xFF10B981), Color(0xFF047857)],
            targetItemId: 'clean_pest',
          ),
          QuickBillBannerItem(
            title: 'Sofa & Carpet\nShampoo',
            emoji: '🛋️',
            colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
            targetItemId: 'clean_sofa',
          ),
        ];
      }

      if (cat == 'other') {
        return const [
          QuickBillBannerItem(
            title: 'On-Demand Hourly\nAssistance',
            emoji: '⏱️',
            colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
            targetItemId: 'oth_s_hourly',
          ),
          QuickBillBannerItem(
            title: 'Consultation &\nAdvisory',
            emoji: '💼',
            colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
            targetItemId: 'oth_s_consult',
          ),
          QuickBillBannerItem(
            title: 'Custom Milestone\nProjects',
            emoji: '📋',
            colors: [Color(0xFF10B981), Color(0xFF047857)],
            targetItemId: 'oth_s_custom',
          ),
        ];
      }
      return const [];
    }

    // Vendor / Retail model
    if (cat == 'grocery & supermarket' || cat.contains('grocery')) {
      return const [
        QuickBillBannerItem(
          title: 'Fresh Wednesday\nBazaar',
          emoji: '🥬',
          colors: [Color(0xFF10B981), Color(0xFF047857)],
          targetItemId: 'fresh_veg',
        ),
        QuickBillBannerItem(
          title: 'The Daily\nStore',
          emoji: '🌾',
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          targetItemId: 'atta_rice',
        ),
        QuickBillBannerItem(
          title: 'Dairy, Breads\n& Breakfast',
          emoji: '🥛',
          colors: [Color(0xFF3B82F6), Color(0xFF1D4ED8)],
          targetItemId: 'dairy_eggs',
        ),
        QuickBillBannerItem(
          title: 'Snacks &\nBeverage Bar',
          emoji: '🍪',
          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          targetItemId: 'biscuits',
        ),
      ];
    }

    if (cat == 'mobile, electronics & computers' ||
        cat.contains('mobile, electronics')) {
      return const [
        QuickBillBannerItem(
          title: 'Mobile Hub &\nFlagships',
          emoji: '📱',
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          targetItemId: 'elec_mobiles',
        ),
        QuickBillBannerItem(
          title: 'Audio &\nWearables',
          emoji: '🎧',
          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          targetItemId: 'elec_audio',
        ),
        QuickBillBannerItem(
          title: 'Power &\nCables',
          emoji: '🔌',
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          targetItemId: 'elec_chargers',
        ),
        QuickBillBannerItem(
          title: 'PC, Laptops\n& Drives',
          emoji: '💻',
          colors: [Color(0xFF10B981), Color(0xFF047857)],
          targetItemId: 'elec_laptop_acc',
        ),
      ];
    }

    if (cat == 'clothing, apparel & footwear' ||
        cat.contains('clothing, apparel')) {
      return const [
        QuickBillBannerItem(
          title: 'Men\'s Trend\nCollection',
          emoji: '👔',
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          targetItemId: 'app_m_shirts',
        ),
        QuickBillBannerItem(
          title: 'Women\'s Ethnic\n& Western',
          emoji: '👗',
          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          targetItemId: 'app_w_ethnic',
        ),
        QuickBillBannerItem(
          title: 'Kids & Daily\nFootwear',
          emoji: '👟',
          colors: [Color(0xFF10B981), Color(0xFF047857)],
          targetItemId: 'app_shoes',
        ),
      ];
    }

    if (cat == 'hardware, electrical & sanitary' ||
        cat.contains('hardware, electrical')) {
      return const [
        QuickBillBannerItem(
          title: 'Power Tools &\nHardware',
          emoji: '🔨',
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          targetItemId: 'hard_power_tools',
        ),
        QuickBillBannerItem(
          title: 'Electricals &\nLED Lighting',
          emoji: '💡',
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          targetItemId: 'hard_lighting',
        ),
        QuickBillBannerItem(
          title: 'Paints & Sanitary\nFittings',
          emoji: '🚿',
          colors: [Color(0xFF10B981), Color(0xFF047857)],
          targetItemId: 'hard_plumbing',
        ),
      ];
    }

    if (cat == 'pharmacy & medical store' ||
        cat.contains('pharmacy & medical')) {
      return const [
        QuickBillBannerItem(
          title: 'Medicines &\nPrescriptions',
          emoji: '💊',
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          targetItemId: 'rx_medicines',
        ),
        QuickBillBannerItem(
          title: 'Wellness &\nVitamins',
          emoji: '🌿',
          colors: [Color(0xFF10B981), Color(0xFF047857)],
          targetItemId: 'rx_vitamins',
        ),
        QuickBillBannerItem(
          title: 'First Aid &\nCare',
          emoji: '🩹',
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          targetItemId: 'rx_first_aid',
        ),
      ];
    }

    if (cat.contains('cosmetic') ||
        cat.contains('beauty store') ||
        cat.contains('skincare') ||
        cat.contains('fragrance')) {
      return const [
        QuickBillBannerItem(
          title: 'Skincare &\nActive Serums',
          emoji: '🧴',
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          targetItemId: 'cos_skincare',
          targetCatId: 951,
        ),
        QuickBillBannerItem(
          title: 'Color Makeup\n& Lip Shades',
          emoji: '💄',
          colors: [Color(0xFFDB2777), Color(0xFF9D174D)],
          targetItemId: 'cos_lip_cheek',
          targetCatId: 952,
        ),
        QuickBillBannerItem(
          title: 'Perfumes &\nLuxury Mists',
          emoji: '🌸',
          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          targetItemId: 'cos_fragrance',
          targetCatId: 956,
        ),
      ];
    }

    if (!cat.contains('internet') &&
        (cat == 'cafe, coffee & snacks' ||
            cat.contains('coffee & snacks') ||
            (cat.contains('cafe') && !cat.contains('restaurant')))) {
      return const [
        QuickBillBannerItem(
          title: 'Artisan Coffee\n& Espresso',
          emoji: '☕',
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          targetItemId: 'cafe_hot_coffee',
          targetCatId: 651,
        ),
        QuickBillBannerItem(
          title: 'Quick Snacks\n& Sandwiches',
          emoji: '🥪',
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          targetItemId: 'cafe_sandwiches',
          targetCatId: 655,
        ),
        QuickBillBannerItem(
          title: 'Cold Brews &\nPastries',
          emoji: '🥐',
          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          targetItemId: 'cafe_pastries',
          targetCatId: 657,
        ),
      ];
    }

    if (cat == 'restaurant, bakery & cafe' ||
        cat.contains('restaurant, bakery')) {
      return const [
        QuickBillBannerItem(
          title: 'Fresh Brews &\nBeverages',
          emoji: '☕',
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          targetItemId: 'rest_hot_drinks',
        ),
        QuickBillBannerItem(
          title: 'Artisan Bakery\n& Cakes',
          emoji: '🥐',
          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          targetItemId: 'rest_bakery',
        ),
        QuickBillBannerItem(
          title: 'Hot Bites &\nMeals',
          emoji: '🍕',
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          targetItemId: 'rest_pizza',
        ),
      ];
    }

    if (cat.contains('wholesale') ||
        cat.contains('fmcg') ||
        cat.contains('distributor')) {
      return const [
        QuickBillBannerItem(
          title: 'Bulk Grains &\nCommodities',
          emoji: '🌾',
          colors: [Color(0xFF10B981), Color(0xFF047857)],
          targetItemId: 'wh_grain_bags',
        ),
        QuickBillBannerItem(
          title: 'FMCG Food\nCartons',
          emoji: '📦',
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          targetItemId: 'wh_biscuits',
        ),
        QuickBillBannerItem(
          title: 'Beverage Crates\n& Cases',
          emoji: '🥤',
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          targetItemId: 'wh_drinks',
        ),
      ];
    }

    if (cat.contains('book') ||
        cat.contains('stationery')) {
      return const [
        QuickBillBannerItem(
          title: 'Office & School\nStationery',
          emoji: '📚',
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          targetItemId: 'bs_copier',
        ),
        QuickBillBannerItem(
          title: 'Art, Craft &\nColors',
          emoji: '🎨',
          colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
          targetItemId: 'bs_art',
        ),
        QuickBillBannerItem(
          title: 'Notebooks &\nRegisters',
          emoji: '📓',
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
          targetItemId: 'bs_notebooks',
        ),
      ];
    }

    if (cat == 'other') {
      return const [
        QuickBillBannerItem(
          title: 'General Retail\nItems',
          emoji: '🏪',
          colors: [Color(0xFF2563EB), Color(0xFF1D4ED8)],
          targetItemId: 'oth_v_gen',
        ),
        QuickBillBannerItem(
          title: 'Packaging &\nSupplies',
          emoji: '📦',
          colors: [Color(0xFF10B981), Color(0xFF047857)],
          targetItemId: 'oth_v_pack',
        ),
      ];
    }

    return const [];
  }
}

// Backwards-compatible aliases if needed
typedef QuickCategoryItem = QuickBillCategoryItem;
typedef QuickCategorySection = QuickBillCategorySection;
typedef QuickCategoriesData = QuickBillCategoriesData;
