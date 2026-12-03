import 'dart:convert';
import 'package:flutter/services.dart';

/// Immutable versioned tax rate regime (e.g. India GST 2.0 Sep 2025 vs legacy
/// GST 1.0 pre-Sep 2025).
class TaxSlabVersion {
  final String regimeId;
  final DateTime effectiveFrom;
  final DateTime? effectiveTo;
  final List<double> slabs;
  final double defaultRate;
  final String? note;

  const TaxSlabVersion({
    required this.regimeId,
    required this.effectiveFrom,
    this.effectiveTo,
    required this.slabs,
    required this.defaultRate,
    this.note,
  });

  bool isEffectiveOn(DateTime date) {
    final normalized = DateTime.utc(date.year, date.month, date.day);
    final from = DateTime.utc(
      effectiveFrom.year,
      effectiveFrom.month,
      effectiveFrom.day,
    );
    if (normalized.isBefore(from)) return false;
    if (effectiveTo != null) {
      final to = DateTime.utc(
        effectiveTo!.year,
        effectiveTo!.month,
        effectiveTo!.day,
      );
      if (normalized.isAfter(to)) return false;
    }
    return true;
  }

  factory TaxSlabVersion.fromJson(Map<String, dynamic> json) {
    final rawSlabs = (json['slabs'] as List<dynamic>? ?? const [])
        .map((e) => (e as num).toDouble())
        .toList(growable: false);
    final effectiveFrom = DateTime.parse(json['effectiveFrom'].toString());
    final rawTo = json['effectiveTo']?.toString();
    return TaxSlabVersion(
      regimeId: json['regimeId'].toString(),
      effectiveFrom: effectiveFrom,
      effectiveTo:
          rawTo != null && rawTo.isNotEmpty ? DateTime.parse(rawTo) : null,
      slabs: List<double>.unmodifiable(rawSlabs),
      defaultRate: (json['defaultRate'] as num?)?.toDouble() ?? 0.0,
      note: json['note']?.toString(),
    );
  }
}

class CountryTaxRuleSet {
  final String countryCode;
  final String currency;
  final String rateMode;
  final bool allowsCustomBusinessRate;
  final List<TaxSlabVersion> versions;

  const CountryTaxRuleSet({
    required this.countryCode,
    required this.currency,
    required this.rateMode,
    required this.allowsCustomBusinessRate,
    required this.versions,
  });

  factory CountryTaxRuleSet.fromJson(String code, Map<String, dynamic> json) {
    final rawVersions = (json['versions'] as List<dynamic>? ?? const [])
        .whereType<Map<String, dynamic>>()
        .map(TaxSlabVersion.fromJson)
        .toList(growable: false);
    return CountryTaxRuleSet(
      countryCode: code.toUpperCase(),
      currency: (json['currency']?.toString() ?? 'USD').toUpperCase(),
      rateMode: json['rateMode']?.toString() ?? 'slabs',
      allowsCustomBusinessRate: json['allowsCustomBusinessRate'] == true,
      versions: List<TaxSlabVersion>.unmodifiable(rawVersions),
    );
  }
}

/// Loads and resolves versioned tax rates per country and supply/invoice date.
///
/// Embedded defaults mirror `assets/data/tax_rates_catalog.json` so domain and
/// pure-Dart unit tests remain deterministic even before `rootBundle` loads.
class TaxRulesCatalog {
  const TaxRulesCatalog._();

  static const String assetPath = 'assets/data/tax_rates_catalog.json';

  /// Official effective date of India's 56th GST Council slab reform (GST 2.0).
  static final DateTime indiaGstReformDate = DateTime.utc(2025, 9, 22);

  static String _catalogVersion = '2026.06';
  static Map<String, CountryTaxRuleSet>? _loadedCountries;

  static String get catalogVersion => _catalogVersion;

