import 'package:equatable/equatable.dart';

import '../../data/models/product_item_model.dart';
import 'product_item.dart';

/// Supported product catalogue columns that can be mapped from an uploaded
/// `.xlsx` or `.csv` spreadsheet.
enum ProductImportField {
  name('Product / Service Name', required: true),
  price('Selling Price', required: true),
  unit('Unit', required: false),
  stockQuantity('Stock / Qty', required: false),
  category('Category', required: false),
  subCategory('Sub-category', required: false),
  gstRate('Tax / GST %', required: false),
  mrp('MRP', required: false),
  costPrice('Cost Price', required: false),
  barcode('Barcode', required: false),
  itemCode('SKU / Item Code', required: false),
  hsnSac('HSN / SAC', required: false),
  lowStockThreshold('Low Stock Alert', required: false),
  shelfLocation('Shelf / Location', required: false),
  description('Description', required: false);

  final String label;
  final bool required;

  const ProductImportField(this.label, {required this.required});
}

/// How an Excel import handles rows matching an existing product in the catalog
/// (matched by active barcode or case-insensitive product name).
enum ProductImportDuplicateMode {
  skip('Skip existing (avoid duplicates)'),
  update('Update existing products');

  final String label;

  const ProductImportDuplicateMode(this.label);
}

/// A parsed worksheet (or CSV table) extracted from an uploaded spreadsheet.
class ParsedSpreadsheetSheet extends Equatable {
  final String name;
  final int headerRowNumber;
  final List<String> headers;
  final List<({int rowNumber, List<Object?> cells})> dataRows;

  const ParsedSpreadsheetSheet({
    required this.name,
    required this.headerRowNumber,
    required this.headers,
    required this.dataRows,
  });

  @override
  List<Object?> get props => [name, headerRowNumber, headers, dataRows];
}

/// Complete decoded spreadsheet payload ready for column mapping and preview.
class ParsedSpreadsheetDocument extends Equatable {
  final String fileName;
  final List<ParsedSpreadsheetSheet> sheets;

  const ParsedSpreadsheetDocument({
    required this.fileName,
    required this.sheets,
  });

  @override
  List<Object?> get props => [fileName, sheets];
}

/// Action that will occur for a single spreadsheet row upon confirming import.
enum ProductImportRowAction {
  add,
  update,
  skipDuplicate,
  invalid,
}

/// Validated preview row ready for review and persistence.
class ParsedProductImportRow extends Equatable {
  final int rowNumber;
  final String name;
  final double? price;
  final String unit;
  final double stockQuantity;
  final int stockMilli;
  final String category;
  final String? subCategory;
  final double gstRate;
  final double? mrp;
  final double? costPrice;
  final String? barcode;
  final String? barcodeType;
  final String? itemCode;
  final String? hsnSac;
  final int lowStockThreshold;
  final String? shelfLocation;
  final String? description;
  final ProductItem? matchedExisting;
  final List<String> errors;
  final ProductImportRowAction action;
  final bool hasExplicitCategory;

  const ParsedProductImportRow({
    required this.rowNumber,
    required this.name,
    required this.price,
    required this.unit,
    required this.stockQuantity,
    required this.stockMilli,
    required this.category,
    this.subCategory,
    required this.gstRate,
    this.mrp,
    this.costPrice,
    this.barcode,
    this.barcodeType,
    this.itemCode,
    this.hsnSac,
    this.lowStockThreshold = 5,
    this.shelfLocation,
    this.description,
    this.matchedExisting,
    this.errors = const [],
    required this.action,
    this.hasExplicitCategory = true,
  });

  bool get isValid => errors.isEmpty && price != null;

  @override
  List<Object?> get props => [
        rowNumber,
        name,
        price,
        unit,
        stockQuantity,
        stockMilli,
        category,
        subCategory,
        gstRate,
        mrp,
        costPrice,
        barcode,
        barcodeType,
        itemCode,
        hsnSac,
        lowStockThreshold,
        shelfLocation,
        description,
        matchedExisting,
        errors,
        action,
        hasExplicitCategory,
      ];
}

