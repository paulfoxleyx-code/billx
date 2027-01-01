import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../domain/entities/catalog_category_models.dart';
import '../../domain/entities/quick_bill_category.dart';

/// Loads curated business type categories & subcategories from the external JSON
/// asset (`assets/data/business_catalog_categories.json`), and persists optional
/// user-defined / imported custom category JSON for custom ("Other") businesses.
class CatalogCategoriesDataSource {
  static const String assetPath = 'assets/data/business_catalog_categories.json';
  static const String _customPrefsKey = 'custom_business_catalog_v1';

  final SharedPreferences? sharedPreferences;

  Map<String, BusinessCatalogBundle>? _curatedBundles;
  Future<void>? _loadingFuture;
  final Map<String, BusinessCatalogBundle> _memoryCustomBundles = {};

  CatalogCategoriesDataSource({this.sharedPreferences});

  /// Curated vendor business types (matches SelectBusinessTypePage options minus Other).
  static const List<String> curatedVendorCategories = [
    'Grocery & Supermarket',
    'Mobile, Electronics & Computers',
    'Clothing, Apparel & Footwear',
    'Hardware, Electrical & Sanitary',
    'Pharmacy & Medical Store',
    'Cosmetics & Beauty Store',
    'Cafe, Coffee & Snacks',
    'Restaurant, Bakery & Cafe',
    'Wholesale Distributor & FMCG',
    'Books & Stationery Store',
  ];

  /// Curated service business types (matches SelectBusinessTypePage options minus Other).
  static const List<String> curatedServiceCategories = [
    'Salon, Spa & Personal Care',
    'IT, Creative, Freelance & Web',
    'Repair & Maintenance (Auto/Home)',
    'Accounting, Legal & Consulting',
    'Education, Tuition & Coaching',
    'Healthcare, Clinic & Diagnostics',
    'Logistics, Transport & Delivery',
    'Cleaning & Facility Services',
  ];

  bool get isLoaded => _curatedBundles != null;

  /// Loads and caches the bundled external JSON catalog if not loaded yet.
  Future<void> ensureLoaded() async {
    if (_curatedBundles != null) return;
    if (_loadingFuture != null) return _loadingFuture!;
    _loadingFuture = () async {
      try {
        final data = await rootBundle.load(assetPath);
        final raw = utf8.decode(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        loadFromRawJson(raw);
      } catch (_) {
        // Allows synchronous fallback in pure Dart tests without asset binding.
      } finally {
        _loadingFuture = null;
      }
    }();
    return _loadingFuture!;
  }

  /// Parses raw external JSON directly (also usable in unit tests).
  void loadFromRawJson(String rawJson) {
    final decoded = json.decode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('External catalog JSON root must be a map.');
    }
    loadFromJsonMap(decoded);
  }

  void loadFromJsonMap(Map<String, dynamic> raw) {
    final models = raw['business_models'] as Map<String, dynamic>?;
    if (models == null) {
      throw const FormatException(
        'External catalog JSON must contain "business_models".',
      );
    }

    final parsed = <String, BusinessCatalogBundle>{};
    for (final modelEntry in models.entries) {
      final businessType = modelEntry.key == 'services'
          ? BusinessType.services
          : BusinessType.vendor;
      final typesMap = modelEntry.value;
      if (typesMap is! Map<String, dynamic>) continue;

      for (final typeEntry in typesMap.entries) {
        final typeName = typeEntry.key;
        final typeBody = typeEntry.value;
        if (typeBody is! Map<String, dynamic>) continue;

        final bundle = BusinessCatalogBundle.fromMap(
          typeBody,
          businessType: businessType,
          businessCategoryName: typeName,
          requireStrictLinks: true,
        );
        parsed[_bundleKey(businessType, typeName)] = bundle;
      }
    }

    _curatedBundles = parsed;
    QuickBillCategoriesData.registerExternalBundles(parsed);
  }

  /// Clears in-memory curated cache (useful in tests).
  void resetCache() {
    _curatedBundles = null;
    _memoryCustomBundles.clear();
    QuickBillCategoriesData.clearExternalBundles();
  }

  static String _bundleKey(BusinessType type, String businessCategory) {
    final modelKey = type == BusinessType.services ? 'services' : 'vendor';
    return '$modelKey::${businessCategory.toLowerCase().trim()}';
  }

