import 'dart:convert';
import 'package:flutter/services.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../models/product_item_model.dart';

/// Defines the dynamic form pattern & fields for a specific business category.
class CategoryPattern {
  final String categoryName;
  final String icon;
  final bool isService;
  final String nameLabel;
  final String namePlaceholder;
  final String priceLabel;
  final String pricePlaceholder;
  final bool hasMrp;
  final String mrpLabel;
  final bool hasStock;
  final String stockLabel;
  final bool hasItemCode;
  final String itemCodeLabel;
  final bool hasDuration;
  final String durationLabel;
  final List<int> durationOptions;
  final bool hasSpecialist;
  final String specialistLabel;
  final String specialistPlaceholder;
  final List<String> units;
  final String defaultUnit;
  final List<String> subcategories;
  final List<String> suggestedIcons;
  final String descriptionPlaceholder;

  const CategoryPattern({
    required this.categoryName,
    required this.icon,
    required this.isService,
    required this.nameLabel,
    required this.namePlaceholder,
    required this.priceLabel,
    required this.pricePlaceholder,
    required this.hasMrp,
    required this.mrpLabel,
    required this.hasStock,
    required this.stockLabel,
    required this.hasItemCode,
    required this.itemCodeLabel,
    required this.hasDuration,
    required this.durationLabel,
    required this.durationOptions,
    required this.hasSpecialist,
    required this.specialistLabel,
    required this.specialistPlaceholder,
    required this.units,
    required this.defaultUnit,
    required this.subcategories,
    required this.suggestedIcons,
    required this.descriptionPlaceholder,
  });

