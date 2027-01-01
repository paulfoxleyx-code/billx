import 'package:equatable/equatable.dart';

import 'onboarding_preferences.dart';

/// Inventory management capabilities tailored to each Business Model and Category.
class InventoryCapabilities extends Equatable {
  final bool trackInventory;
  final bool trackCostAndMargin;
  final bool trackExpiryAndBatches;
  final bool allowFractionalQuantities;
  final bool structuredShrinkageReasons;
  final bool enableCycleCountAndShelfLocation;
  final int expiryAlertDays;

  const InventoryCapabilities({
    this.trackInventory = true,
    this.trackCostAndMargin = true,
    this.trackExpiryAndBatches = false,
    this.allowFractionalQuantities = false,
    this.structuredShrinkageReasons = true,
    this.enableCycleCountAndShelfLocation = true,
    int expiryAlertDays = 15,
  }) : expiryAlertDays = expiryAlertDays < 1
            ? 1
            : (expiryAlertDays > 180 ? 180 : expiryAlertDays);

  /// Computes smart default inventory capabilities for any Business Model + Category
  /// selectable on [SelectBusinessTypePage] and [BusinessSetupPage].
  factory InventoryCapabilities.defaultsFor({
    required BusinessType businessType,
    required String category,
  }) {
    if (businessType == BusinessType.services) {
      return const InventoryCapabilities(
        trackInventory: false,
        trackCostAndMargin: false,
        trackExpiryAndBatches: false,
        allowFractionalQuantities: false,
        structuredShrinkageReasons: false,
        enableCycleCountAndShelfLocation: false,
        expiryAlertDays: 15,
      );
    }

    final cat = category.toLowerCase().trim();

    if (cat.contains('grocery') || cat.contains('supermarket')) {
      return const InventoryCapabilities(
        trackInventory: true,
        trackCostAndMargin: true,
        trackExpiryAndBatches: true,
        allowFractionalQuantities: true,
        structuredShrinkageReasons: true,
        enableCycleCountAndShelfLocation: true,
        expiryAlertDays: 15,
      );
    }

    if (cat.contains('pharmacy') || cat.contains('medical')) {
      return const InventoryCapabilities(
        trackInventory: true,
        trackCostAndMargin: true,
        trackExpiryAndBatches: true,
        allowFractionalQuantities: false,
        structuredShrinkageReasons: true,
        enableCycleCountAndShelfLocation: true,
        expiryAlertDays: 30,
      );
    }

    if (cat.contains('cosmetic') ||
        cat.contains('beauty store') ||
        cat.contains('skincare') ||
        cat.contains('fragrance')) {
      return const InventoryCapabilities(
        trackInventory: true,
        trackCostAndMargin: true,
        trackExpiryAndBatches: true,
        allowFractionalQuantities: false,
        structuredShrinkageReasons: true,
        enableCycleCountAndShelfLocation: true,
        expiryAlertDays: 60,
      );
    }

    if (cat.contains('wholesale') ||
        cat.contains('fmcg') ||
        cat.contains('distributor')) {
      return const InventoryCapabilities(
        trackInventory: true,
        trackCostAndMargin: true,
        trackExpiryAndBatches: true,
        allowFractionalQuantities: true,
        structuredShrinkageReasons: true,
        enableCycleCountAndShelfLocation: true,
        expiryAlertDays: 30,
      );
    }

    if (!cat.contains('internet') &&
        (cat.contains('restaurant') ||
            cat.contains('bakery') ||
            cat.contains('cafe') ||
            cat.contains('coffee'))) {
      // Menu dishes, coffee drinks, and snacks are prepared to order by default;
      // food cost & fractional recipe weights are active, and packaged counter
      // goods/expiry stock tracking can be toggled ON in App Settings.
      return const InventoryCapabilities(
        trackInventory: false,
        trackCostAndMargin: true,
        trackExpiryAndBatches: false,
        allowFractionalQuantities: true,
        structuredShrinkageReasons: false,
        enableCycleCountAndShelfLocation: false,
        expiryAlertDays: 7,
      );
    }

    if (cat.contains('hardware') ||
        cat.contains('electrical') ||
        cat.contains('sanitary')) {
      return const InventoryCapabilities(
        trackInventory: true,
        trackCostAndMargin: true,
        trackExpiryAndBatches: false,
        allowFractionalQuantities: true,
        structuredShrinkageReasons: true,
        enableCycleCountAndShelfLocation: true,
        expiryAlertDays: 15,
      );
    }

    // Mobile/Electronics, Clothing/Apparel, Books/Stationery, Other retail
    return const InventoryCapabilities(
      trackInventory: true,
      trackCostAndMargin: true,
      trackExpiryAndBatches: false,
      allowFractionalQuantities: false,
      structuredShrinkageReasons: true,
      enableCycleCountAndShelfLocation: true,
      expiryAlertDays: 15,
    );
  }

