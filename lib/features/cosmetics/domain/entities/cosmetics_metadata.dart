import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/utils/inventory_capabilities_helper.dart';

/// Centralized feature gate ensuring Cosmetics-only senior-manager modules
/// appear strictly when the active business category is Cosmetics.
class CosmeticsFeatureGate {
  const CosmeticsFeatureGate._();

  static const String categoryName = 'Cosmetics & Beauty Store';

  /// Returns `true` when [businessType] and [category] represent a Cosmetics
  /// retail/wholesale store (never `true` for Services or unrelated retail).
  static bool isCosmeticsBusiness({
    required BusinessType businessType,
    required String category,
  }) {
    if (businessType == BusinessType.services) return false;
    final lower = category.toLowerCase().trim();
    if (lower.isEmpty || lower.contains('salon')) return false;
    return lower.contains('cosmetic') ||
        lower.contains('beauty store') ||
        lower.contains('beauty &') ||
        lower.contains('skincare') ||
        lower.contains('fragrance');
  }

  static bool isActiveForPrefs(OnboardingPreferences? prefs) {
    if (prefs == null) return false;
    return isCosmeticsBusiness(
      businessType: prefs.businessType,
      category: prefs.businessCategory,
    );
  }

  static bool isActiveForContext(
    BuildContext context, {
    bool listen = true,
  }) {
    final prefs = tryReadOnboardingPreferences(context, listen: listen);
    return isActiveForPrefs(prefs);
  }
}

/// Cosmetics-specific SKU attributes persisted alongside core [ProductItem].
class CosmeticsProductMeta extends Equatable {
  final String productId;
  final String brand;
  final String shadeName;
  final String shadeHex;
  final String packSize;
  final String skinOrHairType;
  final String paoMonths;
  final int testerUnits;
  final String supplierName;

  const CosmeticsProductMeta({
    required this.productId,
    this.brand = '',
    this.shadeName = '',
    this.shadeHex = '',
    this.packSize = '',
    this.skinOrHairType = '',
    this.paoMonths = '',
    this.testerUnits = 0,
    this.supplierName = '',
  });

  bool get hasBrand => brand.trim().isNotEmpty;
  bool get hasShade => shadeName.trim().isNotEmpty;
  bool get hasPackSize => packSize.trim().isNotEmpty;

  bool get hasAnyAttribute =>
      hasBrand ||
      hasShade ||
      hasPackSize ||
      skinOrHairType.trim().isNotEmpty ||
      paoMonths.trim().isNotEmpty ||
      testerUnits > 0 ||
      supplierName.trim().isNotEmpty;

  Color? get parsedShadeColor => parseHexColor(shadeHex);

  static Color? parseHexColor(String raw) {
    var clean = raw.trim().replaceFirst('#', '');
    if (clean.length == 6) {
      clean = 'FF$clean';
    }
    if (clean.length != 8) return null;
    final parsed = int.tryParse(clean, radix: 16);
    if (parsed == null) return null;
    return Color(parsed);
  }

  CosmeticsProductMeta copyWith({
    String? productId,
    String? brand,
    String? shadeName,
    String? shadeHex,
    String? packSize,
    String? skinOrHairType,
    String? paoMonths,
    int? testerUnits,
    String? supplierName,
  }) {
    return CosmeticsProductMeta(
      productId: productId ?? this.productId,
      brand: brand ?? this.brand,
      shadeName: shadeName ?? this.shadeName,
      shadeHex: shadeHex ?? this.shadeHex,
      packSize: packSize ?? this.packSize,
      skinOrHairType: skinOrHairType ?? this.skinOrHairType,
      paoMonths: paoMonths ?? this.paoMonths,
      testerUnits: testerUnits ?? this.testerUnits,
      supplierName: supplierName ?? this.supplierName,
    );
  }

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'brand': brand,
        'shadeName': shadeName,
        'shadeHex': shadeHex,
        'packSize': packSize,
        'skinOrHairType': skinOrHairType,
        'paoMonths': paoMonths,
        'testerUnits': testerUnits,
        'supplierName': supplierName,
      };

  factory CosmeticsProductMeta.fromJson(Map<String, dynamic> json) {
    return CosmeticsProductMeta(
      productId: json['productId'] as String,
      brand: (json['brand'] as String?) ?? '',
      shadeName: (json['shadeName'] as String?) ?? '',
      shadeHex: (json['shadeHex'] as String?) ?? '',
      packSize: (json['packSize'] as String?) ?? '',
      skinOrHairType: (json['skinOrHairType'] as String?) ?? '',
      paoMonths: (json['paoMonths'] as String?) ?? '',
      testerUnits: (json['testerUnits'] as num?)?.toInt() ?? 0,
      supplierName: (json['supplierName'] as String?) ?? '',
    );
  }

  @override
  List<Object?> get props => [
        productId,
        brand,
        shadeName,
        shadeHex,
        packSize,
        skinOrHairType,
        paoMonths,
        testerUnits,
        supplierName,
      ];
}

