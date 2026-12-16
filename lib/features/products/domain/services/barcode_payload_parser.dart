import 'dart:convert';

import '../../../account/domain/entities/onboarding_preferences.dart';
import 'barcode_validator.dart';

/// Parsed details from a variable-weight or price-embedded EAN-13 scale barcode.
class ParsedScaleBarcode {
  final String fullBarcode;
  final String prefix;
  final String pluCode;
  final String normalizedPlu;
  final int? weightMilli;
  final double? priceAmount;

  const ParsedScaleBarcode({
    required this.fullBarcode,
    required this.prefix,
    required this.pluCode,
    required this.normalizedPlu,
    this.weightMilli,
    this.priceAmount,
  });

  bool get isWeightEmbedded => weightMilli != null;
}

/// Structured details extracted locally from a barcode or QR label payload.
class ParsedBarcodePayload {
  final String barcode;
  final BarcodeType barcodeType;
  final String? name;
  final String? unit;
  final double? price;
  final double? mrp;
  final double? gstRate;
  final String? hsnSac;
  final String? subCategory;
  final String? brand;
  final bool isStructured;

  const ParsedBarcodePayload({
    required this.barcode,
    required this.barcodeType,
    this.name,
    this.unit,
    this.price,
    this.mrp,
    this.gstRate,
    this.hsnSac,
    this.subCategory,
    this.brand,
    this.isStructured = false,
  });
}

/// Pure-Dart helpers for parsing QR/barcode payloads and normalizing retail
/// packaging units forBillX's Add Product workflow.
class BarcodePayloadParser {
  const BarcodePayloadParser._();

  static final RegExp _digitsOnly = RegExp(r'^\d+$');

  static const Map<String, String> _unitAliases = {
    'pc': 'piece',
    'pcs': 'piece',
    'piece': 'piece',
    'pieces': 'piece',
    'ea': 'piece',
    'each': 'piece',
    'unit': 'unit',
    'units': 'unit',
    'nos': 'piece',
    'no': 'piece',
    'pkt': 'pack',
    'pkts': 'pack',
    'pack': 'pack',
    'packs': 'pack',
    'packet': 'pack',
    'packets': 'pack',
    'pouch': 'pack',
    'pouches': 'pack',
    'sachet': 'pack',
    'sachets': 'pack',
    'loaf': 'loaf',
    'loaves': 'loaf',
    'box': 'box',
    'boxes': 'box',
    'carton': 'box',
    'ctn': 'box',
    'case': 'case',
    'kg': 'kg',
    'kgs': 'kg',
    'kilogram': 'kg',
    'kilograms': 'kg',
    'g': 'g',
    'gm': 'g',
    'gms': 'g',
    'gram': 'g',
    'grams': 'g',
    'l': 'litre',
    'lt': 'litre',
    'ltr': 'litre',
    'ltrs': 'litre',
    'liter': 'litre',
    'liters': 'litre',
    'litre': 'litre',
    'litres': 'litre',
    'ml': 'ml',
    'milliliter': 'ml',
    'milliliters': 'ml',
    'millilitre': 'ml',
    'millilitres': 'ml',
    'bottle': 'bottle',
    'bottles': 'bottle',
    'btl': 'bottle',
    'can': 'can',
    'cans': 'can',
    'tin': 'tin',
    'tins': 'tin',
    'jar': 'jar',
    'jars': 'jar',
    'bag': 'bag',
    'bags': 'bag',
    'roll': 'roll',
    'rolls': 'roll',
    'dz': 'dozen',
    'doz': 'dozen',
    'dozen': 'dozen',
    'strip': 'strip',
    'strips': 'strip',
    'tab': 'strip',
    'tablet': 'strip',
    'tablets': 'strip',
    'cap': 'strip',
    'capsule': 'strip',
    'capsules': 'strip',
    'pair': 'pair',
    'pairs': 'pair',
    'set': 'set',
    'sets': 'set',
    'ream': 'ream',
    'reams': 'ream',
    'sheet': 'sheet',
    'sheets': 'sheet',
    'tray': 'tray',
    'trays': 'tray',
  };

