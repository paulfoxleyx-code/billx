import 'package:flutter/material.dart';

/// Represents a single category item within a 4-column quick bill category section.
class QuickBillCategoryItem {
  final String id;
  final String title;
  final String iconEmoji;
  final Color backgroundColor;
  final String filterKey;
  final List<String> subCategories;
  final String? badge;

  const QuickBillCategoryItem({
    required this.id,
    required this.title,
    required this.iconEmoji,
    required this.backgroundColor,
    required this.filterKey,
    this.subCategories = const ['All'],
    this.badge,
  });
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

/// Curated category datasets for Retail/Grocery and Services models.
class QuickBillCategoriesData {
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
            backgroundColor: Color(0xFFE0E7FF),
            filterKey: 'Beverages & Snacks',
            subCategories: [
              'All',
              'Oats & Muesli',
              'Cornflakes',
              'Instant Breakfast',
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
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Beverages & Snacks',
            subCategories: [
              'All',
              'Cream Biscuits',
              'Cookies',
              'Rusks & Wafers',
            ],
          ),
          QuickBillCategoryItem(
            id: 'tea_coffee',
            title: 'Tea & Coffee',
            iconEmoji: '☕',
            backgroundColor: Color(0xFFE2E8F0),
            filterKey: 'Beverages & Snacks',
            subCategories: [
              'All',
              'Beverages & Snacks',
              'Premium Tea',
              'Instant Coffee',
              'Health Drinks',
            ],
          ),
          QuickBillCategoryItem(
            id: 'cold_drinks',
            title: 'Cold Drinks & Juices',
            iconEmoji: '🧃',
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
            filterKey: 'Stationery',
            subCategories: ['All', 'Bathing Soaps', 'Body Wash', 'Handwash'],
          ),
          QuickBillCategoryItem(
            id: 'cleaning',
            title: 'Cleaning Essentials',
            iconEmoji: '🧹',
            backgroundColor: Color(0xFFF3E8FF),
            filterKey: 'Other',
            subCategories: ['All', 'Detergent', 'Dishwash', 'Floor Cleaners'],
          ),
          QuickBillCategoryItem(
            id: 'oral_care',
            title: 'Oral Care & Health',
            iconEmoji: '🪥',
            backgroundColor: Color(0xFFDCFCE7),
            filterKey: 'Other',
            subCategories: ['All', 'Toothpaste', 'Toothbrushes', 'Mouthwash'],
          ),
          QuickBillCategoryItem(
            id: 'hair_skin',
            title: 'Hair & Skin Care',
            iconEmoji: '💆',
            backgroundColor: Color(0xFFFCE7F3),
            filterKey: 'Other',
            subCategories: ['All', 'Shampoos', 'Hair Oil', 'Face Creams'],
          ),
        ],
      ),
    ];
  }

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
}

// Backwards-compatible aliases if needed
typedef QuickCategoryItem = QuickBillCategoryItem;
typedef QuickCategorySection = QuickBillCategorySection;
typedef QuickCategoriesData = QuickBillCategoriesData;