/// Snapshot of an existing product taken prior to an Excel import update so it
/// can be restored cleanly if the user removes/undoes that Excel upload.
class ProductImportRollbackSnapshot extends Equatable {
  final ProductItemModel previousProduct;

  const ProductImportRollbackSnapshot({required this.previousProduct});

  Map<String, dynamic> toJson() => {
        'previousProduct': previousProduct.toJson(),
      };

  factory ProductImportRollbackSnapshot.fromJson(Map<String, dynamic> json) {
    return ProductImportRollbackSnapshot(
      previousProduct: ProductItemModel.fromJson(
        json['previousProduct'] as Map<String, dynamic>,
      ),
    );
  }

  @override
  List<Object?> get props => [previousProduct];
}

/// Recorded Excel upload batch enabling one-tap Undo / Delete if the user
/// uploaded the wrong spreadsheet.
class ProductImportBatch extends Equatable {
  final String batchId;
  final String fileName;
  final String sheetName;
  final DateTime importedAtUtc;
  final List<String> createdProductIds;
  final List<ProductImportRollbackSnapshot> updatedSnapshots;
  final int skippedCount;
  final List<String> categories;
  final int fileSizeBytes;
  final bool hasStoredFile;
  final bool isService;

  const ProductImportBatch({
    required this.batchId,
    required this.fileName,
    required this.sheetName,
    required this.importedAtUtc,
    this.createdProductIds = const [],
    this.updatedSnapshots = const [],
    this.skippedCount = 0,
    this.categories = const [],
    this.fileSizeBytes = 0,
    this.hasStoredFile = false,
    this.isService = false,
  });

  int get addedCount => createdProductIds.length;
  int get updatedCount => updatedSnapshots.length;
  int get affectedCount => addedCount + updatedCount;

  Map<String, dynamic> toJson() => {
        'batchId': batchId,
        'fileName': fileName,
        'sheetName': sheetName,
        'importedAtUtc': importedAtUtc.toUtc().toIso8601String(),
        'createdProductIds': createdProductIds,
        'updatedSnapshots': updatedSnapshots.map((s) => s.toJson()).toList(),
        'skippedCount': skippedCount,
        'categories': categories,
        'fileSizeBytes': fileSizeBytes,
        'hasStoredFile': hasStoredFile,
        'isService': isService,
      };

  factory ProductImportBatch.fromJson(Map<String, dynamic> json) {
    return ProductImportBatch(
      batchId: json['batchId'] as String,
      fileName: json['fileName'] as String,
      sheetName: (json['sheetName'] as String?) ?? '',
      importedAtUtc: DateTime.parse(json['importedAtUtc'] as String).toUtc(),
      createdProductIds: (json['createdProductIds'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      updatedSnapshots: (json['updatedSnapshots'] as List<dynamic>?)
              ?.map(
                (e) => ProductImportRollbackSnapshot.fromJson(
                  e as Map<String, dynamic>,
                ),
              )
              .toList() ??
          const [],
      skippedCount: (json['skippedCount'] as num?)?.toInt() ?? 0,
      categories: (json['categories'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          const [],
      fileSizeBytes: (json['fileSizeBytes'] as num?)?.toInt() ?? 0,
      hasStoredFile: (json['hasStoredFile'] as bool?) ?? false,
      isService: (json['isService'] as bool?) ?? false,
    );
  }

  @override
  List<Object?> get props => [
        batchId,
        fileName,
        sheetName,
        importedAtUtc,
        createdProductIds,
        updatedSnapshots,
        skippedCount,
        categories,
        fileSizeBytes,
        hasStoredFile,
        isService,
      ];
}

/// Summary returned after committing an Excel import batch.
class ProductImportResult extends Equatable {
  final ProductImportBatch? batch;
  final int addedCount;
  final int updatedCount;
  final int skippedDuplicateCount;
  final int skippedInvalidCount;

  const ProductImportResult({
    this.batch,
    required this.addedCount,
    required this.updatedCount,
    required this.skippedDuplicateCount,
    required this.skippedInvalidCount,
  });

  int get totalImported => addedCount + updatedCount;

  @override
  List<Object?> get props => [
        batch,
        addedCount,
        updatedCount,
        skippedDuplicateCount,
        skippedInvalidCount,
      ];
}
