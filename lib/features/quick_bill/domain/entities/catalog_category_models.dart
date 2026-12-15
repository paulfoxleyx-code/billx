import 'dart:convert';

import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../../account/domain/entities/onboarding_preferences.dart';

/// Relational category record loaded from external JSON:
/// `{"cat_id": int, "category_name": String, "category_image": String}`.
class CatalogCategoryModel extends Equatable {
  final int catId;
  final String categoryName;
  final String categoryImage;
  final String sectionTitle;
  final String filterKey;
  final Color backgroundColor;
  final String? badge;
  final String? legacyId;

  const CatalogCategoryModel({
    required this.catId,
    required this.categoryName,
    required this.categoryImage,
    this.sectionTitle = 'Categories',
    String? filterKey,
    this.backgroundColor = const Color(0xFFEFF6FF),
    this.badge,
    this.legacyId,
  }) : filterKey = filterKey ?? categoryName;

  factory CatalogCategoryModel.fromJson(Map<String, dynamic> json) {
    final rawId = json['cat_id'] ?? json['catId'] ?? json['id'];
    if (rawId is! int || rawId <= 0) {
      throw const FormatException(
        'Each category must include a positive integer "cat_id".',
      );
    }

    final rawName =
        (json['category_name'] ?? json['categoryName'] ?? json['name'] ?? '')
            .toString()
            .trim();
    if (rawName.isEmpty) {
      throw FormatException(
        'Category $rawId must include a non-empty "category_name".',
      );
    }

    final rawImage =
        (json['category_image'] ?? json['categoryImage'] ?? json['image'] ?? '')
            .toString()
            .trim();

    final rawSection =
        (json['section_title'] ?? json['sectionTitle'] ?? 'Categories')
            .toString()
            .trim();
    final rawFilter =
        (json['filter_key'] ?? json['filterKey'] ?? rawName).toString().trim();
    final rawBg =
        (json['background_color'] ?? json['backgroundColor'] ?? '#EFF6FF')
            .toString()
            .trim();
    final rawBadge = json['badge']?.toString().trim();
    final rawLegacyId =
        (json['legacy_id'] ?? json['legacyId'])?.toString().trim();

    return CatalogCategoryModel(
      catId: rawId,
      categoryName: rawName,
      categoryImage: rawImage,
      sectionTitle: rawSection.isNotEmpty ? rawSection : 'Categories',
      filterKey: rawFilter.isNotEmpty ? rawFilter : rawName,
      backgroundColor: parseHexColor(rawBg),
      badge: (rawBadge != null && rawBadge.isNotEmpty) ? rawBadge : null,
      legacyId:
          (rawLegacyId != null && rawLegacyId.isNotEmpty) ? rawLegacyId : null,
    );
  }

  /// Minimal relational JSON format matching `{category_name, category_image, cat_id}`.
  Map<String, dynamic> toJson({bool includeUiMetadata = false}) {
    final map = <String, dynamic>{
      'cat_id': catId,
      'category_name': categoryName,
      'category_image': categoryImage,
    };
    if (includeUiMetadata) {
      map['section_title'] = sectionTitle;
      map['filter_key'] = filterKey;
      map['background_color'] = formatHexColor(backgroundColor);
      if (badge != null) map['badge'] = badge;
      if (legacyId != null) map['legacy_id'] = legacyId;
    }
    return map;
  }

