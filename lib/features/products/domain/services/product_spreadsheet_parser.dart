import 'dart:convert';
import 'dart:typed_data';

import '../../../../core/backup/excel/ooxml_workbook.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../quick_bill/domain/entities/quick_bill_category.dart';
import '../../../quick_bill/domain/services/catalog_category_matcher.dart';
import '../entities/product_excel_import.dart';
import '../entities/product_item.dart';
import 'barcode_validator.dart';

/// Pure-Dart `.xlsx` and `.csv` parser, smart column auto-detector, row
/// validator, and `.xlsx` sample template generator for bulk product imports.
class ProductSpreadsheetParser {
  const ProductSpreadsheetParser._();

  static const Map<ProductImportField, List<String>> _headerAliases = {
    ProductImportField.name: [
      'productname',
      'itemname',
      'servicename',
      'name',
      'product',
      'item',
      'service',
      'particulars',
      'title',
      'producttitle',
      'itemtitle',
      'itemlabel',
    ],
    ProductImportField.price: [
      'sellingprice',
      'saleprice',
      'salesprice',
      'unitprice',
      'sellingrate',
      'salerate',
      'price',
      'rate',
      'sp',
      'amount',
      'fee',
    ],
    ProductImportField.mrp: [
      'mrp',
      'maxretailprice',
      'maximumretailprice',
      'retailprice',
    ],
    ProductImportField.costPrice: [
      'costprice',
      'purchaseprice',
      'buyingprice',
      'purchasecost',
      'unitcost',
      'cost',
      'cp',
    ],
    ProductImportField.unit: [
      'unit',
      'uom',
      'unitofmeasure',
      'measure',
      'packunit',
      'unitname',
    ],
    ProductImportField.stockQuantity: [
      'stock',
      'stockqty',
      'stockquantity',
      'openingstock',
      'availablestock',
      'qty',
      'quantity',
      'available',
      'balance',
      'inhand',
    ],
    ProductImportField.category: [
      'category',
      'productcategory',
      'itemcategory',
      'group',
      'department',
      'cat',
    ],
    ProductImportField.subCategory: [
      'subcategory',
      'subcat',
      'subgroup',
    ],
    ProductImportField.gstRate: [
      'gstrate',
      'gstpercent',
      'gstpercentage',
      'gst',
      'taxrate',
      'taxpercent',
      'taxpercentage',
      'tax',
      'vatrate',
      'vat',
    ],
    ProductImportField.barcode: [
      'barcode',
      'barcodeno',
      'barcodenumber',
      'ean',
      'ean13',
      'upc',
      'gtin',
    ],
    ProductImportField.itemCode: [
      'itemcode',
      'sku',
      'skucode',
      'productcode',
      'partno',
      'partnumber',
      'code',
    ],
    ProductImportField.hsnSac: [
      'hsnsac',
      'hsncode',
      'saccode',
      'hsn',
      'sac',
    ],
    ProductImportField.lowStockThreshold: [
      'lowstock',
      'lowstockalert',
      'lowstockthreshold',
      'minstock',
      'minqty',
      'reorderlevel',
      'reorderqty',
    ],
    ProductImportField.shelfLocation: [
      'shelflocation',
      'shelf',
      'rack',
      'bin',
      'location',
    ],
    ProductImportField.description: [
      'description',
      'desc',
      'details',
      'notes',
      'remark',
      'remarks',
    ],
  };

  /// Decodes `.xlsx` or `.csv` bytes into normalized sheets ready for mapping.
  ///
  /// Throws [FormatException] with user-friendly messages when empty,
  /// corrupted, or unsupported (e.g. legacy `.xls`).
  static ParsedSpreadsheetDocument parseBytes({
    required String fileName,
    required Uint8List bytes,
  }) {
    final lower = fileName.trim().toLowerCase();
    if (lower.endsWith('.xls') && !lower.endsWith('.xlsx')) {
      throw const FormatException(
        'Legacy .xls format is not supported. Please save the file as .xlsx or .csv and upload again.',
      );
    }

    if (lower.endsWith('.csv')) {
      return _parseCsvDocument(fileName: fileName, bytes: bytes);
    }

    if (lower.endsWith('.xlsx') || _hasZipMagic(bytes)) {
      return _parseXlsxDocument(fileName: fileName, bytes: bytes);
    }

    throw FormatException(
      'Unsupported file "$fileName". Please choose an .xlsx or .csv file.',
    );
  }