/// Records a cosmetic shade previously bought by a customer for repeat lookup.
class CosmeticsPurchaseShadeRecord extends Equatable {
  final String productId;
  final String productName;
  final String brand;
  final String shadeName;
  final String shadeHex;
  final String invoiceNumber;
  final DateTime purchasedAt;

  const CosmeticsPurchaseShadeRecord({
    required this.productId,
    required this.productName,
    this.brand = '',
    this.shadeName = '',
    this.shadeHex = '',
    required this.invoiceNumber,
    required this.purchasedAt,
  });

  Map<String, dynamic> toJson() => {
        'productId': productId,
        'productName': productName,
        'brand': brand,
        'shadeName': shadeName,
        'shadeHex': shadeHex,
        'invoiceNumber': invoiceNumber,
        'purchasedAt': purchasedAt.toUtc().toIso8601String(),
      };

  factory CosmeticsPurchaseShadeRecord.fromJson(Map<String, dynamic> json) {
    return CosmeticsPurchaseShadeRecord(
      productId: (json['productId'] as String?) ?? '',
      productName: (json['productName'] as String?) ?? '',
      brand: (json['brand'] as String?) ?? '',
      shadeName: (json['shadeName'] as String?) ?? '',
      shadeHex: (json['shadeHex'] as String?) ?? '',
      invoiceNumber: (json['invoiceNumber'] as String?) ?? '',
      purchasedAt:
          DateTime.tryParse((json['purchasedAt'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        productId,
        productName,
        brand,
        shadeName,
        shadeHex,
        invoiceNumber,
        purchasedAt,
      ];
}

/// Customer skin/hair type and past shade preferences for Cosmetics CRM.
class CosmeticsPartyProfile extends Equatable {
  final String partyId;
  final String skinType;
  final String preferredBrands;
  final String shadeNotes;
  final List<CosmeticsPurchaseShadeRecord> shadeHistory;

  const CosmeticsPartyProfile({
    required this.partyId,
    this.skinType = '',
    this.preferredBrands = '',
    this.shadeNotes = '',
    this.shadeHistory = const [],
  });

  bool get hasDetails =>
      skinType.trim().isNotEmpty ||
      preferredBrands.trim().isNotEmpty ||
      shadeNotes.trim().isNotEmpty ||
      shadeHistory.isNotEmpty;

  CosmeticsPartyProfile copyWith({
    String? partyId,
    String? skinType,
    String? preferredBrands,
    String? shadeNotes,
    List<CosmeticsPurchaseShadeRecord>? shadeHistory,
  }) {
    return CosmeticsPartyProfile(
      partyId: partyId ?? this.partyId,
      skinType: skinType ?? this.skinType,
      preferredBrands: preferredBrands ?? this.preferredBrands,
      shadeNotes: shadeNotes ?? this.shadeNotes,
      shadeHistory: shadeHistory ?? this.shadeHistory,
    );
  }

  Map<String, dynamic> toJson() => {
        'partyId': partyId,
        'skinType': skinType,
        'preferredBrands': preferredBrands,
        'shadeNotes': shadeNotes,
        'shadeHistory': shadeHistory.map((e) => e.toJson()).toList(),
      };

  factory CosmeticsPartyProfile.fromJson(Map<String, dynamic> json) {
    return CosmeticsPartyProfile(
      partyId: json['partyId'] as String,
      skinType: (json['skinType'] as String?) ?? '',
      preferredBrands: (json['preferredBrands'] as String?) ?? '',
      shadeNotes: (json['shadeNotes'] as String?) ?? '',
      shadeHistory: (json['shadeHistory'] as List<dynamic>?)
              ?.map(
                (e) => CosmeticsPurchaseShadeRecord.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
    );
  }

  @override
  List<Object?> get props => [
        partyId,
        skinType,
        preferredBrands,
        shadeNotes,
        shadeHistory,
      ];
}

/// Beauty Advisor / Counter Staff profile for sales & commission attribution.
class CosmeticsAdvisor extends Equatable {
  final String id;
  final String name;
  final String specialty;
  final double commissionPercent;

  const CosmeticsAdvisor({
    required this.id,
    required this.name,
    this.specialty = 'Beauty Advisor',
    this.commissionPercent = 3.0,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'specialty': specialty,
        'commissionPercent': commissionPercent,
      };

  factory CosmeticsAdvisor.fromJson(Map<String, dynamic> json) {
    return CosmeticsAdvisor(
      id: json['id'] as String,
      name: json['name'] as String,
      specialty: (json['specialty'] as String?) ?? 'Beauty Advisor',
      commissionPercent:
          (json['commissionPercent'] as num?)?.toDouble() ?? 3.0,
    );
  }

  @override
  List<Object?> get props => [id, name, specialty, commissionPercent];
}

/// Attribution record linking a finalized cosmetics sale to a Beauty Advisor.
class CosmeticsInvoiceTag extends Equatable {
  final String invoiceNumber;
  final String advisorName;
  final double commissionPercent;
  final double totalAmount;
  final List<String> itemBrands;
  final List<String> itemCategories;
  final DateTime createdAt;

  const CosmeticsInvoiceTag({
    required this.invoiceNumber,
    required this.advisorName,
    required this.commissionPercent,
    required this.totalAmount,
    this.itemBrands = const [],
    this.itemCategories = const [],
    required this.createdAt,
  });

  double get commissionAmount =>
      totalAmount * (commissionPercent.clamp(0.0, 100.0) / 100.0);

  Map<String, dynamic> toJson() => {
        'invoiceNumber': invoiceNumber,
        'advisorName': advisorName,
        'commissionPercent': commissionPercent,
        'totalAmount': totalAmount,
        'itemBrands': itemBrands,
        'itemCategories': itemCategories,
        'createdAt': createdAt.toUtc().toIso8601String(),
      };

  factory CosmeticsInvoiceTag.fromJson(Map<String, dynamic> json) {
    return CosmeticsInvoiceTag(
      invoiceNumber: json['invoiceNumber'] as String,
      advisorName: (json['advisorName'] as String?) ?? '',
      commissionPercent:
          (json['commissionPercent'] as num?)?.toDouble() ?? 0.0,
      totalAmount: (json['totalAmount'] as num?)?.toDouble() ?? 0.0,
      itemBrands: (json['itemBrands'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      itemCategories: (json['itemCategories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      createdAt:
          DateTime.tryParse((json['createdAt'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        invoiceNumber,
        advisorName,
        commissionPercent,
        totalAmount,
        itemBrands,
        itemCategories,
        createdAt,
      ];
}

/// Audit log entry whenever sellable stock is moved to a counter tester/sample.
class CosmeticsTesterLog extends Equatable {
  final String id;
  final String productId;
  final String productName;
  final String brand;
  final String shadeName;
  final int units;
  final double unitCost;
  final String issuedBy;
  final DateTime issuedAt;

  const CosmeticsTesterLog({
    required this.id,
    required this.productId,
    required this.productName,
    this.brand = '',
    this.shadeName = '',
    required this.units,
    required this.unitCost,
    this.issuedBy = 'Manager',
    required this.issuedAt,
  });

  double get totalCost => units * unitCost;

  Map<String, dynamic> toJson() => {
        'id': id,
        'productId': productId,
        'productName': productName,
        'brand': brand,
        'shadeName': shadeName,
        'units': units,
        'unitCost': unitCost,
        'issuedBy': issuedBy,
        'issuedAt': issuedAt.toUtc().toIso8601String(),
      };

  factory CosmeticsTesterLog.fromJson(Map<String, dynamic> json) {
    return CosmeticsTesterLog(
      id: json['id'] as String,
      productId: (json['productId'] as String?) ?? '',
      productName: (json['productName'] as String?) ?? '',
      brand: (json['brand'] as String?) ?? '',
      shadeName: (json['shadeName'] as String?) ?? '',
      units: (json['units'] as num?)?.toInt() ?? 1,
      unitCost: (json['unitCost'] as num?)?.toDouble() ?? 0.0,
      issuedBy: (json['issuedBy'] as String?) ?? 'Manager',
      issuedAt:
          DateTime.tryParse((json['issuedAt'] as String?) ?? '')?.toLocal() ??
              DateTime.now(),
    );
  }

  @override
  List<Object?> get props => [
        id,
        productId,
        productName,
        brand,
        shadeName,
        units,
        unitCost,
        issuedBy,
        issuedAt,
      ];
}
