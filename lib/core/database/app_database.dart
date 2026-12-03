import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import '../utils/invoice_number_formatter.dart';
import '../utils/uuid_generator.dart';
import 'app_database_models.dart';
import 'app_database_steps.dart';
import 'database_storage_migrator.dart';

export 'app_database_models.dart';

part 'app_database.g.dart';

/// Drift Table for Products catalogue & inventory (Schema v2).
@DataClassName('ProductEntry')
@TableIndex.sql(
  'CREATE UNIQUE INDEX idx_products_barcode_active ON products (barcode) '
  'WHERE barcode IS NOT NULL AND deleted_at IS NULL AND archived_at IS NULL',
)
class Products extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  IntColumn get priceMinor => integer()();
  IntColumn get mrpMinor => integer().nullable()();
  TextColumn get unit => text().withDefault(const Constant('piece'))();
  IntColumn get stockQuantity => integer().withDefault(const Constant(0))();
  TextColumn get category => text().withDefault(const Constant('General'))();
  TextColumn get subCategory => text().nullable()();
  RealColumn get gstRate => real().withDefault(const Constant(18.0))();
  TextColumn get itemCode => text().nullable()();
  TextColumn get hsnSac => text().nullable()();
  BoolColumn get isService => boolean().withDefault(const Constant(false))();
  IntColumn get durationMinutes => integer().nullable()();
  TextColumn get specialist => text().nullable()();
  IntColumn get lowStockThreshold => integer().withDefault(const Constant(5))();
  TextColumn get description => text().nullable()();
  TextColumn get iconEmoji => text().nullable()();
  TextColumn get imagePath => text().nullable()();
  DateTimeColumn get archivedAt => dateTime().nullable()();
  TextColumn get barcode => text().nullable()();
  TextColumn get barcodeType => text().nullable()();

  // Sync & soft-delete metadata
  TextColumn get uuid => text().clientDefault(UuidGenerator.newUuidV4).unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Drift Table for Parties & Customers (Schema v2).
@DataClassName('PartyEntry')
class Parties extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get businessName => text().nullable()();
  TextColumn get phoneNumber => text()();

  /// Transactionally maintained net receivable balance in integer minor units.
  IntColumn get balanceMinor => integer().withDefault(const Constant(0))();

  TextColumn get businessAddress => text().nullable()();
  TextColumn get taxId => text().nullable()();
  TextColumn get taxIdType => text().nullable()();
  TextColumn get countryCode => text().nullable()();
  TextColumn get stateCode => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get pinCode => text().nullable()();
  TextColumn get paymentTerms => text().nullable()();

  // Sync & soft-delete metadata
  TextColumn get uuid => text().clientDefault(UuidGenerator.newUuidV4).unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Drift Table for Invoices & Billing History (Schema v2).