  static bool _hasZipMagic(Uint8List bytes) =>
      bytes.length >= 4 && bytes[0] == 0x50 && bytes[1] == 0x4B;

  static ParsedSpreadsheetDocument _parseXlsxDocument({
    required String fileName,
    required Uint8List bytes,
  }) {
    final workbook = OoxmlWorkbookReader.read(bytes);
    final sheets = <ParsedSpreadsheetSheet>[];
    for (final sheetName in workbook.sheetOrder) {
      final rawSheet = workbook[sheetName];
      if (rawSheet == null) continue;
      final normalized = _normalizeRows(sheetName, rawSheet.rows);
      if (normalized != null) {
        sheets.add(normalized);
      }
    }
    if (sheets.isEmpty) {
      throw const FormatException(
        'No product rows found in this Excel file.',
      );
    }
    return ParsedSpreadsheetDocument(fileName: fileName, sheets: sheets);
  }

  static ParsedSpreadsheetDocument _parseCsvDocument({
    required String fileName,
    required Uint8List bytes,
  }) {
    var text = utf8.decode(bytes, allowMalformed: true);
    if (text.startsWith('\uFEFF')) {
      text = text.substring(1);
    }
    final rawRows = _parseCsvRows(text);
    final normalized = _normalizeRows('CSV', rawRows);
    if (normalized == null) {
      throw const FormatException('No product rows found in this CSV file.');
    }
    return ParsedSpreadsheetDocument(fileName: fileName, sheets: [normalized]);
  }

  static ParsedSpreadsheetSheet? _normalizeRows(
    String name,
    List<List<Object?>> rawRows,
  ) {
    var headerIdx = -1;
    for (var i = 0; i < rawRows.length; i++) {
      if (_rowHasContent(rawRows[i])) {
        headerIdx = i;
        break;
      }
    }
    if (headerIdx == -1) return null;

    final headerRaw = rawRows[headerIdx];
    var maxCols = headerRaw.length;
    for (var i = headerIdx + 1; i < rawRows.length; i++) {
      if (rawRows[i].length > maxCols) {
        maxCols = rawRows[i].length;
      }
    }
    if (maxCols == 0) return null;

    final headers = List<String>.generate(maxCols, (col) {
      final rawVal = col < headerRaw.length ? _cellToString(headerRaw[col]) : '';
      return rawVal.isNotEmpty
          ? rawVal
          : 'Column ${OoxmlUtils.columnLetters(col)}';
    }, growable: false);

    final dataRows = <({int rowNumber, List<Object?> cells})>[];
    for (var i = headerIdx + 1; i < rawRows.length; i++) {
      final row = rawRows[i];
      if (!_rowHasContent(row)) continue;
      final padded = List<Object?>.generate(
        maxCols,
        (col) => col < row.length ? row[col] : null,
        growable: false,
      );
      dataRows.add((rowNumber: i + 1, cells: padded));
    }

    if (dataRows.isEmpty) return null;

    return ParsedSpreadsheetSheet(
      name: name,
      headerRowNumber: headerIdx + 1,
      headers: headers,
      dataRows: dataRows,
    );
  }

  static bool _rowHasContent(List<Object?> row) {
    for (final cell in row) {
      if (cell != null && cell.toString().trim().isNotEmpty) {
        return true;
      }
    }
    return false;
  }