  /// Resolves a curated business category key if [category] matches one of the
  /// hardcoded business types (or known UI aliases such as `Salon & Spa Services`).
  static String? resolveCuratedCategoryKey(
    String category,
    BusinessType businessType,
  ) {
    final clean = category.trim();
    if (clean.isEmpty) return null;
    final lower = clean.toLowerCase();

    final list = businessType == BusinessType.services
        ? curatedServiceCategories
        : curatedVendorCategories;

    for (final curated in list) {
      if (curated.toLowerCase() == lower) {
        return curated;
      }
    }

    if (businessType == BusinessType.services) {
      if (lower == 'salon & spa services' ||
          lower == 'salon, spa & personal care') {
        return 'Salon, Spa & Personal Care';
      }
      if (lower == 'it, creative, freelance & web') {
        return 'IT, Creative, Freelance & Web';
      }
    }

    return null;
  }

  /// Returns `true` only when [category] is one of the hardcoded/curated
  /// business types (and not a custom user-entered business category).
  static bool isCuratedBusinessCategory(
    String category,
    BusinessType businessType, {
    bool isCustomCategory = false,
  }) {
    if (isCustomCategory) return false;
    return resolveCuratedCategoryKey(category, businessType) != null;
  }

  /// Returns the parsed external JSON bundle for a curated business type, or `null`.
  BusinessCatalogBundle? getCuratedBundle(
    String category,
    BusinessType businessType,
  ) {
    final bundles = _curatedBundles;
    if (bundles == null) return null;
    final resolvedKey = resolveCuratedCategoryKey(category, businessType);
    if (resolvedKey == null) return null;
    return bundles[_bundleKey(businessType, resolvedKey)];
  }

  /// Loads any user-defined/imported custom catalog bundle for [businessCategory].
  Future<BusinessCatalogBundle?> getCustomBundle({
    required BusinessType businessType,
    required String businessCategory,
  }) async {
    final key = _bundleKey(businessType, businessCategory);
    if (_memoryCustomBundles.containsKey(key)) {
      return _memoryCustomBundles[key];
    }

    final prefs = sharedPreferences;
    if (prefs == null) return null;

    final raw = prefs.getString(_customPrefsKey);
    if (raw == null || raw.trim().isEmpty) return null;

    try {
      final decoded = json.decode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final entry = decoded[key];
      if (entry is! Map<String, dynamic>) return null;
      final bundle = BusinessCatalogBundle.fromMap(
        entry,
        businessType: businessType,
        businessCategoryName: businessCategory,
      );
      _memoryCustomBundles[key] = bundle;
      return bundle;
    } catch (_) {
      return null;
    }
  }