  factory CategoryPattern.fromJson(String name, Map<String, dynamic> json) {
    return CategoryPattern(
      categoryName: name,
      icon: (json['icon'] as String?) ?? '🏬',
      isService: (json['is_service'] as bool?) ?? false,
      nameLabel: (json['name_label'] as String?) ?? (json['is_service'] == true ? 'Service name' : 'Product name'),
      namePlaceholder: (json['name_placeholder'] as String?) ?? 'Enter name',
      priceLabel: (json['price_label'] as String?) ?? (json['is_service'] == true ? 'Service fee (₹)' : 'Selling price (₹)'),
      pricePlaceholder: (json['price_placeholder'] as String?) ?? '0.00',
      hasMrp: (json['has_mrp'] as bool?) ?? false,
      mrpLabel: (json['mrp_label'] as String?) ?? 'MRP (₹)',
      hasStock: (json['has_stock'] as bool?) ?? false,
      stockLabel: (json['stock_label'] as String?) ?? 'Stock quantity',
      hasItemCode: (json['has_item_code'] as bool?) ?? false,
      itemCodeLabel: (json['item_code_label'] as String?) ?? 'Item code / Barcode',
      hasDuration: (json['has_duration'] as bool?) ?? false,
      durationLabel: (json['duration_label'] as String?) ?? 'Duration',
      durationOptions: (json['duration_options'] as List<dynamic>?)?.map((e) => (e as num).toInt()).toList() ?? [15, 30, 45, 60],
      hasSpecialist: (json['has_specialist'] as bool?) ?? false,
      specialistLabel: (json['specialist_label'] as String?) ?? 'Specialist',
      specialistPlaceholder: (json['specialist_placeholder'] as String?) ?? 'e.g. Stylist, Barber',
      units: (json['units'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? ['piece', 'pack'],
      defaultUnit: (json['default_unit'] as String?) ?? 'piece',
      subcategories: (json['subcategories'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      suggestedIcons: (json['suggested_icons'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? ['🏬', '📦'],
      descriptionPlaceholder: (json['description_placeholder'] as String?) ?? 'Enter details and specifications',
    );
  }

  /// Default fallback pattern for custom/other categories
  factory CategoryPattern.fallback({String? categoryName, bool isService = false}) {
    final name = categoryName ?? (isService ? 'Services' : 'Products');
    final isFurniture = name.toLowerCase().contains('furniture');
    return CategoryPattern(
      categoryName: name,
      icon: isService ? '💼' : (isFurniture ? '🛋️' : '🏬'),
      isService: isService,
      nameLabel: isService ? 'Service name' : 'Product name',
      namePlaceholder: isService
          ? 'e.g. Consultation, Repair, Styling'
          : (isFurniture ? 'e.g. 3-Seater Sofa, Teak Dining Table' : 'e.g. Item name, Pack size'),
      priceLabel: isService ? 'Service fee (₹)' : 'Selling price (₹)',
      pricePlaceholder: '0.00',
      hasMrp: !isService,
      mrpLabel: 'MRP (₹)',
      hasStock: !isService,
      stockLabel: 'Stock quantity',
      hasItemCode: !isService,
      itemCodeLabel: 'Item code / Barcode',
      hasDuration: isService,
      durationLabel: 'Duration (minutes)',
      durationOptions: const [15, 30, 45, 60, 90],
      hasSpecialist: isService,
      specialistLabel: 'Specialist / Role',
      specialistPlaceholder: 'e.g. Provider, Technician',
      units: isService
          ? const ['session', 'service', 'hr']
          : (isFurniture ? const ['piece', 'set', 'unit'] : const ['piece', 'pack', 'box', 'kg', 'unit']),
      defaultUnit: isService ? 'session' : 'piece',
      subcategories: isService
          ? const ['General Service', 'Standard']
          : (isFurniture
              ? const ['Living Room', 'Bedroom', 'Office Furniture', 'Dining & Kitchen']
              : const ['General Items', 'Standard']),
      suggestedIcons: isService
          ? const ['💼', '🛠️', '✨', '✂️', '🧑‍🔧']
          : (isFurniture
              ? const ['🛋️', '🪑', '🛏️', '🚪', '🪵', '📦']
              : const ['🏬', '📦', '🏷️', '🛒', '🧾']),
      descriptionPlaceholder: isFurniture
          ? 'e.g. Solid teak wood, dimensions (WxDxH), upholstery fabric'
          : 'Enter description and details',
    );
  }
}

/// Service that loads category patterns from JSON.
class CatalogJsonLoader {
  static const String assetPath = 'assets/data/business_catalog_templates.json';

  static Map<String, dynamic>? _cachedRawJson;
  static final Map<String, CategoryPattern> _patternsCache = {};

  /// Preloads and parses the catalog JSON.
  static Future<Map<String, dynamic>> loadRawJson() async {
    if (_cachedRawJson != null) {
      return _cachedRawJson!;
    }

    try {
      final jsonString = await rootBundle.loadString(assetPath);
      _cachedRawJson = json.decode(jsonString) as Map<String, dynamic>;
      return _cachedRawJson!;
    } catch (_) {
      return _cachedRawJson ?? {};
    }
  }

  /// Sets raw JSON in-memory (useful for unit tests without Flutter asset bundle).
  static void setMockJson(Map<String, dynamic> mockJson) {
    _cachedRawJson = mockJson;
    _patternsCache.clear();
  }

  /// Resolves the pattern for a given business model and category.
  static Future<CategoryPattern> getPatternFor({
    BusinessType? businessType,
    String? category,
  }) async {
    final catName = category?.trim() ?? '';
    final isServices = (businessType == BusinessType.services);
    final cacheKey = '${isServices ? 'services' : 'vendor'}::$catName';

    if (_patternsCache.containsKey(cacheKey)) {
      return _patternsCache[cacheKey]!;
    }

    final raw = await loadRawJson();
    final models = raw['business_models'] as Map<String, dynamic>?;
    if (models != null) {
      CategoryPattern? findInModel(String modelKey) {
        final modelData = models[modelKey] as Map<String, dynamic>?;
        final categories = modelData?['categories'] as Map<String, dynamic>?;
        if (categories == null) return null;

        final cleanCatLower = catName.toLowerCase();

        // 1. Exact/case-insensitive match on category key
        for (final entry in categories.entries) {
          if (entry.key.toLowerCase() == cleanCatLower) {
            return CategoryPattern.fromJson(entry.key, entry.value as Map<String, dynamic>);
          }
        }

        // 2. Exact match on any subcategory
        for (final entry in categories.entries) {
          final val = entry.value as Map<String, dynamic>;
          final subs = (val['subcategories'] as List<dynamic>?)
                  ?.map((e) => e.toString().toLowerCase())
                  .toList() ??
              [];
          if (subs.contains(cleanCatLower)) {
            return CategoryPattern.fromJson(catName, val);
          }
        }

        // 3. Partial / contains match on subcategory or category key
        for (final entry in categories.entries) {
          final keyLower = entry.key.toLowerCase();
          final val = entry.value as Map<String, dynamic>;
          final subs = (val['subcategories'] as List<dynamic>?)
                  ?.map((e) => e.toString().toLowerCase())
                  .toList() ??
              [];

          if (cleanCatLower.isNotEmpty &&
              (keyLower.contains(cleanCatLower) || cleanCatLower.contains(keyLower))) {
            return CategoryPattern.fromJson(catName.isNotEmpty ? catName : entry.key, val);
          }
          for (final sub in subs) {
            if (cleanCatLower.isNotEmpty &&
                (sub.contains(cleanCatLower) || cleanCatLower.contains(sub))) {
              return CategoryPattern.fromJson(catName, val);
            }
          }
        }

        // 4. Token / word keyword match (e.g. "web", "software", "development")
        final tokens = cleanCatLower
            .split(RegExp(r'[\s&,/+]+'))
            .map((t) => t.trim())
            .where((t) => t.length > 2)
            .toList();

        if (tokens.isNotEmpty) {
          for (final entry in categories.entries) {
            final keyLower = entry.key.toLowerCase();
            final val = entry.value as Map<String, dynamic>;
            final subs = (val['subcategories'] as List<dynamic>?)
                    ?.map((e) => e.toString().toLowerCase())
                    .toList() ??
                [];

            for (final token in tokens) {
              if (keyLower.contains(token)) {
                return CategoryPattern.fromJson(catName.isNotEmpty ? catName : entry.key, val);
              }
              for (final sub in subs) {
                if (sub.contains(token)) {
                  return CategoryPattern.fromJson(catName, val);
                }
              }
            }
          }
        }

        return null;
      }

      // Check target model first
      final targetModelKey = isServices ? 'services' : 'vendor';
      final targetPattern = findInModel(targetModelKey);
      if (targetPattern != null) {
        _patternsCache[cacheKey] = targetPattern;
        return targetPattern;
      }

      // Check alternate model
      final altModelKey = isServices ? 'vendor' : 'services';
      final altPattern = findInModel(altModelKey);
      if (altPattern != null) {
        _patternsCache[cacheKey] = altPattern;
        return altPattern;
      }
    }

    // Fallback pattern
    final fallback = CategoryPattern.fallback(
      categoryName: catName.isNotEmpty ? catName : null,
      isService: isServices,
    );
    _patternsCache[cacheKey] = fallback;
    return fallback;
  }

  /// Returns subcategories for filter chips.
  static Future<List<String>> getSubcategories({
    BusinessType? businessType,
    String? category,
  }) async {
    final pattern = await getPatternFor(
      businessType: businessType,
      category: category,
    );
    return pattern.subcategories;
  }

  /// Returns unit suggestions for the Add Product dialog.
  static Future<List<String>> getDefaultUnits({
    BusinessType? businessType,
    String? category,
  }) async {
    final pattern = await getPatternFor(
      businessType: businessType,
      category: category,
    );
    return pattern.units;
  }

  /// Backward compatible helper returning empty product list (since user adds own products)
  static Future<List<ProductItemModel>> getProducts({
    BusinessType? businessType,
    String? category,
  }) async {
    return [];
  }
}