  /// Auto-detects the best matching column index for each [ProductImportField].
  static Map<ProductImportField, int?> autoDetectMappings(
    List<String> headers,
  ) {
    final normalizedHeaders = headers.map(_normalizeHeader).toList();
    final mapping = <ProductImportField, int?>{
      for (final f in ProductImportField.values) f: null,
    };
    final usedColumns = <int>{};

    // Pass 1: exact normalized alias matches in field priority order.
    for (final field in ProductImportField.values) {
      final aliases = _headerAliases[field] ?? const [];
      var matchedCol = -1;
      for (final alias in aliases) {
        for (var c = 0; c < normalizedHeaders.length; c++) {
          if (usedColumns.contains(c)) continue;
          if (normalizedHeaders[c] == alias) {
            matchedCol = c;
            break;
          }
        }
        if (matchedCol != -1) break;
      }
      if (matchedCol != -1) {
        mapping[field] = matchedCol;
        usedColumns.add(matchedCol);
      }
    }

    // Pass 2: partial substring matches for remaining unmapped fields.
    for (final field in ProductImportField.values) {
      if (mapping[field] != null) continue;
      final aliases = _headerAliases[field] ?? const [];
      var matchedCol = -1;
      for (final alias in aliases) {
        if (alias.length < 3) continue;
        for (var c = 0; c < normalizedHeaders.length; c++) {
          if (usedColumns.contains(c)) continue;
          final header = normalizedHeaders[c];
          if (header.isEmpty) continue;
          if (header.contains(alias) || alias.contains(header)) {
            matchedCol = c;
            break;
          }
        }
        if (matchedCol != -1) break;
      }
      if (matchedCol != -1) {
        mapping[field] = matchedCol;
        usedColumns.add(matchedCol);
      }
    }

    return mapping;
  }