  static final Map<String, CountryTaxRuleSet> _embeddedFallback = {
    'IN': CountryTaxRuleSet(
      countryCode: 'IN',
      currency: 'INR',
      rateMode: 'slabs',
      allowsCustomBusinessRate: false,
      versions: [
        TaxSlabVersion(
          regimeId: 'IN_GST_2025_09_V2',
          effectiveFrom: DateTime.utc(2025, 9, 22),
          slabs: const [0.0, 5.0, 18.0, 40.0],
          defaultRate: 18.0,
          note:
              'GST 2.0: Consolidated 0%, 5%, 18% standard, 40% sin/luxury slabs.',
        ),
        TaxSlabVersion(
          regimeId: 'IN_GST_2017_07_V1',
          effectiveFrom: DateTime.utc(2017, 7, 1),
          effectiveTo: DateTime.utc(2025, 9, 21),
          slabs: const [0.0, 5.0, 12.0, 18.0, 28.0],
          defaultRate: 18.0,
          note: 'Legacy GST 1.0 slabs kept for pre-22-Sep-2025 invoices.',
        ),
      ],
    ),
    'AE': CountryTaxRuleSet(
      countryCode: 'AE',
      currency: 'AED',
      rateMode: 'slabs',
      allowsCustomBusinessRate: false,
      versions: [
        TaxSlabVersion(
          regimeId: 'AE_VAT_2018',
          effectiveFrom: DateTime.utc(2018, 1, 1),
          slabs: const [0.0, 5.0],
          defaultRate: 5.0,
        ),
      ],
    ),
    'SA': CountryTaxRuleSet(
      countryCode: 'SA',
      currency: 'SAR',
      rateMode: 'slabs',
      allowsCustomBusinessRate: false,
      versions: [
        TaxSlabVersion(
          regimeId: 'SA_VAT_2020',
          effectiveFrom: DateTime.utc(2020, 7, 1),
          slabs: const [0.0, 15.0],
          defaultRate: 15.0,
        ),
      ],
    ),
    'US': CountryTaxRuleSet(
      countryCode: 'US',
      currency: 'USD',
      rateMode: 'custom_per_business',
      allowsCustomBusinessRate: true,
      versions: [
        TaxSlabVersion(
          regimeId: 'US_CUSTOM_STATE_LOCAL',
          effectiveFrom: DateTime.utc(2000, 1, 1),
          slabs: const [],
          defaultRate: 0.0,
        ),
      ],
    ),
    'CA': CountryTaxRuleSet(
      countryCode: 'CA',
      currency: 'CAD',
      rateMode: 'custom_per_business',
      allowsCustomBusinessRate: true,
      versions: [
        TaxSlabVersion(
          regimeId: 'CA_CUSTOM_GST_HST_PST',
          effectiveFrom: DateTime.utc(2000, 1, 1),
          slabs: const [],
          defaultRate: 5.0,
        ),
      ],
    ),
    'GB': CountryTaxRuleSet(
      countryCode: 'GB',
      currency: 'GBP',
      rateMode: 'slabs',
      allowsCustomBusinessRate: false,
      versions: [
        TaxSlabVersion(
          regimeId: 'GB_VAT_2011',
          effectiveFrom: DateTime.utc(2011, 1, 4),
          slabs: const [0.0, 5.0, 20.0],
          defaultRate: 20.0,
        ),
      ],
    ),
    'AU': CountryTaxRuleSet(
      countryCode: 'AU',
      currency: 'AUD',
      rateMode: 'slabs',
      allowsCustomBusinessRate: false,
      versions: [
        TaxSlabVersion(
          regimeId: 'AU_GST_2000',
          effectiveFrom: DateTime.utc(2000, 7, 1),
          slabs: const [0.0, 10.0],
          defaultRate: 10.0,
        ),
      ],
    ),
    'OTHER': CountryTaxRuleSet(
      countryCode: 'OTHER',
      currency: 'USD',
      rateMode: 'custom_per_business',
      allowsCustomBusinessRate: true,
      versions: [
        TaxSlabVersion(
          regimeId: 'OTHER_CUSTOM',
          effectiveFrom: DateTime.utc(2000, 1, 1),
          slabs: const [],
          defaultRate: 0.0,
        ),
      ],
    ),
  };

  /// Loads `assets/data/tax_rates_catalog.json` if not yet cached.
  static Future<void> ensureLoaded() async {
    if (_loadedCountries != null) return;
    try {
      final raw = await rootBundle.loadString(assetPath);
      loadFromJsonString(raw);
    } catch (_) {
      // Fall back silently to embedded versioned table in pure-Dart tests.
    }
  }

  /// Parses versioned tax rules from a JSON string (exposed for tests and
  /// `ensureLoaded`).
  static void loadFromJsonString(String rawJson) {
    final decoded = jsonDecode(rawJson) as Map<String, dynamic>;
    _catalogVersion = decoded['catalogVersion']?.toString() ?? _catalogVersion;
    final rawCountries = decoded['countries'];
    if (rawCountries is Map<String, dynamic>) {
      final parsed = <String, CountryTaxRuleSet>{};
      for (final entry in rawCountries.entries) {
        if (entry.value is Map<String, dynamic>) {
          parsed[entry.key.toUpperCase()] = CountryTaxRuleSet.fromJson(
            entry.key,
            entry.value as Map<String, dynamic>,
          );
        }
      }
      if (parsed.isNotEmpty) {
        _loadedCountries = parsed;
      }
    }
  }

