import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/services/network_connectivity.dart';
import '../../domain/entities/barcode_lookup_result.dart';
import '../../domain/services/barcode_payload_parser.dart';

/// Catalog entry resolved from the offline external JSON file, on-device
/// learned barcode history, or remote GS1 product lookup.
class BarcodeCatalogEntry extends Equatable {
  final String barcode;
  final String productName;
  final String unit;
  final String? brand;
  final double? price;
  final double? mrp;
  final double? gstRate;
  final String? hsnSac;
  final String? subCategory;

  const BarcodeCatalogEntry({
    required this.barcode,
    required this.productName,
    required this.unit,
    this.brand,
    this.price,
    this.mrp,
    this.gstRate,
    this.hsnSac,
    this.subCategory,
  });

  factory BarcodeCatalogEntry.fromJson(Map<String, dynamic> json) {
    final code = (json['barcode'] ?? json['code'] ?? '').toString().trim();
    final name =
        (json['product_name'] ?? json['productName'] ?? json['name'] ?? '')
            .toString()
            .trim();
    final rawUnit =
        (json['unit'] ?? json['uom'] ?? json['quantity'] ?? 'piece')
            .toString()
            .trim();
    if (code.isEmpty || name.isEmpty) {
      throw const FormatException(
        'Barcode catalog entry requires non-empty "barcode" and "product_name".',
      );
    }

    double? parseNum(dynamic val) {
      if (val == null) return null;
      if (val is num) return val.toDouble();
      return double.tryParse(val.toString().trim());
    }

    String? parseStr(dynamic val) {
      if (val == null) return null;
      final s = val.toString().trim();
      return s.isEmpty ? null : s;
    }

    return BarcodeCatalogEntry(
      barcode: code,
      productName: name,
      unit: BarcodePayloadParser.normalizeUnit(rawUnit) ?? 'piece',
      brand: parseStr(json['brand']),
      price: parseNum(json['price'] ?? json['selling_price']),
      mrp: parseNum(json['mrp']),
      gstRate: parseNum(json['gst_rate'] ?? json['gst']),
      hsnSac: parseStr(json['hsn_sac'] ?? json['hsn']),
      subCategory: parseStr(json['sub_category'] ?? json['subcategory']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'barcode': barcode,
      'product_name': productName,
      'unit': unit,
      if (brand != null) 'brand': brand,
      if (price != null) 'price': price,
      if (mrp != null) 'mrp': mrp,
      if (gstRate != null) 'gst_rate': gstRate,
      if (hsnSac != null) 'hsn_sac': hsnSac,
      if (subCategory != null) 'sub_category': subCategory,
    };
  }

  @override
  List<Object?> get props => [
        barcode,
        productName,
        unit,
        brand,
        price,
        mrp,
        gstRate,
        hsnSac,
        subCategory,
      ];
}

typedef BarcodeRemoteFetcher = Future<BarcodeCatalogEntry?> Function(
  String barcode,
);

/// Resolves scanned manufacturer/store barcodes against:
/// 1. Previously learned/saved barcodes on device ([SharedPreferences]),
/// 2. Bundled external reference catalog (`assets/data/barcode_product_catalog.json`),
/// 3. Optional online Open Food Facts GTIN lookup (manufacturer GTINs only,
///    never internal store/custom barcodes).
class BarcodeCatalogDataSource {
  static const String assetPath = 'assets/data/barcode_product_catalog.json';
  static const String _learnedPrefsKey = 'billx_learned_barcode_catalog_v1';
  static const int _maxLearnedEntries = 300;

  final SharedPreferences? sharedPreferences;
  final BarcodeRemoteFetcher? remoteFetcher;
  final Future<bool> Function()? internetChecker;

  Map<String, BarcodeCatalogEntry>? _bundledEntries;
  Future<void>? _loadingFuture;
  final Map<String, BarcodeCatalogEntry> _learnedMemoryCache = {};

  BarcodeCatalogDataSource({
    this.sharedPreferences,
    this.remoteFetcher,
    this.internetChecker,
  });

  bool get isLoaded => _bundledEntries != null;

  @visibleForTesting
  void resetCache() {
    _bundledEntries = null;
    _loadingFuture = null;
    _learnedMemoryCache.clear();
  }