  /// Evaluates every row of [sheet] using [columnMapping] and returns preview
  /// rows with duplicate detection and validation errors.
  ///
  /// When [requireCategory] is `true`, rows missing both an Excel `Category`
  /// cell and an explicit [rowCategoryOverrides] / [fallbackCategory] are
  /// flagged invalid until categorized.
  static List<ParsedProductImportRow> buildPreviewRows({
    required ParsedSpreadsheetSheet sheet,
    required Map<ProductImportField, int?> columnMapping,
    required List<ProductItem> existingProducts,
    required ProductImportDuplicateMode duplicateMode,
    required String defaultCategory,
    required bool isService,
    double defaultGstRate = 18.0,
    bool requireCategory = false,
    String? fallbackCategory,
    Map<int, String> rowCategoryOverrides = const {},
    List<QuickBillCategoryItem> catalogCategoryCards = const [],
  }) {
    final byBarcode = <String, ProductItem>{};
    final byNameLower = <String, ProductItem>{};
    for (final p in existingProducts) {
      if (p.archivedAt != null) continue;
      final code = p.barcode?.trim() ?? '';
      if (code.isNotEmpty) {
        byBarcode[code] = p;
      }
      final key = p.name.trim().toLowerCase();
      if (key.isNotEmpty) {
        byNameLower.putIfAbsent(key, () => p);
      }
    }

    final seenNamesInFile = <String, int>{};
    final seenBarcodesInFile = <String, int>{};
    final previewRows = <ParsedProductImportRow>[];

    for (final row in sheet.dataRows) {
      String readField(ProductImportField f) {
        final col = columnMapping[f];
        if (col == null || col < 0 || col >= row.cells.length) return '';
        return _cellToString(row.cells[col]);
      }

      Object? readRaw(ProductImportField f) {
        final col = columnMapping[f];
        if (col == null || col < 0 || col >= row.cells.length) return null;
        return row.cells[col];
      }

      final errors = <String>[];
      final name = readField(ProductImportField.name);
      if (name.isEmpty) {
        errors.add('Missing product name');
      }

      final priceRaw = readRaw(ProductImportField.price);
      final price = _parseDecimal(priceRaw);
      if (price == null || price < 0) {
        errors.add('Invalid selling price');
      }

      final rawUnit = readField(ProductImportField.unit);
      final unit = rawUnit.isNotEmpty
          ? rawUnit
          : (isService ? 'service' : 'piece');

      final rawStock = readRaw(ProductImportField.stockQuantity);
      final parsedStock = _parseDecimal(rawStock);
      final double stockQty;
      if (isService) {
        stockQty = 0.0;
      } else if (rawStock == null || rawStock.toString().trim().isEmpty) {
        stockQty = 0.0;
      } else if (parsedStock == null || parsedStock < 0) {
        errors.add('Invalid stock quantity');
        stockQty = 0.0;
      } else {
        stockQty = parsedStock;
      }
      final stockMilli = QuantityFormatter.toMilli(stockQty);

      final overrideCategory =
          (rowCategoryOverrides[row.rowNumber] ?? '').trim();
      final rawCategory = readField(ProductImportField.category);
      final subCategoryText = readField(ProductImportField.subCategory);
      final cleanFallback = (fallbackCategory ?? '').trim();
      final String category;
      final bool hasExplicitCategory;
      String? subCategory =
          subCategoryText.isNotEmpty ? subCategoryText : null;

      if (overrideCategory.isNotEmpty) {
        category = overrideCategory;
        hasExplicitCategory = true;
      } else if (rawCategory.isNotEmpty) {
        if (catalogCategoryCards.isNotEmpty) {
          final normalized = CatalogCategoryMatcher.normalizeForCatalog(
            rawCategory: rawCategory,
            rawSubCategory: subCategoryText,
            productName: name,
            cards: catalogCategoryCards,
          );
          category = normalized.category;
          subCategory = normalized.subCategory;
        } else {
          category = rawCategory;
        }
        hasExplicitCategory = true;
      } else if (requireCategory) {
        if (cleanFallback.isNotEmpty) {
          category = cleanFallback;
          hasExplicitCategory = true;
        } else {
          category = '';
          hasExplicitCategory = false;
          errors.add('Missing category — select a category above');
        }
      } else {
        category = defaultCategory.trim().isNotEmpty
            ? defaultCategory.trim()
            : 'General';
        hasExplicitCategory = false;
      }

      final rawGst = readRaw(ProductImportField.gstRate);
      final parsedGst = _parseTaxRate(rawGst);
      final double gstRate;
      if (rawGst == null || rawGst.toString().trim().isEmpty) {
        gstRate = defaultGstRate;
      } else if (parsedGst == null || parsedGst < 0 || parsedGst > 100) {
        errors.add('Invalid tax / GST %');
        gstRate = defaultGstRate;
      } else {
        gstRate = parsedGst;
      }

      final rawMrp = readRaw(ProductImportField.mrp);
      double? mrp;
      if (rawMrp != null && rawMrp.toString().trim().isNotEmpty) {
        mrp = _parseDecimal(rawMrp);
        if (mrp == null || mrp < 0) {
          errors.add('Invalid MRP');
          mrp = null;
        }
      }

      final rawCost = readRaw(ProductImportField.costPrice);
      double? costPrice;
      if (rawCost != null && rawCost.toString().trim().isNotEmpty) {
        costPrice = _parseDecimal(rawCost);
        if (costPrice == null || costPrice < 0) {
          errors.add('Invalid cost price');
          costPrice = null;
        }
      }

      final rawLowStock = readRaw(ProductImportField.lowStockThreshold);
      int lowStockThreshold = 5;
      if (rawLowStock != null && rawLowStock.toString().trim().isNotEmpty) {
        final parsedLow = _parseDecimal(rawLowStock);
        if (parsedLow == null || parsedLow < 0) {
          errors.add('Invalid low stock alert value');
        } else {
          lowStockThreshold = parsedLow.round();
        }
      }

      final barcodeRaw = readField(ProductImportField.barcode);
      String? barcode;
      String? barcodeType;
      if (barcodeRaw.isNotEmpty) {
        final validation = BarcodeValidator.validate(barcodeRaw);
        if (!validation.isValid) {
          errors.add(validation.errorMessage ?? 'Invalid barcode');
        } else {
          barcode = barcodeRaw;
          barcodeType = validation.detectedType?.storageKey;
        }
      }

      final itemCodeRaw = readField(ProductImportField.itemCode);
      final hsnRaw = readField(ProductImportField.hsnSac);
      final shelfRaw = readField(ProductImportField.shelfLocation);
      final descRaw = readField(ProductImportField.description);

      // In-file duplicate check
      if (name.isNotEmpty) {
        final nameKey = name.toLowerCase();
        final prevRow = seenNamesInFile[nameKey];
        if (prevRow != null) {
          errors.add('Duplicate product name in file (row $prevRow)');
        } else {
          seenNamesInFile[nameKey] = row.rowNumber;
        }
      }
      if (barcode != null) {
        final prevRow = seenBarcodesInFile[barcode];
        if (prevRow != null) {
          errors.add('Duplicate barcode in file (row $prevRow)');
        } else {
          seenBarcodesInFile[barcode] = row.rowNumber;
        }
      }

      ProductItem? matchedExisting;
      if (barcode != null && byBarcode.containsKey(barcode)) {
        matchedExisting = byBarcode[barcode];
      } else if (name.isNotEmpty && byNameLower.containsKey(name.toLowerCase())) {
        matchedExisting = byNameLower[name.toLowerCase()];
      }

      // Check barcode conflict if matched by name but barcode belongs to a
      // different active product in catalog.
      if (errors.isEmpty &&
          barcode != null &&
          matchedExisting != null &&
          byBarcode.containsKey(barcode) &&
          byBarcode[barcode]!.id != matchedExisting.id) {
        errors.add(
          'Barcode "$barcode" is already used by "${byBarcode[barcode]!.name}"',
        );
      }

      final ProductImportRowAction action;
      if (errors.isNotEmpty || price == null) {
        action = ProductImportRowAction.invalid;
      } else if (matchedExisting != null) {
        action = duplicateMode == ProductImportDuplicateMode.skip
            ? ProductImportRowAction.skipDuplicate
            : ProductImportRowAction.update;
      } else {
        action = ProductImportRowAction.add;
      }

      previewRows.add(
        ParsedProductImportRow(
          rowNumber: row.rowNumber,
          name: name,
          price: price,
          unit: unit,
          stockQuantity: stockQty,
          stockMilli: stockMilli,
          category: category,
          subCategory: subCategory,
          gstRate: gstRate,
          mrp: mrp,
          costPrice: costPrice,
          barcode: barcode,
          barcodeType: barcodeType,
          itemCode: itemCodeRaw.isNotEmpty ? itemCodeRaw : null,
          hsnSac: hsnRaw.isNotEmpty ? hsnRaw : null,
          lowStockThreshold: lowStockThreshold,
          shelfLocation: shelfRaw.isNotEmpty ? shelfRaw : null,
          description: descRaw.isNotEmpty ? descRaw : null,
          matchedExisting: matchedExisting,
          errors: List.unmodifiable(errors),
          action: action,
          hasExplicitCategory: hasExplicitCategory,
        ),
      );
    }

    return previewRows;
  }