  static void resetCacheForTesting() {
    _loadedCountries = null;
    _catalogVersion = '2026.06';
  }

  static String normalizeCountryCode(String? countryCodeOrName) {
    final clean = (countryCodeOrName ?? '').trim().toUpperCase();
    if (clean.isEmpty || clean == 'INDIA' || clean == 'IN') return 'IN';
    if (clean == 'UNITED ARAB EMIRATES' || clean == 'UAE' || clean == 'AE') {
      return 'AE';
    }
    if (clean == 'SAUDI ARABIA' || clean == 'SA' || clean == 'KSA') return 'SA';
    if (clean == 'UNITED STATES' || clean == 'USA' || clean == 'US') {
      return 'US';
    }
    if (clean == 'UNITED KINGDOM' || clean == 'UK' || clean == 'GB') {
      return 'GB';
    }
    if (clean == 'CANADA' || clean == 'CA') return 'CA';
    if (clean == 'AUSTRALIA' || clean == 'AU') return 'AU';
    if (_table.containsKey(clean)) return clean;
    return 'OTHER';
  }

  static Map<String, CountryTaxRuleSet> get _table =>
      _loadedCountries ?? _embeddedFallback;

  static CountryTaxRuleSet rulesForCountry(String? countryCodeOrName) {
    final code = normalizeCountryCode(countryCodeOrName);
    return _table[code] ?? _table['OTHER']!;
  }

  static String resolveCurrencyForCountry(String? countryCodeOrName) =>
      rulesForCountry(countryCodeOrName).currency;

  static bool isCustomRateCountry(String? countryCodeOrName) =>
      rulesForCountry(countryCodeOrName).allowsCustomBusinessRate;

  /// Returns the effective [TaxSlabVersion] for [countryCodeOrName] on [date].
  static TaxSlabVersion activeRegimeFor({
    required String? countryCodeOrName,
    DateTime? date,
  }) {
    final rules = rulesForCountry(countryCodeOrName);
    final effectiveDate = date ?? DateTime.now();
    for (final v in rules.versions) {
      if (v.isEffectiveOn(effectiveDate)) {
        return v;
      }
    }
    return rules.versions.first;
  }

  /// Returns the selectable tax rates for an invoice dated [invoiceDate].
  ///
  /// For India on/after September 22, 2025, returns GST 2.0 rates
  /// `[0, 5, 18, 40]`. For pre-reform existing invoices (`< 2025-09-22`),
  /// retains legacy `[0, 5, 12, 18, 28]`. If [isExistingInvoice] is `true` and
  /// [existingInvoiceRate] is supplied (for example legacy 12% or 28%), that
  /// rate stays selectable only for that existing invoice.
  static List<double> offeredRatesForInvoice({
    required String? countryCodeOrName,
    DateTime? invoiceDate,
    bool isExistingInvoice = false,
    double? existingInvoiceRate,
  }) {
    final effectiveDate = invoiceDate ?? DateTime.now();
    final regime = activeRegimeFor(
      countryCodeOrName: countryCodeOrName,
      date: effectiveDate,
    );
    final slabs = List<double>.from(regime.slabs);
    if (isExistingInvoice &&
        existingInvoiceRate != null &&
        !slabs.contains(existingInvoiceRate)) {
      slabs.add(existingInvoiceRate);
      slabs.sort();
    }
    return List<double>.unmodifiable(slabs);
  }

  /// True when [rate] belongs only to a retired historical slab on [date]
  /// (e.g., 12% or 28% for India GST on/after Sep 22, 2025).
  static bool isRetiredHistoricalSlab({
    required String? countryCodeOrName,
    required double rate,
    DateTime? date,
  }) {
    final rules = rulesForCountry(countryCodeOrName);
    if (rules.allowsCustomBusinessRate) return false;
    final active = activeRegimeFor(
      countryCodeOrName: countryCodeOrName,
      date: date,
    );
    if (active.slabs.contains(rate)) return false;
    return rules.versions.any((v) => v.slabs.contains(rate));
  }
}