  /// Persists a user-defined/imported custom catalog bundle in the external JSON format.
  Future<void> saveCustomBundle(BusinessCatalogBundle bundle) async {
    final key = _bundleKey(bundle.businessType, bundle.businessCategoryName);
    _memoryCustomBundles[key] = bundle;

    final prefs = sharedPreferences;
    if (prefs == null) return;

    Map<String, dynamic> store = {};
    final existing = prefs.getString(_customPrefsKey);
    if (existing != null && existing.trim().isNotEmpty) {
      try {
        final decoded = json.decode(existing);
        if (decoded is Map<String, dynamic>) {
          store = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    store[key] = bundle.toExternalJsonMap(includeUiMetadata: true);
    await prefs.setString(_customPrefsKey, json.encode(store));
  }

  /// Imports and validates an external JSON string (`categories` + `subcategories`),
  /// persisting it for the custom business type if valid.
  Future<BusinessCatalogBundle> importCustomJson({
    required BusinessType businessType,
    required String businessCategory,
    required String rawJson,
  }) async {
    final bundle = BusinessCatalogBundle.parseExternalJson(
      rawJson,
      businessType: businessType,
      businessCategoryName: businessCategory,
    );
    await saveCustomBundle(bundle);
    return bundle;
  }

  /// Ensures imported Excel/CSV product categories & subcategories exist in a
  /// custom store's [BusinessCatalogBundle] without overwriting existing ones.
  Future<BusinessCatalogBundle?> mergeImportedProductCategories({
    required BusinessType businessType,
    required String businessCategory,
    required List<({String category, String? subCategory})> items,
  }) async {
    final cleanEntries = items
        .map(
          (e) => (
            category: e.category.trim(),
            subCategory: e.subCategory?.trim(),
          ),
        )
        .where(
          (e) =>
              e.category.isNotEmpty &&
              e.category.toLowerCase() != 'general' &&
              e.category.toLowerCase() != 'other',
        )
        .toList();
    if (cleanEntries.isEmpty) return null;

    final existing = await getCustomBundle(
          businessType: businessType,
          businessCategory: businessCategory,
        ) ??
        BusinessCatalogBundle(
          businessType: businessType,
          businessCategoryName: businessCategory,
          categories: const [],
          subcategories: const [],
        );

    final cats = List<CatalogCategoryModel>.from(existing.categories);
    final subs = List<CatalogSubCategoryModel>.from(existing.subcategories);
    var nextCatId = cats.isEmpty
        ? 1
        : cats.map((c) => c.catId).reduce((a, b) => a > b ? a : b) + 1;
    var nextSubId = subs.isEmpty
        ? 1
        : subs.map((s) => s.subCatId).reduce((a, b) => a > b ? a : b) + 1;
    var changed = false;

    for (final entry in cleanEntries) {
      var cat = cats
          .where(
            (c) =>
                c.categoryName.toLowerCase().trim() ==
                entry.category.toLowerCase(),
          )
          .firstOrNull;
      if (cat == null) {
        cat = CatalogCategoryModel(
          catId: nextCatId++,
          categoryName: entry.category,
          categoryImage: '',
          sectionTitle: 'Excel & Custom Categories',
          filterKey: entry.category,
        );
        cats.add(cat);
        changed = true;
      }

      final subName = entry.subCategory ?? '';
      if (subName.isNotEmpty) {
        final hasSub = subs.any(
          (s) =>
              s.catId == cat!.catId &&
              s.subcategoryName.toLowerCase().trim() == subName.toLowerCase(),
        );
        if (!hasSub) {
          subs.add(
            CatalogSubCategoryModel(
              subCatId: nextSubId++,
              catId: cat.catId,
              subcategoryName: subName,
              subCatImage: '',
            ),
          );
          changed = true;
        }
      }
    }

    if (!changed) return existing;

    final updated = BusinessCatalogBundle(
      businessType: businessType,
      businessCategoryName: businessCategory,
      categories: List.unmodifiable(cats),
      subcategories: List.unmodifiable(subs),
      banners: existing.banners,
    );
    await saveCustomBundle(updated);
    return updated;
  }

  /// Removes all user-defined custom categories/subcategories for [businessCategory].
  Future<void> clearCustomBundle({
    required BusinessType businessType,
    required String businessCategory,
  }) async {
    final key = _bundleKey(businessType, businessCategory);
    _memoryCustomBundles.remove(key);

    final prefs = sharedPreferences;
    if (prefs == null) return;
    final existing = prefs.getString(_customPrefsKey);
    if (existing == null || existing.trim().isEmpty) return;

    try {
      final decoded = json.decode(existing);
      if (decoded is Map<String, dynamic>) {
        final updated = Map<String, dynamic>.from(decoded)..remove(key);
        await prefs.setString(_customPrefsKey, json.encode(updated));
      }
    } catch (_) {}
  }

  /// Converts a [BusinessCatalogBundle] to Quick Bill UI sections.
  static List<QuickBillCategorySection> bundleToSections(
    BusinessCatalogBundle bundle,
  ) {
    if (bundle.categories.isEmpty) return const [];

    final grouped = <String, List<QuickBillCategoryItem>>{};
    for (final cat in bundle.categories) {
      final subs = bundle.subcategoriesForCategory(cat.catId);
      final subItems = subs
          .map(
            (s) => QuickBillSubCategoryItem(
              subCatId: s.subCatId,
              catId: s.catId,
              name: s.subcategoryName,
              image: s.subCatImage,
            ),
          )
          .toList(growable: false);

      final subNames = <String>[
        'All',
        ...subs.map((s) => s.subcategoryName),
      ];

      final item = QuickBillCategoryItem(
        id: cat.legacyId ?? 'cat_${cat.catId}',
        catId: cat.catId,
        title: cat.categoryName,
        iconEmoji: cat.categoryImage,
        categoryImage: cat.categoryImage,
        backgroundColor: cat.backgroundColor,
        filterKey: cat.filterKey,
        subCategories: subNames,
        subCategoryItems: subItems,
        badge: cat.badge,
      );

      grouped.putIfAbsent(cat.sectionTitle, () => []).add(item);
    }

    return grouped.entries
        .map(
          (e) => QuickBillCategorySection(
            sectionTitle: e.key,
            items: List.unmodifiable(e.value),
          ),
        )
        .toList(growable: false);
  }

  /// Converts a [BusinessCatalogBundle] to Quick Bill banner items.
  static List<QuickBillBannerItem> bundleToBanners(
    BusinessCatalogBundle bundle,
  ) {
    return bundle.banners
        .map(
          (b) => QuickBillBannerItem(
            title: b.title,
            emoji: b.image,
            colors: b.colors,
            targetItemId: b.targetItemId ??
                (b.targetCatId != null ? 'cat_${b.targetCatId}' : ''),
            targetCatId: b.targetCatId,
          ),
        )
        .toList(growable: false);
  }
}
