/// Cell data type contract for Excel backup sheets.
enum ExcelColumnType {
  text,
  money,
  integer,
  decimal,
  boolean,
  excelDate,
  isoTimestamp,
}

/// Column definition inside a Drift-backed Excel backup sheet.
class ExcelColumnDef {
  final String name;
  final ExcelColumnType type;
  final bool nullable;

  const ExcelColumnDef(
    this.name,
    this.type, {
    this.nullable = false,
  });
}

/// Sheet schema definition linking an Excel sheet to its Drift SQL table.
class ExcelTableSheetSchema {
  final String sqlTableName;
  final String sheetName;
  final List<ExcelColumnDef> columns;

  const ExcelTableSheetSchema({
    required this.sqlTableName,
    required this.sheetName,
    required this.columns,
  });

  List<String> get headerNames =>
      columns.map((c) => c.name).toList(growable: false);
}

/// Canonical specification for BillX Excel (`.xlsx`) backups.
///
/// Shared by both exporter (Phase 1), importer (Phase 2), and the
/// `AppDatabase.allTables` completeness guard test.
class ExcelBackupSchema {
  const ExcelBackupSchema._();

  static const String formatId = 'billx-backup';
  static const int formatVersion = 1;

  static const String infoSheetName = 'Info';
  static const String businessSheetName = 'Business';
  static const String assetsSheetName = '_Assets';

  static const List<String> infoHeaders = ['key', 'value'];
  static const List<String> businessHeaders = ['key', 'value'];
  static const List<String> assetsHeaders = [
    'assetKey',
    'mimeType',
    'chunkIndex',
    'totalChunks',
    'data',
  ];

  /// Tables explicitly excluded from `.xlsx` tabular backups:
  /// - `uploaded_excel_files` stores raw binary `.xlsx`/`.csv` upload blobs
  ///   locally in SQLite (already backed up by full SQLite `.zip` snapshots).
  /// - `business_settings_records` & `business_domain_records` hold local JSON
  ///   business preferences, industry settings, and vertical records (already
  ///   preserved in full SQLite `.zip` snapshots).
  static const Set<String> excludedSqlTableNames = <String>{
    'uploaded_excel_files',
    'business_settings_records',
    'business_domain_records',
  };

  /// Local primary key (`id`) and raw integer-FK columns intentionally replaced
  /// by `uuid` and `*Uuid` columns in Excel sheets.
  static const Map<String, Map<String, String>> driftColumnMappingOverrides = {
    'products': {
      'id': 'uuid',
      'price_minor': 'price',
      'mrp_minor': 'mrp',
      'cost_price_minor': 'costPrice',
    },
    'product_batches': {
      'id': 'uuid',
      'product_id': 'productUuid',
      'cost_price_minor': 'costPrice',
    },
    'parties': {'id': 'uuid', 'balance_minor': 'balance'},
    'invoices': {
      'id': 'uuid',
      'party_id': 'partyUuid',
      'subtotal_minor': 'subtotal',
      'discount_total_minor': 'discountTotal',
      'tax_total_minor': 'taxTotal',
      'total_minor': 'total',
      'amount_paid_minor': 'amountPaid',
    },
    'invoice_items': {
      'id': 'uuid',
      'invoice_id': 'invoiceUuid',
      'product_id': 'productUuid',
      'unit_price_minor': 'unitPrice',
      'cost_price_minor_snapshot': 'costPriceSnapshot',
      'batch_id': 'batchUuid',
      'discount_minor': 'discount',
      'tax_amount_minor': 'taxAmount',
      'line_total_minor': 'lineTotal',
    },
    'payments': {
      'id': 'uuid',
      'invoice_id': 'invoiceUuid',
      'party_id': 'partyUuid',
      'amount_minor': 'amount',
    },
    'stock_movements': {
      'id': 'uuid',
      'product_id': 'productUuid',
      'invoice_id': 'invoiceUuid',
      'batch_id': 'batchUuid',
      'unit_cost_minor': 'unitCost',
    },
    'quotes': {
      'id': 'uuid',
      'party_id': 'partyUuid',
      'converted_invoice_id': 'convertedInvoiceUuid',
      'subtotal_minor': 'subtotal',
      'discount_total_minor': 'discountTotal',
      'tax_total_minor': 'taxTotal',
      'total_minor': 'total',
    },
    'quote_items': {
      'id': 'uuid',
      'quote_id': 'quoteUuid',
      'product_id': 'productUuid',
      'unit_price_minor': 'unitPrice',
      'line_total_minor': 'lineTotal',
    },
    'document_series': {'id': 'uuid'},
  };