  static Color parseHexColor(String hex) {
    final normalized = hex.replaceAll('#', '').trim();
    if (normalized.length == 6) {
      final parsed = int.tryParse('FF$normalized', radix: 16);
      if (parsed != null) return Color(parsed);
    } else if (normalized.length == 8) {
      final parsed = int.tryParse(normalized, radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return const Color(0xFFEFF6FF);
  }

  static String formatHexColor(Color color) {
    final argb = color.toARGB32();
    final rgb = (argb & 0x00FFFFFF).toRadixString(16).padLeft(6, '0');
    return '#${rgb.toUpperCase()}';
  }

  @override
  List<Object?> get props => [
        catId,
        categoryName,
        categoryImage,
        sectionTitle,
        filterKey,
        backgroundColor,
        badge,
        legacyId,
      ];
}

/// Relational subcategory record linked to [CatalogCategoryModel.catId]:
/// `{"sub_cat_id": int, "cat_id": int, "subcategory_name": String, "sub_cat_image": String}`.
class CatalogSubCategoryModel extends Equatable {
  final int subCatId;
  final int catId;
  final String subcategoryName;
  final String subCatImage;

  const CatalogSubCategoryModel({
    required this.subCatId,
    required this.catId,
    required this.subcategoryName,
    required this.subCatImage,
  });

  factory CatalogSubCategoryModel.fromJson(Map<String, dynamic> json) {
    final rawSubId = json['sub_cat_id'] ?? json['subCatId'] ?? json['id'];
    if (rawSubId is! int || rawSubId <= 0) {
      throw const FormatException(
        'Each subcategory must include a positive integer "sub_cat_id".',
      );
    }

    final rawCatId = json['cat_id'] ?? json['catId'];
    if (rawCatId is! int || rawCatId <= 0) {
      throw FormatException(
        'Subcategory $rawSubId must include a positive integer "cat_id".',
      );
    }

    final rawName = (json['subcategory_name'] ??
            json['sub_category_name'] ??
            json['subcategoryName'] ??
            json['subCategoryName'] ??
            json['name'] ??
            '')
        .toString()
        .trim();
    if (rawName.isEmpty) {
      throw FormatException(
        'Subcategory $rawSubId must include a non-empty "subcategory_name".',
      );
    }

    final rawImage = (json['sub_cat_image'] ??
            json['subCatImage'] ??
            json['subcategory_image'] ??
            json['image'] ??
            '')
        .toString()
        .trim();

    return CatalogSubCategoryModel(
      subCatId: rawSubId,
      catId: rawCatId,
      subcategoryName: rawName,
      subCatImage: rawImage,
    );
  }

  /// Minimal relational JSON format matching `{subcategory_name, cat_id, sub_cat_image, sub_cat_id}`.
  Map<String, dynamic> toJson() {
    return {
      'sub_cat_id': subCatId,
      'cat_id': catId,
      'subcategory_name': subcategoryName,
      'sub_cat_image': subCatImage,
    };
  }

  @override
  List<Object?> get props => [subCatId, catId, subcategoryName, subCatImage];
}

/// Optional banner configuration in external JSON referencing a [targetCatId].
class CatalogBannerConfig extends Equatable {
  final String title;
  final String image;
  final List<Color> colors;
  final int? targetCatId;
  final String? targetItemId;

  const CatalogBannerConfig({
    required this.title,
    required this.image,
    required this.colors,
    this.targetCatId,
    this.targetItemId,
  });

  factory CatalogBannerConfig.fromJson(Map<String, dynamic> json) {
    final title = (json['title'] ?? '').toString();
    final image = (json['image'] ?? json['emoji'] ?? '').toString().trim();
    final rawColors = (json['colors'] as List<dynamic>?)
            ?.map((c) => CatalogCategoryModel.parseHexColor(c.toString()))
            .toList() ??
        const [Color(0xFF2563EB), Color(0xFF1D4ED8)];
    final targetCatId = json['target_cat_id'] is int
        ? json['target_cat_id'] as int
        : (json['targetCatId'] is int ? json['targetCatId'] as int : null);
    final targetItemId =
        (json['target_item_id'] ?? json['targetItemId'])?.toString();

    return CatalogBannerConfig(
      title: title,
      image: image,
      colors: rawColors.length >= 2
          ? rawColors
          : const [Color(0xFF2563EB), Color(0xFF1D4ED8)],
      targetCatId: targetCatId,
      targetItemId: targetItemId,
    );
  }

  Map<String, dynamic> toJson() => {
        'title': title,
        'image': image,
        'colors': colors.map(CatalogCategoryModel.formatHexColor).toList(),
        if (targetCatId != null) 'target_cat_id': targetCatId,
        if (targetItemId != null) 'target_item_id': targetItemId,
      };

  @override
  List<Object?> get props => [title, image, colors, targetCatId, targetItemId];
}

/// Complete external JSON bundle containing a business type's categories and subcategories.
class BusinessCatalogBundle extends Equatable {
  final BusinessType businessType;
  final String businessCategoryName;
  final String businessCategoryImage;
  final List<CatalogCategoryModel> categories;
  final List<CatalogSubCategoryModel> subcategories;
  final List<CatalogBannerConfig> banners;

  const BusinessCatalogBundle({
    required this.businessType,
    required this.businessCategoryName,
    this.businessCategoryImage = '',
    required this.categories,
    required this.subcategories,
    this.banners = const [],
  });

  bool get isEmpty => categories.isEmpty && subcategories.isEmpty;

  /// Returns all subcategories linked to [catId].
  List<CatalogSubCategoryModel> subcategoriesForCategory(int catId) {
    return subcategories.where((s) => s.catId == catId).toList(growable: false);
  }

  /// Parses and validates an external JSON string/map using the relational
  /// `categories` + `subcategories` schema.
  static BusinessCatalogBundle parseExternalJson(
    String rawJson, {
    required BusinessType businessType,
    required String businessCategoryName,
  }) {
    final dynamic decoded = json.decode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException(
        'JSON root must be an object with "categories" and "subcategories".',
      );
    }

    // Also allow nested business_models wrapper if the caller pasted the full catalog format.
    Map<String, dynamic> targetMap = decoded;
    if (decoded['business_models'] is Map<String, dynamic>) {
      final models = decoded['business_models'] as Map<String, dynamic>;
      final modelKey =
          businessType == BusinessType.services ? 'services' : 'vendor';
      final modelObj = models[modelKey] as Map<String, dynamic>?;
      final match = modelObj?[businessCategoryName];
      if (match is Map<String, dynamic>) {
        targetMap = match;
      } else if (modelObj != null && modelObj.values.isNotEmpty) {
        final first = modelObj.values.first;
        if (first is Map<String, dynamic>) {
          targetMap = first;
        }
      }
    }

    return fromMap(
      targetMap,
      businessType: businessType,
      businessCategoryName: businessCategoryName,
      requireStrictLinks: true,
    );
  }

  static BusinessCatalogBundle fromMap(
    Map<String, dynamic> map, {
    required BusinessType businessType,
    required String businessCategoryName,
    bool requireStrictLinks = false,
  }) {
    final rawCats = map['categories'];
    if (rawCats is! List) {
      throw const FormatException('JSON must contain a "categories" array.');
    }
    final rawSubs = map['subcategories'] ?? const <dynamic>[];
    if (rawSubs is! List) {
      throw const FormatException(
        'JSON "subcategories" must be an array when present.',
      );
    }

    final categories = <CatalogCategoryModel>[];
    final catIds = <int>{};
    for (final entry in rawCats) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException('Each category item must be a JSON object.');
      }
      final cat = CatalogCategoryModel.fromJson(entry);
      if (!catIds.add(cat.catId)) {
        throw FormatException('Duplicate category cat_id ${cat.catId}.');
      }
      categories.add(cat);
    }