  /// Generates a ready-to-fill `.xlsx` sample template using [OoxmlWorkbookWriter].
  static Uint8List buildSampleTemplateXlsx({
    required bool isService,
    required String defaultCategory,
  }) {
    final resolvedCategory = defaultCategory.trim().isNotEmpty
        ? defaultCategory.trim()
        : (isService ? 'Consulting & Services' : 'General');

    if (isService) {
      return OoxmlWorkbookWriter.write([
        OoxmlSheetData(
          name: 'Services',
          headers: const [
            'Service Name',
            'Selling Price',
            'Unit',
            'Category',
            'GST %',
            'SKU / Item Code',
            'HSN / SAC',
            'Description',
          ],
          rows: [
            [
              const OoxmlCell.text('Website Consultation'),
              const OoxmlCell.money(1500.0),
              const OoxmlCell.text('session'),
              OoxmlCell.text(resolvedCategory),
              const OoxmlCell.decimal(18.0),
              const OoxmlCell.text('SRV-001'),
              const OoxmlCell.text('998314'),
              const OoxmlCell.text('1-hour consultation session'),
            ],
            [
              const OoxmlCell.text('Monthly Maintenance'),
              const OoxmlCell.money(4500.0),
              const OoxmlCell.text('month'),
              OoxmlCell.text(resolvedCategory),
              const OoxmlCell.decimal(18.0),
              const OoxmlCell.text('SRV-002'),
              const OoxmlCell.text('998313'),
              const OoxmlCell.text('Monthly retainer support'),
            ],
          ],
        ),
      ]);
    }

    return OoxmlWorkbookWriter.write([
      OoxmlSheetData(
        name: 'Products',
        headers: const [
          'Product Name',
          'Selling Price',
          'Unit',
          'Stock',
          'Category',
          'GST %',
          'MRP',
          'Cost Price',
          'Barcode',
          'SKU / Item Code',
          'HSN / SAC',
          'Low Stock Alert',
          'Description',
        ],
        rows: [
          [
            const OoxmlCell.text('Basmati Rice 1kg'),
            const OoxmlCell.money(165.0),
            const OoxmlCell.text('pack'),
            const OoxmlCell.decimal(40),
            OoxmlCell.text(resolvedCategory),
            const OoxmlCell.decimal(5.0),
            const OoxmlCell.money(190.0),
            const OoxmlCell.money(140.0),
            const OoxmlCell.text('8901234567890'),
            const OoxmlCell.text('SKU-101'),
            const OoxmlCell.text('1006'),
            const OoxmlCell.integer(5),
            const OoxmlCell.text('Premium aged long grain rice'),
          ],
          [
            const OoxmlCell.text('Sunflower Oil 1L'),
            const OoxmlCell.money(145.0),
            const OoxmlCell.text('bottle'),
            const OoxmlCell.decimal(25.5),
            OoxmlCell.text(resolvedCategory),
            const OoxmlCell.decimal(5.0),
            const OoxmlCell.money(165.0),
            const OoxmlCell.money(128.0),
            const OoxmlCell.text('BX000001'),
            const OoxmlCell.text('SKU-102'),
            const OoxmlCell.text('1512'),
            const OoxmlCell.integer(4),
            const OoxmlCell.text('Refined cooking oil'),
          ],
        ],
      ),
    ]);
  }