  Future<void> ensureLoaded() async {
    if (_bundledEntries != null) return;
    if (_loadingFuture != null) return _loadingFuture!;
    _loadingFuture = () async {
      try {
        final data = await rootBundle.load(assetPath);
        final raw = utf8.decode(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        loadFromRawJson(raw);
      } catch (_) {
        _bundledEntries ??= <String, BarcodeCatalogEntry>{};
      } finally {
        _loadingFuture = null;
      }
    }();
    return _loadingFuture!;
  }

  void loadFromRawJson(String rawJson) {
    final decoded = jsonDecode(rawJson);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Barcode catalog JSON root must be a map.');
    }
    final list = decoded['products'] as List<dynamic>? ?? const [];
    final map = <String, BarcodeCatalogEntry>{};
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        final entry = BarcodeCatalogEntry.fromJson(item);
        map[entry.barcode] = entry;
      }
    }
    _bundledEntries = map;
  }

  /// Persists a user-verified barcode -> (name, unit, ...) mapping on device
  /// so re-scanning any previously saved product fills details instantaneously.
  Future<void> learnBarcode(BarcodeCatalogEntry entry) async {
    final code = entry.barcode.trim();
    final name = entry.productName.trim();
    if (code.isEmpty || name.isEmpty) return;

    final map = await _readLearnedEntries();
    map.remove(code);
    map[code] = entry;
    while (map.length > _maxLearnedEntries) {
      map.remove(map.keys.first);
    }

    _learnedMemoryCache
      ..clear()
      ..addAll(map);

    final prefs = sharedPreferences ?? await _tryGetPrefs();
    if (prefs != null) {
      final serialized = map.map((k, v) => MapEntry(k, v.toJson()));
      await prefs.setString(_learnedPrefsKey, jsonEncode(serialized));
    }
  }

  Future<({BarcodeCatalogEntry entry, BarcodeLookupSource source})?>
      lookupBarcode(String barcode) async {
    final code = barcode.trim();
    if (code.isEmpty) return null;

    await ensureLoaded();

    // 1. Check learned merchant history
    final learned = await _readLearnedEntries();
    final learnedHit = learned[code];
    if (learnedHit != null) {
      return (entry: learnedHit, source: BarcodeLookupSource.learnedHistory);
    }

    // 2. Check bundled external JSON catalog
    final bundledHit = _bundledEntries?[code];
    if (bundledHit != null) {
      return (entry: bundledHit, source: BarcodeLookupSource.externalCatalog);
    }

    // 3. Optional remote Open Food Facts lookup for public manufacturer GTINs
    if (!BarcodePayloadParser.isLookupEligibleManufacturerGtin(code)) {
      return null;
    }

    final remoteEntry = await _fetchFromRemote(code);
    if (remoteEntry != null) {
      return (entry: remoteEntry, source: BarcodeLookupSource.externalCatalog);
    }
    return null;
  }

  Future<BarcodeCatalogEntry?> _fetchFromRemote(String code) async {
    if (remoteFetcher != null) {
      try {
        return await remoteFetcher!(code);
      } catch (_) {
        return null;
      }
    }

    final checkInternet = internetChecker ?? NetworkConnectivity.hasInternet;
    if (!await checkInternet()) {
      return null;
    }

    // Never make real external network requests during automated `flutter test` runs.
    if (Platform.environment.containsKey('FLUTTER_TEST')) {
      return null;
    }

    return _fetchOpenFoodFacts(code);
  }

  Future<BarcodeCatalogEntry?> _fetchOpenFoodFacts(String code) async {
    HttpClient? client;
    try {
      client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 3);
      final uri = Uri.parse(
        'https://world.openfoodfacts.org/api/v2/product/$code.json'
        '?fields=product_name,product_name_en,quantity,brands',
      );
      final request = await client
          .getUrl(uri)
          .timeout(const Duration(seconds: 3));
      request.headers.set(HttpHeaders.userAgentHeader, 'BillX-POS/1.0');
      final response = await request.close().timeout(const Duration(seconds: 3));
      if (response.statusCode != HttpStatus.ok) {
        return null;
      }
      final body = await response
          .transform(utf8.decoder)
          .join()
          .timeout(const Duration(seconds: 3));
      final jsonMap = jsonDecode(body);
      if (jsonMap is! Map<String, dynamic>) return null;
      if (jsonMap['status'] != 1) return null;

      final product = jsonMap['product'];
      if (product is! Map<String, dynamic>) return null;

      final rawName =
          (product['product_name_en'] ?? product['product_name'] ?? '')
              .toString()
              .trim();
      final rawBrand = (product['brands'] ?? '').toString().trim();
      final rawQty = (product['quantity'] ?? '').toString().trim();

      final composedName = BarcodePayloadParser.composeProductName(
        brand: rawBrand,
        productName: rawName,
        quantityText: rawQty,
      );
      if (composedName == null || composedName.isEmpty) {
        return null;
      }

      final normalizedUnit =
          BarcodePayloadParser.normalizeUnit(rawQty) ?? 'piece';

      return BarcodeCatalogEntry(
        barcode: code,
        productName: composedName,
        unit: normalizedUnit,
        brand: rawBrand.isNotEmpty ? rawBrand.split(',').first.trim() : null,
      );
    } catch (_) {
      return null;
    } finally {
      client?.close(force: true);
    }
  }

  Future<Map<String, BarcodeCatalogEntry>> _readLearnedEntries() async {
    final result = <String, BarcodeCatalogEntry>{..._learnedMemoryCache};
    final prefs = sharedPreferences ?? await _tryGetPrefs();
    if (prefs != null) {
      final raw = prefs.getString(_learnedPrefsKey);
      if (raw != null && raw.trim().isNotEmpty) {
        try {
          final decoded = jsonDecode(raw);
          if (decoded is Map<String, dynamic>) {
            for (final e in decoded.entries) {
              if (e.value is Map<String, dynamic>) {
                try {
                  result[e.key] = BarcodeCatalogEntry.fromJson(
                    e.value as Map<String, dynamic>,
                  );
                } catch (_) {}
              }
            }
          }
        } catch (_) {}
      }
    }
    return result;
  }

  Future<SharedPreferences?> _tryGetPrefs() async {
    try {
      return await SharedPreferences.getInstance();
    } catch (_) {
      return null;
    }
  }
}