  /// Parses raw scanned payload (either a plain 1D/2D barcode value or a
  /// structured JSON / key-value QR payload).
  static ParsedBarcodePayload parseRaw(
    String rawValue, {
    BarcodeType? hintedType,
  }) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) {
      return ParsedBarcodePayload(
        barcode: '',
        barcodeType: hintedType ?? BarcodeType.code128,
      );
    }

    // 1. Try JSON QR object payload: {"name": "...", "unit": "...", ...}
    if (trimmed.startsWith('{') && trimmed.endsWith('}')) {
      try {
        final decoded = jsonDecode(trimmed);
        if (decoded is Map<String, dynamic>) {
          return _parseStructuredMap(
            decoded,
            fallbackBarcode: trimmed,
            hintedType: hintedType ?? BarcodeType.qr,
          );
        }
      } catch (_) {
        // Fall through to plain barcode / key-value parsing.
      }
    }

    // 2. Try structured multi-field text (`NAME=...;UNIT=...;PRICE=...` or lines)
    final kvMap = _tryParseKeyValueText(trimmed);
    if (kvMap != null) {
      return _parseStructuredMap(
        kvMap,
        fallbackBarcode: trimmed,
        hintedType: hintedType ?? BarcodeType.qr,
      );
    }

    // 3. Plain barcode string
    final detected = BarcodeValidator.detectType(trimmed);
    final effectiveType = (detected == BarcodeType.ean13 ||
            detected == BarcodeType.upca ||
            detected == BarcodeType.ean8)
        ? detected
        : (hintedType == BarcodeType.qr ? BarcodeType.qr : detected);

    return ParsedBarcodePayload(
      barcode: trimmed,
      barcodeType: effectiveType,
      isStructured: false,
    );
  }

  static Map<String, dynamic>? _tryParseKeyValueText(String text) {
    final segments = text
        .split(RegExp(r'[\r\n;|]+'))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    if (segments.length < 2) return null;

    final map = <String, dynamic>{};
    for (final seg in segments) {
      final sepIdx = seg.indexOf(RegExp(r'[:=]'));
      if (sepIdx <= 0) continue;
      final key = seg.substring(0, sepIdx).trim().toLowerCase();
      final val = seg.substring(sepIdx + 1).trim();
      if (key.isEmpty || val.isEmpty) continue;
      map[key] = val;
    }

    final hasProductField = map.containsKey('name') ||
        map.containsKey('product') ||
        map.containsKey('product_name') ||
        map.containsKey('item');
    if (!hasProductField) return null;
    return map;
  }

  static ParsedBarcodePayload _parseStructuredMap(
    Map<String, dynamic> map, {
    required String fallbackBarcode,
    required BarcodeType hintedType,
  }) {
    final normalized = <String, dynamic>{};
    for (final entry in map.entries) {
      normalized[entry.key.trim().toLowerCase()] = entry.value;
    }

    String? strOf(List<String> keys) {
      for (final k in keys) {
        final v = normalized[k];
        if (v != null && v.toString().trim().isNotEmpty) {
          return v.toString().trim();
        }
      }
      return null;
    }

    double? numOf(List<String> keys) {
      for (final k in keys) {
        final v = normalized[k];
        if (v is num) return v.toDouble();
        if (v != null) {
          final parsed = double.tryParse(v.toString().trim());
          if (parsed != null) return parsed;
        }
      }
      return null;
    }

    final innerCode = strOf([
      'barcode',
      'code',
      'gtin',
      'ean',
      'ean13',
      'upc',
      'sku',
      'item_code',
    ]);
    final effectiveCode = innerCode ?? fallbackBarcode;
    final resolvedType = innerCode != null
        ? BarcodeValidator.detectType(innerCode)
        : hintedType;

    final rawName = strOf(['name', 'product_name', 'productname', 'product', 'item', 'title']);
    final rawUnit = strOf(['unit', 'uom', 'quantity', 'qty', 'pack_size', 'size']);
    final brand = strOf(['brand', 'brands', 'manufacturer']);

    return ParsedBarcodePayload(
      barcode: effectiveCode,
      barcodeType: resolvedType,
      name: composeProductName(brand: brand, productName: rawName),
      unit: normalizeUnit(rawUnit),
      price: numOf(['price', 'selling_price', 'rate', 'sp']),
      mrp: numOf(['mrp', 'max_retail_price']),
      gstRate: numOf(['gst', 'gst_rate', 'tax', 'tax_rate']),
      hsnSac: strOf(['hsn', 'hsn_sac', 'sac']),
      subCategory: strOf(['subcategory', 'sub_category', 'category']),
      brand: brand,
      isStructured: rawName != null || rawUnit != null,
    );
  }

  /// Normalizes free-form quantity / packaging strings such as `"500 g"`,
  /// `"1 kg"`, `"6 pcs"`, `"250ml"`, or `"Bottle"` into BillX units, preferring
  /// any matching entry in [availableUnits].
  static String? normalizeUnit(
    String? rawQuantityOrUnit, {
    List<String> availableUnits = const [],
  }) {
    if (rawQuantityOrUnit == null) return null;
    final trimmed = rawQuantityOrUnit.trim();
    if (trimmed.isEmpty) return null;

    final lower = trimmed.toLowerCase();

    // Direct match against active category unit chips first.
    for (final candidate in availableUnits) {
      if (candidate.toLowerCase() == lower) {
        return candidate;
      }
    }

    // Extract alphabetic unit tokens (supports "500g", "1.5 L", "6 pcs", "1 pack").
    final tokenMatches = RegExp(r'[a-zA-Z]+').allMatches(lower);
    String? canonical;
    for (final m in tokenMatches) {
      final token = m.group(0)!;
      final mapped = _unitAliases[token];
      if (mapped != null) {
        canonical = mapped;
        break;
      }
    }

    canonical ??= _unitAliases[lower];
    if (canonical == null) {
      // Fallback for simple alphabetical words not exceeding 16 chars
      final plainWord = RegExp(r'^[a-zA-Z]{2,16}$').firstMatch(trimmed);
      canonical = plainWord?.group(0)?.toLowerCase();
    }
    if (canonical == null) return null;

    // Prefer exact or family match inside category's configured unit chips.
    for (final candidate in availableUnits) {
      final candLower = candidate.toLowerCase();
      if (candLower == canonical || _unitAliases[candLower] == canonical) {
        return candidate;
      }
    }

    // If category chips use broader units (e.g. Grocery has 'piece','pack','kg','litre','box','dozen')
    if (availableUnits.isNotEmpty) {
      if (canonical == 'g' &&
          availableUnits.any((u) => u.toLowerCase() == 'kg')) {
        // Keep 'g' unless 'gram'/'g' isn't offered? Actually returning 'g' or 'pack'
        // Let's preserve exact weight unit ('g', 'ml') if not ambiguous so label is accurate.
        return canonical;
      }
    }

    return canonical;
  }

  /// Combines brand + product name (and optional weight suffix if not already in name).
  static String? composeProductName({
    String? brand,
    String? productName,
    String? quantityText,
  }) {
    final cleanProduct = (productName ?? '').trim();
    final cleanBrand = (brand ?? '').trim();
    final cleanQty = (quantityText ?? '').trim();

    if (cleanProduct.isEmpty && cleanBrand.isEmpty) return null;

    var base = cleanProduct;
    if (cleanBrand.isNotEmpty) {
      final firstBrandWord = cleanBrand.split(',').first.trim();
      if (base.isEmpty) {
        base = firstBrandWord;
      } else if (firstBrandWord.isNotEmpty &&
          !base.toLowerCase().contains(firstBrandWord.toLowerCase())) {
        base = '$firstBrandWord $base';
      }
    }

    if (cleanQty.isNotEmpty &&
        !base.toLowerCase().contains(cleanQty.toLowerCase())) {
      // Include concise quantity if it contains digits (e.g. "70 g", "500 ml")
      if (RegExp(r'\d').hasMatch(cleanQty)) {
        base = '$base $cleanQty';
      }
    }

    return base.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Returns `true` only for standard GS1 manufacturer GTINs (8, 12, 13, 14 digits)
  /// outside private in-house (`20-29`) ranges so internal store barcodes are
  /// never sent to remote catalog services.
  static bool isLookupEligibleManufacturerGtin(String barcode) {
    final trimmed = barcode.trim();
    if (!_digitsOnly.hasMatch(trimmed)) return false;
    final len = trimmed.length;
    if (len != 8 && len != 12 && len != 13 && len != 14) return false;
    if (len == 13) {
      final prefix2 = int.tryParse(trimmed.substring(0, 2));
      if (prefix2 != null && prefix2 >= 20 && prefix2 <= 29) {
        return false;
      }
    }
    return true;
  }

  /// Parses supermarket weighing-scale EAN-13 barcodes (`PP PPPPP VVVVV C`),
  /// skipping BillX's sequential in-house `200000...` generated codes:
  /// - Prefix `21..26` -> weight in grams/thousandths (`VVVVV / 1000` kg/L)
  /// - Prefix `27..29` -> total price in minor units (`VVVVV / 100`)
  static ParsedScaleBarcode? tryParseScaleBarcode(String rawCode) {
    final trimmed = rawCode.trim();
    if (trimmed.length != 13 || !_digitsOnly.hasMatch(trimmed)) return null;
    if (!BarcodeValidator.isValidGs1Code(trimmed, length: 13)) return null;

    final prefix = trimmed.substring(0, 2);
    final prefixNum = int.tryParse(prefix);
    if (prefixNum == null || prefixNum < 21 || prefixNum > 29) {
      return null;
    }

    final pluCode = trimmed.substring(2, 7);
    final normalizedPlu = pluCode.replaceFirst(RegExp(r'^0+'), '');
    final valuePart = int.tryParse(trimmed.substring(7, 12));
    if (valuePart == null || valuePart <= 0) return null;

    final isWeight = prefixNum <= 26;
    return ParsedScaleBarcode(
      fullBarcode: trimmed,
      prefix: prefix,
      pluCode: pluCode,
      normalizedPlu: normalizedPlu.isEmpty ? pluCode : normalizedPlu,
      weightMilli: isWeight ? valuePart : null,
      priceAmount: isWeight ? null : valuePart / 100.0,
    );
  }
}