///
/// Stored [status] values: `'PENDING'`, `'PARTIALLY_PAID'`, `'PAID'`.
/// `OVERDUE` is derived at query time from [dueDate] whenever [status] != `'PAID'`.
@DataClassName('InvoiceEntry')
@TableIndex(
  name: 'idx_invoices_series_number',
  columns: {#series, #invoiceNumber},
  unique: true,
)
@TableIndex(name: 'idx_invoices_date', columns: {#invoiceDate})
@TableIndex(name: 'idx_invoices_party_id', columns: {#partyId})
@TableIndex(name: 'idx_invoices_status', columns: {#status})
class Invoices extends Table {
  TextColumn get id => text()();
  TextColumn get series => text().withDefault(const Constant('INV'))();
  TextColumn get financialYear => text().withDefault(const Constant(''))();
  TextColumn get invoiceNumber => text()();
  TextColumn get partyId => text()
      .nullable()
      .references(Parties, #id, onDelete: KeyAction.restrict)();
  TextColumn get clientName => text()();
  DateTimeColumn get invoiceDate => dateTime()();
  DateTimeColumn get dueDate => dateTime().nullable()();

  IntColumn get subtotalMinor => integer().withDefault(const Constant(0))();
  IntColumn get discountTotalMinor => integer().withDefault(const Constant(0))();
  IntColumn get taxTotalMinor => integer().withDefault(const Constant(0))();
  IntColumn get totalMinor => integer()();
  IntColumn get amountPaidMinor => integer().withDefault(const Constant(0))();
  TextColumn get currency => text().withDefault(const Constant('INR'))();
  TextColumn get paymentMethod => text().withDefault(const Constant('CASH'))();
  TextColumn get status => text().withDefault(const Constant('PAID'))();
  TextColumn get notes => text().nullable()();

  // Immutable point-in-time issuer and customer snapshots
  TextColumn get businessNameSnapshot =>
      text().withDefault(const Constant(''))();
  TextColumn get businessTaxIdSnapshot =>
      text().withDefault(const Constant(''))();
  TextColumn get businessAddressSnapshot =>
      text().withDefault(const Constant(''))();
  TextColumn get businessPhoneSnapshot =>
      text().withDefault(const Constant(''))();
  TextColumn get customerNameSnapshot =>
      text().withDefault(const Constant(''))();
  TextColumn get customerPhoneSnapshot =>
      text().withDefault(const Constant(''))();
  TextColumn get customerAddressSnapshot =>
      text().withDefault(const Constant(''))();
  TextColumn get customerTaxIdSnapshot =>
      text().withDefault(const Constant(''))();

  // Sync & soft-delete metadata
  TextColumn get uuid => text().clientDefault(UuidGenerator.newUuidV4).unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Line items belonging to an [Invoices] header.
@DataClassName('InvoiceItemEntry')
@TableIndex(name: 'idx_invoice_items_invoice_id', columns: {#invoiceId})
@TableIndex(name: 'idx_invoice_items_product_id', columns: {#productId})
class InvoiceItems extends Table {
  TextColumn get id => text()();
  TextColumn get invoiceId =>
      text().references(Invoices, #id, onDelete: KeyAction.restrict)();
  TextColumn get productId => text()
      .nullable()
      .references(Products, #id, onDelete: KeyAction.restrict)();
  TextColumn get descriptionSnapshot => text()();
  TextColumn get unitSnapshot => text().withDefault(const Constant('piece'))();
  TextColumn get hsnSacSnapshot => text().nullable()();
  IntColumn get quantity => integer()();
  BoolColumn get isService => boolean().withDefault(const Constant(false))();
  IntColumn get unitPriceMinor => integer()();
  IntColumn get discountMinor => integer().withDefault(const Constant(0))();
  RealColumn get gstRate => real().withDefault(const Constant(0.0))();
  IntColumn get taxAmountMinor => integer().withDefault(const Constant(0))();
  IntColumn get lineTotalMinor => integer()();

  TextColumn get uuid => text().clientDefault(UuidGenerator.newUuidV4).unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Customer payments applied against an [Invoices] record.
@DataClassName('PaymentEntry')
@TableIndex(name: 'idx_payments_invoice_id', columns: {#invoiceId})
@TableIndex(name: 'idx_payments_party_id', columns: {#partyId})
class Payments extends Table {
  TextColumn get id => text()();
  TextColumn get invoiceId =>
      text().references(Invoices, #id, onDelete: KeyAction.restrict)();
  TextColumn get partyId => text()
      .nullable()
      .references(Parties, #id, onDelete: KeyAction.restrict)();
  IntColumn get amountMinor => integer()();
  TextColumn get currency => text().withDefault(const Constant('INR'))();
  TextColumn get method => text().withDefault(const Constant('CASH'))();
  DateTimeColumn get paidAt => dateTime()();
  TextColumn get reference => text().nullable()();
  TextColumn get notes => text().nullable()();

  TextColumn get uuid => text().clientDefault(UuidGenerator.newUuidV4).unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Inventory audit ledger tracking every product stock change.
@DataClassName('StockMovementEntry')
@TableIndex(name: 'idx_stock_movements_product_id', columns: {#productId})
@TableIndex(name: 'idx_stock_movements_invoice_id', columns: {#invoiceId})
class StockMovements extends Table {
  TextColumn get id => text()();
  TextColumn get productId =>
      text().references(Products, #id, onDelete: KeyAction.restrict)();
  TextColumn get invoiceId => text()
      .nullable()
      .references(Invoices, #id, onDelete: KeyAction.restrict)();
  IntColumn get delta => integer()();
  TextColumn get reason => text()();
  IntColumn get balanceAfter => integer()();

  TextColumn get uuid => text().clientDefault(UuidGenerator.newUuidV4).unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Quotations header table.
@DataClassName('QuoteEntry')
@TableIndex(
  name: 'idx_quotes_series_number',
  columns: {#series, #quoteNumber},
  unique: true,
)
@TableIndex(name: 'idx_quotes_party_id', columns: {#partyId})
class Quotes extends Table {
  TextColumn get id => text()();
  TextColumn get series => text().withDefault(const Constant('QT'))();
  TextColumn get financialYear => text().withDefault(const Constant(''))();
  TextColumn get quoteNumber => text()();
  TextColumn get partyId => text()
      .nullable()
      .references(Parties, #id, onDelete: KeyAction.restrict)();
  TextColumn get clientName => text()();
  DateTimeColumn get quoteDate => dateTime()();
  DateTimeColumn get validUntil => dateTime().nullable()();
  IntColumn get subtotalMinor => integer().withDefault(const Constant(0))();
  IntColumn get discountTotalMinor => integer().withDefault(const Constant(0))();
  IntColumn get taxTotalMinor => integer().withDefault(const Constant(0))();
  IntColumn get totalMinor => integer()();
  TextColumn get currency => text().withDefault(const Constant('INR'))();
  TextColumn get status => text().withDefault(const Constant('DRAFT'))();
  TextColumn get convertedInvoiceId => text()
      .nullable()
      .references(Invoices, #id, onDelete: KeyAction.restrict)();
  TextColumn get notes => text().nullable()();

  TextColumn get uuid => text().clientDefault(UuidGenerator.newUuidV4).unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Line items belonging to a [Quotes] record.
@DataClassName('QuoteItemEntry')
@TableIndex(name: 'idx_quote_items_quote_id', columns: {#quoteId})
class QuoteItems extends Table {
  TextColumn get id => text()();
  TextColumn get quoteId =>
      text().references(Quotes, #id, onDelete: KeyAction.restrict)();
  TextColumn get productId => text()
      .nullable()
      .references(Products, #id, onDelete: KeyAction.restrict)();
  TextColumn get descriptionSnapshot => text()();
  TextColumn get unitSnapshot => text().withDefault(const Constant('piece'))();
  IntColumn get quantity => integer()();
  IntColumn get unitPriceMinor => integer()();
  RealColumn get gstRate => real().withDefault(const Constant(0.0))();
  IntColumn get lineTotalMinor => integer()();

  TextColumn get uuid => text().clientDefault(UuidGenerator.newUuidV4).unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Atomic sequence counter per document series and financial year.
/// Also reused by Phase B barcode generation (`series = 'barcode'`, `financialYear = ''`).
@DataClassName('DocumentSeriesEntry')
@TableIndex(
  name: 'idx_document_series_key',
  columns: {#series, #financialYear},
  unique: true,
)
class DocumentSeries extends Table {
  TextColumn get id => text()();
  TextColumn get series => text()();
  TextColumn get financialYear => text().withDefault(const Constant(''))();
  IntColumn get lastNumber => integer().withDefault(const Constant(0))();

  TextColumn get uuid => text().clientDefault(UuidGenerator.newUuidV4).unique()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get deletedAt => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(
  tables: [
    Products,
    Parties,
    Invoices,
    InvoiceItems,
    Payments,
    StockMovements,
    Quotes,
    QuoteItems,
    DocumentSeries,
  ],
)
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  static const int currentSchemaVersion = 2;

  @override
  int get schemaVersion => currentSchemaVersion;

  static QueryExecutor _openConnection() {
    return driftDatabase(
      name: DatabaseStorageMigrator.defaultDatabaseName,
      native: const DriftNativeOptions(
        databaseDirectory: DatabaseStorageMigrator.prepareDefaultDirectory,
      ),
    );
  }

  static const CustomExpression<String> _sqlUuidV4 = CustomExpression<String>(
    "lower(hex(randomblob(4)) || '-' || hex(randomblob(2)) || '-4' || "
    "substr(hex(randomblob(2)), 2) || '-' || "
    "substr('89ab', 1 + abs(random() % 4), 1) || "
    "substr(hex(randomblob(2)), 2) || '-' || hex(randomblob(6)))",
  );
  static const CustomExpression<int> _sqlNowEpoch =
      CustomExpression<int>("CAST(strftime('%s', 'now') AS INTEGER)");

  @override
  MigrationStrategy get migration => MigrationStrategy(
        onCreate: (m) async {
          await m.createAll();
        },
        onUpgrade: stepByStep(
          from1To2: (m, schema) async {
            await m.alterTable(
              TableMigration(
                schema.products,
                newColumns: [
                  schema.products.priceMinor,
                  schema.products.mrpMinor,
                  schema.products.subCategory,
                  schema.products.itemCode,
                  schema.products.hsnSac,
                  schema.products.isService,
                  schema.products.durationMinutes,
                  schema.products.specialist,
                  schema.products.lowStockThreshold,
                  schema.products.description,
                  schema.products.iconEmoji,
                  schema.products.imagePath,
                  schema.products.archivedAt,
                  schema.products.barcode,
                  schema.products.barcodeType,
                  schema.products.uuid,
                  schema.products.createdAt,
                  schema.products.updatedAt,
                  schema.products.deletedAt,
                ],
                columnTransformer: {
                  schema.products.priceMinor: const CustomExpression<int>(
                    'CAST(ROUND(price * 100.0) AS INTEGER)',
                  ),
                  schema.products.uuid: _sqlUuidV4,
                  schema.products.createdAt: _sqlNowEpoch,
                  schema.products.updatedAt: _sqlNowEpoch,
                },
              ),
            );

            await m.alterTable(
              TableMigration(
                schema.parties,
                newColumns: [
                  schema.parties.businessName,
                  schema.parties.balanceMinor,
                  schema.parties.taxId,
                  schema.parties.taxIdType,
                  schema.parties.countryCode,
                  schema.parties.stateCode,
                  schema.parties.uuid,
                  schema.parties.createdAt,
                  schema.parties.updatedAt,
                  schema.parties.deletedAt,
                ],
                columnTransformer: {
                  schema.parties.balanceMinor: const CustomExpression<int>(
                    'CAST(ROUND(balance * 100.0) AS INTEGER)',
                  ),
                  schema.parties.taxId: const CustomExpression<String>('gstin'),
                  schema.parties.taxIdType: const CustomExpression<String>(
                    "CASE WHEN gstin IS NOT NULL AND trim(gstin) != '' AND "
                    "lower(trim(gstin)) != 'not registered' THEN 'GSTIN' ELSE NULL END",
                  ),
                  schema.parties.uuid: _sqlUuidV4,
                  schema.parties.createdAt: _sqlNowEpoch,
                  schema.parties.updatedAt: _sqlNowEpoch,
                },
              ),
            );

            await m.alterTable(
              TableMigration(
                schema.invoices,
                newColumns: [
                  schema.invoices.series,
                  schema.invoices.financialYear,
                  schema.invoices.partyId,
                  schema.invoices.dueDate,
                  schema.invoices.subtotalMinor,
                  schema.invoices.discountTotalMinor,
                  schema.invoices.taxTotalMinor,
                  schema.invoices.totalMinor,
                  schema.invoices.amountPaidMinor,
                  schema.invoices.currency,
                  schema.invoices.paymentMethod,
                  schema.invoices.status,
                  schema.invoices.notes,
                  schema.invoices.businessNameSnapshot,
                  schema.invoices.businessTaxIdSnapshot,
                  schema.invoices.businessAddressSnapshot,
                  schema.invoices.businessPhoneSnapshot,
                  schema.invoices.customerNameSnapshot,
                  schema.invoices.customerPhoneSnapshot,
                  schema.invoices.customerAddressSnapshot,
                  schema.invoices.customerTaxIdSnapshot,
                  schema.invoices.uuid,
                  schema.invoices.createdAt,
                  schema.invoices.updatedAt,
                  schema.invoices.deletedAt,
                ],
                columnTransformer: {
                  schema.invoices.series: const CustomExpression<String>("'INV'"),
                  schema.invoices.financialYear: const CustomExpression<String>(
                    "CASE "
                    "WHEN CAST(strftime('%m', invoice_date, 'unixepoch', 'localtime') AS INTEGER) >= 4 "
                    "THEN printf('%04d-%02d', CAST(strftime('%Y', invoice_date, 'unixepoch', 'localtime') AS INTEGER), "
                    "(CAST(strftime('%Y', invoice_date, 'unixepoch', 'localtime') AS INTEGER) + 1) % 100) "
                    "ELSE printf('%04d-%02d', CAST(strftime('%Y', invoice_date, 'unixepoch', 'localtime') AS INTEGER) - 1, "
                    "CAST(strftime('%Y', invoice_date, 'unixepoch', 'localtime') AS INTEGER) % 100) END",
                  ),
                  schema.invoices.dueDate: const CustomExpression<int>(
                    "CASE "
                    "WHEN lower(trim(status)) = 'overdue' THEN "
                    "CASE WHEN invoice_date < CAST(strftime('%s', 'now') AS INTEGER) "
                    "THEN invoice_date "
                    "ELSE CAST(strftime('%s', 'now') AS INTEGER) - 86400 END "
                    "ELSE NULL END",
                  ),
                  schema.invoices.subtotalMinor: const CustomExpression<int>(
                    'CAST(ROUND(amount * 100.0) AS INTEGER)',
                  ),
                  schema.invoices.totalMinor: const CustomExpression<int>(
                    'CAST(ROUND(amount * 100.0) AS INTEGER)',
                  ),
                  schema.invoices.amountPaidMinor: const CustomExpression<int>(
                    "CASE WHEN lower(trim(status)) = 'paid' "
                    "THEN CAST(ROUND(amount * 100.0) AS INTEGER) ELSE 0 END",
                  ),
                  schema.invoices.status: const CustomExpression<String>(
                    "CASE WHEN lower(trim(status)) = 'paid' THEN 'PAID' "
                    "WHEN lower(trim(status)) = 'partially_paid' THEN 'PARTIALLY_PAID' "
                    "ELSE 'PENDING' END",
                  ),
                  schema.invoices.customerNameSnapshot:
                      const CustomExpression<String>('client_name'),
                  schema.invoices.uuid: _sqlUuidV4,
                  schema.invoices.createdAt: _sqlNowEpoch,
                  schema.invoices.updatedAt: _sqlNowEpoch,
                },
              ),
            );

            await m.createTable(schema.invoiceItems);
            await m.createTable(schema.payments);
            await m.createTable(schema.stockMovements);
            await m.createTable(schema.quotes);
            await m.createTable(schema.quoteItems);
            await m.createTable(schema.documentSeries);

            await m.createIndex(schema.idxProductsBarcodeActive);
            await m.createIndex(schema.idxInvoicesSeriesNumber);
            await m.createIndex(schema.idxInvoicesDate);
            await m.createIndex(schema.idxInvoicesPartyId);
            await m.createIndex(schema.idxInvoicesStatus);
            await m.createIndex(schema.idxInvoiceItemsInvoiceId);
            await m.createIndex(schema.idxInvoiceItemsProductId);
            await m.createIndex(schema.idxPaymentsInvoiceId);
            await m.createIndex(schema.idxPaymentsPartyId);
            await m.createIndex(schema.idxStockMovementsProductId);
            await m.createIndex(schema.idxStockMovementsInvoiceId);
            await m.createIndex(schema.idxQuotesSeriesNumber);
            await m.createIndex(schema.idxQuotesPartyId);
            await m.createIndex(schema.idxQuoteItemsQuoteId);
            await m.createIndex(schema.idxDocumentSeriesKey);
          },
        ),
        beforeOpen: (details) async {
          await customStatement('PRAGMA foreign_keys = ON');
        },
      );

  // ── Products CRUD & Streams ────────────────────────────────────────────────
  Stream<List<ProductEntry>> watchAllProducts() => (select(products)
        ..where((tbl) => tbl.deletedAt.isNull() & tbl.archivedAt.isNull()))
      .watch();

  Future<List<ProductEntry>> getAllProducts() => (select(products)
        ..where((tbl) => tbl.deletedAt.isNull() & tbl.archivedAt.isNull()))
      .get();

  Future<ProductEntry?> getProductById(String id) => (select(products)
        ..where((tbl) => tbl.id.equals(id) & tbl.deletedAt.isNull()))
      .getSingleOrNull();

  /// Finds an active (non-deleted, non-archived) product currently using
  /// [barcode]. Optionally excludes [excludeProductId] during product edits.
  Future<ProductEntry?> findActiveProductByBarcode(
    String barcode, {
    String? excludeProductId,
  }) {
    final trimmed = barcode.trim();
    if (trimmed.isEmpty) return Future.value(null);
    return (select(products)
          ..where((tbl) {
            Expression<bool> condition = tbl.barcode.equals(trimmed) &
                tbl.deletedAt.isNull() &
                tbl.archivedAt.isNull();
            if (excludeProductId != null &&
                excludeProductId.trim().isNotEmpty) {
              condition =
                  condition & tbl.id.equals(excludeProductId.trim()).not();
            }
            return condition;
          }))
        .getSingleOrNull();
  }

  Future<int> insertProduct(ProductsCompanion entry) => into(products).insert(
        entry,
        onConflict: DoUpdate(
          (_) => entry.copyWith(
            uuid: const Value.absent(),
            createdAt: const Value.absent(),
          ),
        ),
      );

  Future<bool> updateProduct(ProductEntry entry) =>
      update(products).replace(entry);

  Future<int> deleteProductById(String id) {
    final now = DateTime.now();
    return (update(products)..where((tbl) => tbl.id.equals(id))).write(
      ProductsCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  // ── Parties CRUD & Streams ─────────────────────────────────────────────────
  Stream<List<PartyEntry>> watchAllParties() =>
      (select(parties)..where((tbl) => tbl.deletedAt.isNull())).watch();

  Future<List<PartyEntry>> getAllParties() =>
      (select(parties)..where((tbl) => tbl.deletedAt.isNull())).get();

  Future<PartyEntry?> getPartyById(String id) => (select(parties)
        ..where((tbl) => tbl.id.equals(id) & tbl.deletedAt.isNull()))
      .getSingleOrNull();

  Future<int> insertParty(PartiesCompanion entry) => into(parties).insert(
        entry,
        onConflict: DoUpdate(
          (_) => entry.copyWith(
            uuid: const Value.absent(),
            createdAt: const Value.absent(),
          ),
        ),
      );

  Future<bool> updateParty(PartyEntry entry) => update(parties).replace(entry);

  Future<int> deletePartyById(String id) {
    final now = DateTime.now();
    return (update(parties)..where((tbl) => tbl.id.equals(id))).write(
      PartiesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  // ── Invoices, Line Items, Payments & Series ─────────────────────────────────
  Stream<List<InvoiceEntry>> watchAllInvoices() =>
      (select(invoices)..where((tbl) => tbl.deletedAt.isNull())).watch();

  Future<List<InvoiceEntry>> getAllInvoices() =>
      (select(invoices)..where((tbl) => tbl.deletedAt.isNull())).get();

  Future<InvoiceEntry?> getInvoiceById(String id) => (select(invoices)
        ..where((tbl) => tbl.id.equals(id) & tbl.deletedAt.isNull()))
      .getSingleOrNull();

  Future<int> insertInvoice(InvoicesCompanion entry) => into(invoices).insert(
        entry,
        onConflict: DoUpdate(
          (_) => entry.copyWith(
            uuid: const Value.absent(),
            createdAt: const Value.absent(),
          ),
        ),
      );

  Future<bool> updateInvoice(InvoiceEntry entry) =>
      update(invoices).replace(entry);

  Future<int> deleteInvoiceById(String id) {
    final now = DateTime.now();
    return (update(invoices)..where((tbl) => tbl.id.equals(id))).write(
      InvoicesCompanion(
        deletedAt: Value(now),
        updatedAt: Value(now),
      ),
    );
  }

  Future<List<InvoiceItemEntry>> getInvoiceItemsForInvoice(String invoiceId) =>
      (select(invoiceItems)
            ..where(
              (tbl) => tbl.invoiceId.equals(invoiceId) & tbl.deletedAt.isNull(),
            ))
          .get();

  Future<List<PaymentEntry>> getPaymentsForInvoice(String invoiceId) =>
      (select(payments)
            ..where(
              (tbl) => tbl.invoiceId.equals(invoiceId) & tbl.deletedAt.isNull(),
            ))
          .get();

  Future<List<StockMovementEntry>> getStockMovementsForProduct(
    String productId,
  ) =>
      (select(stockMovements)
            ..where(
              (tbl) => tbl.productId.equals(productId) & tbl.deletedAt.isNull(),
            ))
          .get();

  /// Computes effective invoice status at query time (`OVERDUE` derived from [dueDate]).
  static String deriveEffectiveStatus(InvoiceEntry entry, {DateTime? now}) {
    final normalized = entry.status.toUpperCase().trim();
    if (normalized == 'PAID') return 'PAID';
    final referenceNow = now ?? DateTime.now();
    if (entry.dueDate != null && entry.dueDate!.isBefore(referenceNow)) {
      return 'OVERDUE';
    }
    if (normalized == 'PARTIALLY_PAID') return 'PARTIALLY_PAID';
    return 'PENDING';
  }

  /// Returns active party IDs that currently have at least one unpaid overdue invoice.
  Future<Set<String>> getOverduePartyIds({DateTime? asOf}) async {
    final cutoff = asOf ?? DateTime.now();
    final rows = await (select(invoices)
          ..where(
            (tbl) =>
                tbl.deletedAt.isNull() &
                tbl.partyId.isNotNull() &
                tbl.status.equals('PAID').not() &
                tbl.dueDate.isSmallerThanValue(cutoff),
          ))
        .get();
    return rows.map((r) => r.partyId!).toSet();
  }

  /// Previews the next sequence number without advancing the persistent counter.
  Future<int> previewNextSeriesNumber({
    required String series,
    String financialYear = '',
  }) async {
    final existing = await (select(documentSeries)
          ..where(
            (tbl) =>
                tbl.series.equals(series) &
                tbl.financialYear.equals(financialYear) &
                tbl.deletedAt.isNull(),
          ))
        .getSingleOrNull();
    return (existing?.lastNumber ?? 0) + 1;
  }

  /// Atomically increments and returns the next consecutive sequence number
  /// for `(series, financialYear)`.
  Future<int> allocateNextSeriesNumber({
    required String series,
    String financialYear = '',
  }) async {
    final now = DateTime.now();
    final keyId = '$series:$financialYear';
    final existing = await (select(documentSeries)
          ..where(
            (tbl) =>
                tbl.series.equals(series) &
                tbl.financialYear.equals(financialYear) &
                tbl.deletedAt.isNull(),
          ))
        .getSingleOrNull();

    if (existing == null) {
      await into(documentSeries).insert(
        DocumentSeriesCompanion(
          id: Value(keyId),
          series: Value(series),
          financialYear: Value(financialYear),
          lastNumber: const Value(1),
          uuid: Value(UuidGenerator.newUuidV4()),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );
      return 1;
    }

    final nextNum = existing.lastNumber + 1;
    await (update(documentSeries)..where((tbl) => tbl.id.equals(existing.id)))
        .write(
      DocumentSeriesCompanion(
        lastNumber: Value(nextNum),
        updatedAt: Value(now),
      ),
    );
    return nextNum;
  }

  static String _resolveStoredInvoiceStatus({
    required int totalMinor,
    required int amountPaidMinor,
    required String paymentMethod,
  }) {
    if (paymentMethod.toUpperCase() == 'CREDIT' && amountPaidMinor <= 0) {
      return 'PENDING';
    }
    if (amountPaidMinor >= totalMinor && totalMinor > 0) {
      return 'PAID';
    }
    if (amountPaidMinor > 0 && amountPaidMinor < totalMinor) {
      return 'PARTIALLY_PAID';
    }
    return amountPaidMinor >= totalMinor ? 'PAID' : 'PENDING';
  }

  /// Atomically creates a complete invoice, its line items, inventory movements,
  /// payment record, and party balance update inside one SQLite transaction.
  Future<InvoiceEntry> createBillTransaction(CreateBillRequest request) async {
    return transaction(() async {
      final now = DateTime.now();
      final series = InvoiceNumberFormatter.sanitizeSeries(request.series);
      final fy =
          InvoiceNumberFormatter.indiaFinancialYear(request.invoiceDate);

      final String resolvedInvoiceNumber;
      if (request.useAtomicSeriesNumber ||
          request.invoiceNumber == null ||
          request.invoiceNumber!.trim().isEmpty) {
        final seq = await allocateNextSeriesNumber(
          series: series,
          financialYear: fy,
        );
        resolvedInvoiceNumber = InvoiceNumberFormatter.formatInvoiceNumber(
          series: series,
          financialYear: fy,
          sequence: seq,
        );
      } else {
        resolvedInvoiceNumber = request.invoiceNumber!.trim();
      }

      final invId = (request.invoiceId != null &&
              request.invoiceId!.trim().isNotEmpty)
          ? request.invoiceId!.trim()
          : UuidGenerator.newUuidV4();

      PartyEntry? linkedParty;
      if (request.partyId != null && request.partyId!.trim().isNotEmpty) {
        linkedParty = await getPartyById(request.partyId!.trim());
      }
      final resolvedPartyId = linkedParty?.id;

      final clampedPaidMinor =
          request.amountPaidMinor.clamp(0, request.totalMinor);
      final statusStr = _resolveStoredInvoiceStatus(
        totalMinor: request.totalMinor,
        amountPaidMinor: clampedPaidMinor,
        paymentMethod: request.paymentMethod,
      );

      final resolvedClientName = request.clientName.trim().isEmpty
          ? 'Walk-in Customer'
          : request.clientName.trim();

      final entry = InvoicesCompanion(
        id: Value(invId),
        series: Value(series),
        financialYear: Value(fy),
        invoiceNumber: Value(resolvedInvoiceNumber),
        partyId: Value(resolvedPartyId),
        clientName: Value(resolvedClientName),
        invoiceDate: Value(request.invoiceDate),
        dueDate: Value(request.dueDate),
        subtotalMinor: Value(request.subtotalMinor),
        discountTotalMinor: Value(request.discountTotalMinor),
        taxTotalMinor: Value(request.taxTotalMinor),
        totalMinor: Value(request.totalMinor),
        amountPaidMinor: Value(clampedPaidMinor),
        currency: Value(request.currency.toUpperCase()),
        paymentMethod: Value(request.paymentMethod.toUpperCase()),
        status: Value(statusStr),
        notes: Value(request.notes),
        businessNameSnapshot: Value(request.businessNameSnapshot),
        businessTaxIdSnapshot: Value(request.businessTaxIdSnapshot),
        businessAddressSnapshot: Value(request.businessAddressSnapshot),
        businessPhoneSnapshot: Value(request.businessPhoneSnapshot),
        customerNameSnapshot: Value(
          request.customerNameSnapshot.trim().isNotEmpty
              ? request.customerNameSnapshot.trim()
              : resolvedClientName,
        ),
        customerPhoneSnapshot: Value(request.customerPhoneSnapshot),
        customerAddressSnapshot: Value(request.customerAddressSnapshot),
        customerTaxIdSnapshot: Value(request.customerTaxIdSnapshot),
        uuid: Value(UuidGenerator.newUuidV4()),
        createdAt: Value(now),
        updatedAt: Value(now),
      );
      await into(invoices).insert(entry);

      for (final item in request.items) {
        ProductEntry? catalogProduct;
        if (item.productId != null && item.productId!.trim().isNotEmpty) {
          catalogProduct = await getProductById(item.productId!.trim());
        }

        await into(invoiceItems).insert(
          InvoiceItemsCompanion(
            id: Value(UuidGenerator.newUuidV4()),
            invoiceId: Value(invId),
            productId: Value(catalogProduct?.id),
            descriptionSnapshot: Value(item.description),
            unitSnapshot: Value(item.unit),
            hsnSacSnapshot: Value(
              item.hsnSac ?? catalogProduct?.hsnSac,
            ),
            quantity: Value(item.quantity),
            isService: Value(item.isService),
            unitPriceMinor: Value(item.unitPriceMinor),
            discountMinor: Value(item.discountMinor),
            gstRate: Value(item.gstRate),
            taxAmountMinor: Value(item.taxAmountMinor),
            lineTotalMinor: Value(item.lineTotalMinor),
            uuid: Value(UuidGenerator.newUuidV4()),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );

        if (catalogProduct != null && !item.isService && item.quantity > 0) {
          final updatedStock =
              (catalogProduct.stockQuantity - item.quantity).clamp(0, 9999999);
          await (update(products)
                ..where((tbl) => tbl.id.equals(catalogProduct!.id)))
              .write(
            ProductsCompanion(
              stockQuantity: Value(updatedStock),
              updatedAt: Value(now),
            ),
          );
          await into(stockMovements).insert(
            StockMovementsCompanion(
              id: Value(UuidGenerator.newUuidV4()),
              productId: Value(catalogProduct.id),
              invoiceId: Value(invId),
              delta: Value(-item.quantity),
              reason: const Value('SALE'),
              balanceAfter: Value(updatedStock),
              uuid: Value(UuidGenerator.newUuidV4()),
              createdAt: Value(now),
              updatedAt: Value(now),
            ),
          );
        }
      }

      if (clampedPaidMinor > 0) {
        await into(payments).insert(
          PaymentsCompanion(
            id: Value(UuidGenerator.newUuidV4()),
            invoiceId: Value(invId),
            partyId: Value(resolvedPartyId),
            amountMinor: Value(clampedPaidMinor),
            currency: Value(request.currency.toUpperCase()),
            method: Value(request.paymentMethod.toUpperCase()),
            paidAt: Value(request.invoiceDate),
            uuid: Value(UuidGenerator.newUuidV4()),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }

      final unpaidMinor = request.totalMinor - clampedPaidMinor;
      if (linkedParty != null && unpaidMinor > 0) {
        await (update(parties)..where((tbl) => tbl.id.equals(linkedParty!.id)))
            .write(
          PartiesCompanion(
            balanceMinor: Value(linkedParty.balanceMinor + unpaidMinor),
            updatedAt: Value(now),
          ),
        );
      }

      return (await getInvoiceById(invId))!;
    });
  }

  /// Records a subsequent payment against an existing invoice, updating invoice status
  /// and party balance in the same SQLite transaction.
  Future<InvoiceEntry> recordPaymentTransaction({
    required String invoiceId,
    required int amountMinor,
    String method = 'CASH',
    DateTime? paidAt,
    String? reference,
    String? notes,
  }) async {
    return transaction(() async {
      final inv = await getInvoiceById(invoiceId);
      if (inv == null) {
        throw StateError('Invoice not found: $invoiceId');
      }
      if (amountMinor <= 0) {
        throw ArgumentError.value(amountMinor, 'amountMinor', 'Must be > 0');
      }

      final now = DateTime.now();
      final paymentDate = paidAt ?? now;
      final remaining = (inv.totalMinor - inv.amountPaidMinor).clamp(0, inv.totalMinor);
      final applied = amountMinor > remaining ? remaining : amountMinor;
      final newPaid = inv.amountPaidMinor + applied;
      final newStatus = _resolveStoredInvoiceStatus(
        totalMinor: inv.totalMinor,
        amountPaidMinor: newPaid,
        paymentMethod: method,
      );

      await into(payments).insert(
        PaymentsCompanion(
          id: Value(UuidGenerator.newUuidV4()),
          invoiceId: Value(inv.id),
          partyId: Value(inv.partyId),
          amountMinor: Value(applied),
          currency: Value(inv.currency),
          method: Value(method.toUpperCase()),
          paidAt: Value(paymentDate),
          reference: Value(reference),
          notes: Value(notes),
          uuid: Value(UuidGenerator.newUuidV4()),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      await (update(invoices)..where((tbl) => tbl.id.equals(inv.id))).write(
        InvoicesCompanion(
          amountPaidMinor: Value(newPaid),
          status: Value(newStatus),
          updatedAt: Value(now),
        ),
      );

      if (inv.partyId != null && applied > 0) {
        final party = await getPartyById(inv.partyId!);
        if (party != null) {
          await (update(parties)..where((tbl) => tbl.id.equals(party.id))).write(
            PartiesCompanion(
              balanceMinor: Value((party.balanceMinor - applied).clamp(0, 999999999)),
              updatedAt: Value(now),
            ),
          );
        }
      }

      return (await getInvoiceById(inv.id))!;
    });
  }

  /// Creates a quotation and its line items atomically in one transaction.
  Future<QuoteEntry> createQuoteTransaction(CreateQuoteRequest request) async {
    return transaction(() async {
      final now = DateTime.now();
      final series = InvoiceNumberFormatter.sanitizeSeries(
        request.series.isEmpty ? 'QT' : request.series,
      );
      final fy = InvoiceNumberFormatter.indiaFinancialYear(request.quoteDate);

      final String resolvedQuoteNumber;
      if (request.quoteNumber != null && request.quoteNumber!.trim().isNotEmpty) {
        resolvedQuoteNumber = request.quoteNumber!.trim();
      } else {
        final seq = await allocateNextSeriesNumber(
          series: series,
          financialYear: fy,
        );
        resolvedQuoteNumber = InvoiceNumberFormatter.formatInvoiceNumber(
          series: series,
          financialYear: fy,
          sequence: seq,
        );
      }

      final qId = (request.quoteId != null && request.quoteId!.trim().isNotEmpty)
          ? request.quoteId!.trim()
          : UuidGenerator.newUuidV4();

      PartyEntry? linkedParty;
      if (request.partyId != null && request.partyId!.trim().isNotEmpty) {
        linkedParty = await getPartyById(request.partyId!.trim());
      }

      await into(quotes).insert(
        QuotesCompanion(
          id: Value(qId),
          series: Value(series),
          financialYear: Value(fy),
          quoteNumber: Value(resolvedQuoteNumber),
          partyId: Value(linkedParty?.id),
          clientName: Value(request.clientName.trim()),
          quoteDate: Value(request.quoteDate),
          validUntil: Value(request.validUntil),
          subtotalMinor: Value(request.subtotalMinor),
          discountTotalMinor: Value(request.discountTotalMinor),
          taxTotalMinor: Value(request.taxTotalMinor),
          totalMinor: Value(request.totalMinor),
          currency: Value(request.currency.toUpperCase()),
          status: Value(request.status.toUpperCase()),
          notes: Value(request.notes),
          uuid: Value(UuidGenerator.newUuidV4()),
          createdAt: Value(now),
          updatedAt: Value(now),
        ),
      );

      for (final item in request.items) {
        ProductEntry? catalogProduct;
        if (item.productId != null && item.productId!.trim().isNotEmpty) {
          catalogProduct = await getProductById(item.productId!.trim());
        }
        await into(quoteItems).insert(
          QuoteItemsCompanion(
            id: Value(UuidGenerator.newUuidV4()),
            quoteId: Value(qId),
            productId: Value(catalogProduct?.id),
            descriptionSnapshot: Value(item.description),
            unitSnapshot: Value(item.unit),
            quantity: Value(item.quantity),
            unitPriceMinor: Value(item.unitPriceMinor),
            gstRate: Value(item.gstRate),
            lineTotalMinor: Value(item.lineTotalMinor),
            uuid: Value(UuidGenerator.newUuidV4()),
            createdAt: Value(now),
            updatedAt: Value(now),
          ),
        );
      }

      return (await (select(quotes)..where((tbl) => tbl.id.equals(qId))).getSingle());
    });
  }

  // ── Quotes CRUD ────────────────────────────────────────────────────────────
  Future<List<QuoteEntry>> getAllQuotes() =>
      (select(quotes)..where((tbl) => tbl.deletedAt.isNull())).get();

  Future<List<QuoteItemEntry>> getQuoteItemsForQuote(String quoteId) =>
      (select(quoteItems)
            ..where((tbl) => tbl.quoteId.equals(quoteId) & tbl.deletedAt.isNull()))
          .get();

  /// Writes a self-contained, consistent point-in-time SQLite snapshot to
  /// [targetFile] using `VACUUM INTO`. Safe even while WAL transactions exist.
  Future<void> createVacuumSnapshot(File targetFile) async {
    if (!await targetFile.parent.exists()) {
      await targetFile.parent.create(recursive: true);
    }
    if (await targetFile.exists()) {
      await targetFile.delete();
    }
    final escapedPath = targetFile.path.replaceAll("'", "''");
    await customStatement("VACUUM INTO '$escapedPath'");
  }

  /// Deletes all merchant business records inside a single transaction in
  /// child-first FK order (used when isolating a newly signed-in phone account).
  Future<void> clearAllBusinessData() async {
    await transaction(() async {
      await delete(quoteItems).go();
      await delete(quotes).go();
      await delete(stockMovements).go();
      await delete(payments).go();
      await delete(invoiceItems).go();
      await delete(invoices).go();
      await delete(products).go();
      await delete(parties).go();
      await delete(documentSeries).go();
    });
  }
}