    final subcategories = <CatalogSubCategoryModel>[];
    final subCatIds = <int>{};
    for (final entry in rawSubs) {
      if (entry is! Map<String, dynamic>) {
        throw const FormatException(
          'Each subcategory item must be a JSON object.',
        );
      }
      final sub = CatalogSubCategoryModel.fromJson(entry);
      if (!subCatIds.add(sub.subCatId)) {
        throw FormatException(
          'Duplicate subcategory sub_cat_id ${sub.subCatId}.',
        );
      }
      if (requireStrictLinks && !catIds.contains(sub.catId)) {
        throw FormatException(
          'Subcategory "${sub.subcategoryName}" references missing cat_id ${sub.catId}.',
        );
      }
      subcategories.add(sub);
    }

    final banners = <CatalogBannerConfig>[];
    final rawBanners = map['banners'];
    if (rawBanners is List) {
      for (final entry in rawBanners) {
        if (entry is Map<String, dynamic>) {
          banners.add(CatalogBannerConfig.fromJson(entry));
        }
      }
    }

    final catImage = (map['business_type_image'] ??
            map['businessCategoryImage'] ??
            map['icon'] ??
            '')
        .toString()
        .trim();

    return BusinessCatalogBundle(
      businessType: businessType,
      businessCategoryName: businessCategoryName,
      businessCategoryImage: catImage,
      categories: List.unmodifiable(categories),
      subcategories: List.unmodifiable(subcategories),
      banners: List.unmodifiable(banners),
    );
  }

  Map<String, dynamic> toExternalJsonMap({bool includeUiMetadata = false}) {
    return {
      'categories': categories
          .map((c) => c.toJson(includeUiMetadata: includeUiMetadata))
          .toList(),
      'subcategories': subcategories.map((s) => s.toJson()).toList(),
    };
  }

  String toPrettyExternalJson({bool includeUiMetadata = false}) {
    return const JsonEncoder.withIndent('  ')
        .convert(toExternalJsonMap(includeUiMetadata: includeUiMetadata));
  }

  @override
  List<Object?> get props => [
        businessType,
        businessCategoryName,
        businessCategoryImage,
        categories,
        subcategories,
        banners,
      ];
}