  static String _normalizeHeader(String raw) {
    return raw.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');
  }

  static String _cellToString(Object? cell) {
    if (cell == null) return '';
    if (cell is double) {
      if (cell == cell.roundToDouble()) {
        return cell.toInt().toString();
      }
      return cell.toString();
    }
    return cell.toString().trim();
  }

  static double? _parseDecimal(Object? raw) {
    if (raw == null) return null;
    if (raw is num) return raw.toDouble();
    var text = raw.toString().trim();
    if (text.isEmpty) return null;
    text = text
        .replaceAll(RegExp(r'[₹$€£,]'), '')
        .replaceAll(RegExp(r'^(INR|USD|AED|SAR|RS\.?)\s*', caseSensitive: false), '')
        .trim();
    return double.tryParse(text);
  }

  static double? _parseTaxRate(Object? raw) {
    if (raw == null) return null;
    if (raw is num) {
      final v = raw.toDouble();
      // Excel percentage-formatted cells (e.g. "18%") store raw float 0.18.
      if (v > 0 && v < 1.0) {
        return double.parse((v * 100).toStringAsFixed(2));
      }
      return v;
    }
    var text = raw.toString().trim();
    if (text.isEmpty) return null;
    final hasPercent = text.contains('%');
    text = text.replaceAll('%', '').replaceAll(',', '').trim();
    final parsed = double.tryParse(text);
    if (parsed == null) return null;
    if (!hasPercent && parsed > 0 && parsed < 1.0) {
      return double.parse((parsed * 100).toStringAsFixed(2));
    }
    return parsed;
  }

  static List<List<Object?>> _parseCsvRows(String input) {
    final firstLine = input.split(RegExp(r'\r?\n')).firstWhere(
          (l) => l.trim().isNotEmpty,
          orElse: () => '',
        );
    final delimiter =
        (!firstLine.contains(',') && firstLine.contains(';')) ? ';' : ',';
    final rows = <List<Object?>>[];
    var currentRow = <Object?>[];
    var cell = StringBuffer();
    var inQuotes = false;

    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (inQuotes) {
        if (ch == '"') {
          if (i + 1 < input.length && input[i + 1] == '"') {
            cell.write('"');
            i++;
          } else {
            inQuotes = false;
          }
        } else {
          cell.write(ch);
        }
      } else {
        if (ch == '"') {
          inQuotes = true;
        } else if (ch == delimiter) {
          currentRow.add(cell.toString().trim());
          cell = StringBuffer();
        } else if (ch == '\r' || ch == '\n') {
          if (ch == '\r' && i + 1 < input.length && input[i + 1] == '\n') {
            i++;
          }
          currentRow.add(cell.toString().trim());
          rows.add(currentRow);
          currentRow = <Object?>[];
          cell = StringBuffer();
        } else {
          cell.write(ch);
        }
      }
    }

    if (cell.isNotEmpty || currentRow.isNotEmpty) {
      currentRow.add(cell.toString().trim());
      rows.add(currentRow);
    }

    return rows;
  }
}