  /// Ordered table sheets matching FK parent-before-child restore order.
  static const List<ExcelTableSheetSchema> tableSheets = [
    ExcelTableSheetSchema(
      sqlTableName: 'products',
      sheetName: 'Products',
      columns: [
        ExcelColumnDef('uuid', ExcelColumnType.text),
        ExcelColumnDef('name', ExcelColumnType.text),
        ExcelColumnDef('price', ExcelColumnType.money),
        ExcelColumnDef('mrp', ExcelColumnType.money, nullable: true),
        ExcelColumnDef('costPrice', ExcelColumnType.money, nullable: true),
        ExcelColumnDef('unit', ExcelColumnType.text),
        ExcelColumnDef('stockQuantity', ExcelColumnType.integer),
        ExcelColumnDef('stockMilli', ExcelColumnType.integer, nullable: true),
        ExcelColumnDef('category', ExcelColumnType.text),
        ExcelColumnDef('subCategory', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('gstRate', ExcelColumnType.decimal),
        ExcelColumnDef('itemCode', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('hsnSac', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('isService', ExcelColumnType.boolean),
        ExcelColumnDef('durationMinutes', ExcelColumnType.integer, nullable: true),
        ExcelColumnDef('specialist', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('lowStockThreshold', ExcelColumnType.integer),
        ExcelColumnDef('lowStockThresholdMilli', ExcelColumnType.integer, nullable: true),
        ExcelColumnDef('maxStockLevel', ExcelColumnType.integer, nullable: true),
        ExcelColumnDef('shelfLocation', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('description', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('iconEmoji', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('imagePath', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('archivedAt', ExcelColumnType.isoTimestamp, nullable: true),
        ExcelColumnDef('barcode', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('barcodeType', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('createdAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('updatedAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('deletedAt', ExcelColumnType.isoTimestamp, nullable: true),
      ],
    ),
    ExcelTableSheetSchema(
      sqlTableName: 'product_batches',
      sheetName: 'ProductBatches',
      columns: [
        ExcelColumnDef('uuid', ExcelColumnType.text),
        ExcelColumnDef('productUuid', ExcelColumnType.text),
        ExcelColumnDef('batchNumber', ExcelColumnType.text),
        ExcelColumnDef('expiryDate', ExcelColumnType.isoTimestamp, nullable: true),
        ExcelColumnDef('manufacturedDate', ExcelColumnType.isoTimestamp, nullable: true),
        ExcelColumnDef('quantityMilli', ExcelColumnType.integer),
        ExcelColumnDef('costPrice', ExcelColumnType.money, nullable: true),
        ExcelColumnDef('notes', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('createdAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('updatedAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('deletedAt', ExcelColumnType.isoTimestamp, nullable: true),
      ],
    ),
    ExcelTableSheetSchema(
      sqlTableName: 'parties',
      sheetName: 'Parties',
      columns: [
        ExcelColumnDef('uuid', ExcelColumnType.text),
        ExcelColumnDef('name', ExcelColumnType.text),
        ExcelColumnDef('businessName', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('phoneNumber', ExcelColumnType.text),
        ExcelColumnDef('balance', ExcelColumnType.money),
        ExcelColumnDef('businessAddress', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('taxId', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('taxIdType', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('countryCode', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('stateCode', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('email', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('pinCode', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('paymentTerms', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('createdAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('updatedAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('deletedAt', ExcelColumnType.isoTimestamp, nullable: true),
      ],
    ),
    ExcelTableSheetSchema(
      sqlTableName: 'invoices',
      sheetName: 'Invoices',
      columns: [
        ExcelColumnDef('uuid', ExcelColumnType.text),
        ExcelColumnDef('series', ExcelColumnType.text),
        ExcelColumnDef('financialYear', ExcelColumnType.text),
        ExcelColumnDef('invoiceNumber', ExcelColumnType.text),
        ExcelColumnDef('partyUuid', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('clientName', ExcelColumnType.text),
        ExcelColumnDef('invoiceDate', ExcelColumnType.excelDate),
        ExcelColumnDef('dueDate', ExcelColumnType.excelDate, nullable: true),
        ExcelColumnDef('subtotal', ExcelColumnType.money),
        ExcelColumnDef('discountTotal', ExcelColumnType.money),
        ExcelColumnDef('taxTotal', ExcelColumnType.money),
        ExcelColumnDef('total', ExcelColumnType.money),
        ExcelColumnDef('amountPaid', ExcelColumnType.money),
        ExcelColumnDef('currency', ExcelColumnType.text),
        ExcelColumnDef('paymentMethod', ExcelColumnType.text),
        ExcelColumnDef('status', ExcelColumnType.text),
        ExcelColumnDef('notes', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('businessNameSnapshot', ExcelColumnType.text),
        ExcelColumnDef('businessTaxIdSnapshot', ExcelColumnType.text),
        ExcelColumnDef('businessAddressSnapshot', ExcelColumnType.text),
        ExcelColumnDef('businessPhoneSnapshot', ExcelColumnType.text),
        ExcelColumnDef('customerNameSnapshot', ExcelColumnType.text),
        ExcelColumnDef('customerPhoneSnapshot', ExcelColumnType.text),
        ExcelColumnDef('customerAddressSnapshot', ExcelColumnType.text),
        ExcelColumnDef('customerTaxIdSnapshot', ExcelColumnType.text),
        ExcelColumnDef('createdAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('updatedAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('deletedAt', ExcelColumnType.isoTimestamp, nullable: true),
      ],
    ),
    ExcelTableSheetSchema(
      sqlTableName: 'invoice_items',
      sheetName: 'InvoiceItems',
      columns: [
        ExcelColumnDef('uuid', ExcelColumnType.text),
        ExcelColumnDef('invoiceUuid', ExcelColumnType.text),
        ExcelColumnDef('productUuid', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('descriptionSnapshot', ExcelColumnType.text),
        ExcelColumnDef('unitSnapshot', ExcelColumnType.text),
        ExcelColumnDef('hsnSacSnapshot', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('quantity', ExcelColumnType.integer),
        ExcelColumnDef('quantityMilli', ExcelColumnType.integer, nullable: true),
        ExcelColumnDef('isService', ExcelColumnType.boolean),
        ExcelColumnDef('unitPrice', ExcelColumnType.money),
        ExcelColumnDef('costPriceSnapshot', ExcelColumnType.money, nullable: true),
        ExcelColumnDef('batchUuid', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('discount', ExcelColumnType.money),
        ExcelColumnDef('gstRate', ExcelColumnType.decimal),
        ExcelColumnDef('taxAmount', ExcelColumnType.money),
        ExcelColumnDef('lineTotal', ExcelColumnType.money),
        ExcelColumnDef('createdAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('updatedAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('deletedAt', ExcelColumnType.isoTimestamp, nullable: true),
      ],
    ),
    ExcelTableSheetSchema(
      sqlTableName: 'payments',
      sheetName: 'Payments',
      columns: [
        ExcelColumnDef('uuid', ExcelColumnType.text),
        ExcelColumnDef('invoiceUuid', ExcelColumnType.text),
        ExcelColumnDef('partyUuid', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('amount', ExcelColumnType.money),
        ExcelColumnDef('currency', ExcelColumnType.text),
        ExcelColumnDef('method', ExcelColumnType.text),
        ExcelColumnDef('paidAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('reference', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('notes', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('createdAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('updatedAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('deletedAt', ExcelColumnType.isoTimestamp, nullable: true),
      ],
    ),
    ExcelTableSheetSchema(
      sqlTableName: 'stock_movements',
      sheetName: 'StockMovements',
      columns: [
        ExcelColumnDef('uuid', ExcelColumnType.text),
        ExcelColumnDef('productUuid', ExcelColumnType.text),
        ExcelColumnDef('invoiceUuid', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('delta', ExcelColumnType.integer),
        ExcelColumnDef('deltaMilli', ExcelColumnType.integer, nullable: true),
        ExcelColumnDef('reason', ExcelColumnType.text),
        ExcelColumnDef('reasonCode', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('balanceAfter', ExcelColumnType.integer),
        ExcelColumnDef('balanceAfterMilli', ExcelColumnType.integer, nullable: true),
        ExcelColumnDef('batchUuid', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('unitCost', ExcelColumnType.money, nullable: true),
        ExcelColumnDef('createdAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('updatedAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('deletedAt', ExcelColumnType.isoTimestamp, nullable: true),
      ],
    ),
    ExcelTableSheetSchema(
      sqlTableName: 'quotes',
      sheetName: 'Quotes',
      columns: [
        ExcelColumnDef('uuid', ExcelColumnType.text),
        ExcelColumnDef('series', ExcelColumnType.text),
        ExcelColumnDef('financialYear', ExcelColumnType.text),
        ExcelColumnDef('quoteNumber', ExcelColumnType.text),
        ExcelColumnDef('partyUuid', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('clientName', ExcelColumnType.text),
        ExcelColumnDef('quoteDate', ExcelColumnType.excelDate),
        ExcelColumnDef('validUntil', ExcelColumnType.excelDate, nullable: true),
        ExcelColumnDef('subtotal', ExcelColumnType.money),
        ExcelColumnDef('discountTotal', ExcelColumnType.money),
        ExcelColumnDef('taxTotal', ExcelColumnType.money),
        ExcelColumnDef('total', ExcelColumnType.money),
        ExcelColumnDef('currency', ExcelColumnType.text),
        ExcelColumnDef('status', ExcelColumnType.text),
        ExcelColumnDef('convertedInvoiceUuid', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('notes', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('createdAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('updatedAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('deletedAt', ExcelColumnType.isoTimestamp, nullable: true),
      ],
    ),
    ExcelTableSheetSchema(
      sqlTableName: 'quote_items',
      sheetName: 'QuoteItems',
      columns: [
        ExcelColumnDef('uuid', ExcelColumnType.text),
        ExcelColumnDef('quoteUuid', ExcelColumnType.text),
        ExcelColumnDef('productUuid', ExcelColumnType.text, nullable: true),
        ExcelColumnDef('descriptionSnapshot', ExcelColumnType.text),
        ExcelColumnDef('unitSnapshot', ExcelColumnType.text),
        ExcelColumnDef('quantity', ExcelColumnType.integer),
        ExcelColumnDef('unitPrice', ExcelColumnType.money),
        ExcelColumnDef('gstRate', ExcelColumnType.decimal),
        ExcelColumnDef('lineTotal', ExcelColumnType.money),
        ExcelColumnDef('createdAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('updatedAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('deletedAt', ExcelColumnType.isoTimestamp, nullable: true),
      ],
    ),
    ExcelTableSheetSchema(
      sqlTableName: 'document_series',
      sheetName: 'DocumentSeries',
      columns: [
        ExcelColumnDef('uuid', ExcelColumnType.text),
        ExcelColumnDef('series', ExcelColumnType.text),
        ExcelColumnDef('financialYear', ExcelColumnType.text),
        ExcelColumnDef('lastNumber', ExcelColumnType.integer),
        ExcelColumnDef('createdAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('updatedAt', ExcelColumnType.isoTimestamp),
        ExcelColumnDef('deletedAt', ExcelColumnType.isoTimestamp, nullable: true),
      ],
    ),
  ];

  static Set<String> get exportedSqlTableNames =>
      tableSheets.map((s) => s.sqlTableName).toSet();

  static List<String> get allExpectedSheetNames => [
        infoSheetName,
        businessSheetName,
        assetsSheetName,
        ...tableSheets.map((s) => s.sheetName),
      ];

  static ExcelTableSheetSchema? schemaForSheet(String sheetName) {
    for (final s in tableSheets) {
      if (s.sheetName == sheetName) return s;
    }
    return null;
  }

  /// Secret or device-specific keys that must NEVER appear in a backup workbook.
  static const Set<String> forbiddenSecretOrDeviceKeys = {
    'billx_is_authenticated',
    'billx_last_auth_phone_v1',
    'billx_pref_thermal_printer_mac',
    'billx_pref_thermal_printer_name',
    'billx_pref_thermal_auto_reconnect',
    'billx_pref_first_launch_permissions_prompted',
    'billx_quick_bill_draft_v1',
    'billx_quick_bill_last_sale_v1',
    'billx_excel_backup_status_v1',
    'billx_pref_auto_backup_enabled',
    'billx_pref_auto_backup_hour',
    'billx_pref_auto_backup_minute',
    'billx_pref_first_manual_save_notice_shown',
    'billx_pin_hash_v1',
    'billx_pin_salt_v1',
    'pin',
    'pinHash',
    'pinSalt',
    'authToken',
    'jwt',
    'fcmToken',
    'apiKey',
    'printerMac',
    'printerName',
  };
}