  /// Minimal baseline where all extra inventory modules (cost/margin,
  /// batch/expiry FEFO, weighted quantities, shrinkage codes, cycle count/shelf)
  /// start OFF ("optional / not required") unless explicitly enabled by the merchant.
  factory InventoryCapabilities.minimalFor({
    required BusinessType businessType,
    required String category,
  }) {
    final recommended = InventoryCapabilities.defaultsFor(
      businessType: businessType,
      category: category,
    );
    return InventoryCapabilities(
      trackInventory: recommended.trackInventory,
      trackCostAndMargin: false,
      trackExpiryAndBatches: false,
      allowFractionalQuantities: false,
      structuredShrinkageReasons: false,
      enableCycleCountAndShelfLocation: false,
      expiryAlertDays: recommended.expiryAlertDays,
    );
  }

  bool get hasAnyOptionalModule =>
      trackCostAndMargin ||
      trackExpiryAndBatches ||
      allowFractionalQuantities ||
      structuredShrinkageReasons ||
      enableCycleCountAndShelfLocation;

  /// Whether a service category commonly pairs with optional parts/retail stock.
  static bool isHybridCandidateServiceCategory(String category) {
    final cat = category.toLowerCase().trim();
    return cat.contains('repair') ||
        cat.contains('maintenance') ||
        cat.contains('salon') ||
        cat.contains('spa') ||
        cat.contains('healthcare') ||
        cat.contains('clinic') ||
        cat.contains('cleaning');
  }

  /// Concise summary tags describing enabled capabilities.
  List<String> get activeFeatureLabels {
    if (!trackInventory && !trackCostAndMargin) {
      return const ['Billed services only'];
    }
    final labels = <String>[];
    if (trackInventory) labels.add('Stock & par levels');
    if (trackCostAndMargin) labels.add('Cost & profit margin');
    if (trackExpiryAndBatches) labels.add('Batch & expiry (FEFO)');
    if (allowFractionalQuantities) labels.add('Weighted / decimal qty');
    if (structuredShrinkageReasons) labels.add('Wastage & shrinkage codes');
    if (enableCycleCountAndShelfLocation) {
      labels.add('Cycle count & shelf tags');
    }
    return labels;
  }

  /// Single-line summary string for settings subtitles.
  String get summaryLine {
    if (!trackInventory && !hasAnyOptionalModule) {
      return 'Optional modules off (basic billing)';
    }
    if (trackInventory && !hasAnyOptionalModule) {
      return 'Basic stock tracking · Extra modules off';
    }
    final labels = activeFeatureLabels;
    return labels.join(' · ');
  }

  /// Contextual onboarding note explaining why defaults fit this business type.
  static String onboardingNoteFor({
    required BusinessType businessType,
    required String category,
  }) {
    if (businessType == BusinessType.services) {
      if (isHybridCandidateServiceCategory(category)) {
        return 'Service billing is clean by default. If you also sell spare parts or retail products, enable inventory options later in App Settings.';
      }
      return 'Pure service catalog: stock deductions, expiry batches, and aisle counts stay hidden.';
    }

    final cat = category.toLowerCase().trim();
    if (cat.contains('grocery') || cat.contains('supermarket')) {
      return 'Full supermarket pack enabled: FEFO expiry batches, weighted loose produce (kg/g), margin tracking, wastage codes, and aisle cycle counts.';
    }
    if (cat.contains('pharmacy') || cat.contains('medical')) {
      return 'Medical store pack enabled: strict batch & 30-day expiry alerts (FEFO), margin tracking, expired write-offs, and rack cycle counts.';
    }
    if (cat.contains('cosmetic') ||
        cat.contains('beauty store') ||
        cat.contains('skincare') ||
        cat.contains('fragrance')) {
      return 'Cosmetics Manager pack enabled: Brand/Shade/PAO attributes, 60-day expiry alerts (FEFO), counter tester tracking, Beauty Advisor sales, and customer shade profiles.';
    }
    if (cat.contains('wholesale') ||
        cat.contains('fmcg') ||
        cat.contains('distributor')) {
      return 'Wholesale FMCG pack enabled: lot/expiry tracking, bulk fractional weights, margin valuation, shrinkage reasons, and bay cycle counts.';
    }
    if (!cat.contains('internet') &&
        (cat.contains('coffee') ||
            (cat.contains('cafe') && !cat.contains('restaurant')))) {
      return 'Cafe, Coffee & Snacks pack enabled: beverage/snack cost margins & fractional portions active without blocking made-to-order drinks or snacks on stock.';
    }
    if (cat.contains('restaurant') ||
        cat.contains('bakery') ||
        (!cat.contains('internet') && cat.contains('cafe'))) {
      return 'Cost/margin & fractional portions active; made-to-order menu items will not block on stock. Enable packaged item stock/expiry in App Settings if needed.';
    }
    if (cat.contains('hardware') ||
        cat.contains('electrical') ||
        cat.contains('sanitary')) {
      return 'Hardware pack enabled: supports fractional lengths/weights (m, kg, L), cost/margin, bin tags, wastage codes, and cycle counts.';
    }
    if (cat.contains('mobile') || cat.contains('electronics')) {
      return 'Electronics retail pack enabled: stock & par levels, cost/margin, damaged/DOA shrinkage codes, and high-value cycle counts (no expiry clutter).';
    }
    if (cat.contains('clothing') ||
        cat.contains('apparel') ||
        cat.contains('footwear')) {
      return 'Apparel retail pack enabled: unit stock & par levels, cost/margin, defect/shrinkage tracking, rack locations, and cycle counts.';
    }
    if (cat.contains('books') || cat.contains('stationery')) {
      return 'Books & stationery pack enabled: stock & par levels, cost/margin, shrinkage codes, section tags, and cycle counts.';
    }
    return 'Retail defaults enabled: stock & par levels, cost/margin, shrinkage codes, and cycle counts. Toggle batch/expiry or weighted qty in App Settings if needed.';
  }

  InventoryCapabilities copyWith({
    bool? trackInventory,
    bool? trackCostAndMargin,
    bool? trackExpiryAndBatches,
    bool? allowFractionalQuantities,
    bool? structuredShrinkageReasons,
    bool? enableCycleCountAndShelfLocation,
    int? expiryAlertDays,
  }) {
    return InventoryCapabilities(
      trackInventory: trackInventory ?? this.trackInventory,
      trackCostAndMargin: trackCostAndMargin ?? this.trackCostAndMargin,
      trackExpiryAndBatches:
          trackExpiryAndBatches ?? this.trackExpiryAndBatches,
      allowFractionalQuantities:
          allowFractionalQuantities ?? this.allowFractionalQuantities,
      structuredShrinkageReasons:
          structuredShrinkageReasons ?? this.structuredShrinkageReasons,
      enableCycleCountAndShelfLocation: enableCycleCountAndShelfLocation ??
          this.enableCycleCountAndShelfLocation,
      expiryAlertDays: expiryAlertDays ?? this.expiryAlertDays,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'trackInventory': trackInventory,
      'trackCostAndMargin': trackCostAndMargin,
      'trackExpiryAndBatches': trackExpiryAndBatches,
      'allowFractionalQuantities': allowFractionalQuantities,
      'structuredShrinkageReasons': structuredShrinkageReasons,
      'enableCycleCountAndShelfLocation': enableCycleCountAndShelfLocation,
      'expiryAlertDays': expiryAlertDays,
    };
  }

  factory InventoryCapabilities.fromJson(
    Map<String, dynamic> json, {
    InventoryCapabilities fallback = const InventoryCapabilities(),
  }) {
    return InventoryCapabilities(
      trackInventory:
          json['trackInventory'] as bool? ?? fallback.trackInventory,
      trackCostAndMargin:
          json['trackCostAndMargin'] as bool? ?? fallback.trackCostAndMargin,
      trackExpiryAndBatches: json['trackExpiryAndBatches'] as bool? ??
          fallback.trackExpiryAndBatches,
      allowFractionalQuantities: json['allowFractionalQuantities'] as bool? ??
          fallback.allowFractionalQuantities,
      structuredShrinkageReasons: json['structuredShrinkageReasons'] as bool? ??
          fallback.structuredShrinkageReasons,
      enableCycleCountAndShelfLocation:
          json['enableCycleCountAndShelfLocation'] as bool? ??
              fallback.enableCycleCountAndShelfLocation,
      expiryAlertDays:
          (json['expiryAlertDays'] as num?)?.toInt() ?? fallback.expiryAlertDays,
    );
  }

  @override
  List<Object?> get props => [
        trackInventory,
        trackCostAndMargin,
        trackExpiryAndBatches,
        allowFractionalQuantities,
        structuredShrinkageReasons,
        enableCycleCountAndShelfLocation,
        expiryAlertDays,
      ];
}
