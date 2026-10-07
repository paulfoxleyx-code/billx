import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';

part 'app_database.g.dart';

/// Drift Table for Products catalogue & inventory
@DataClassName('ProductEntry')
class Products extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  RealColumn get price => real()();
  TextColumn get unit => text().withDefault(const Constant('piece'))();
  IntColumn get stockQuantity => integer().withDefault(const Constant(0))();
  TextColumn get category => text().withDefault(const Constant('General'))();
  RealColumn get gstRate => real().withDefault(const Constant(18.0))();

  @override
  Set<Column> get primaryKey => {id};
}

/// Drift Table for Parties & Customers
@DataClassName('PartyEntry')
class Parties extends Table {
  TextColumn get id => text()();
  TextColumn get name => text()();
  TextColumn get phoneNumber => text()();
  TextColumn get initials => text()();
  RealColumn get balance => real().withDefault(const Constant(0.0))();
  TextColumn get status => text().withDefault(const Constant('settled'))();
  TextColumn get businessAddress => text().nullable()();
  TextColumn get gstin => text().nullable()();
  TextColumn get email => text().nullable()();
  TextColumn get pinCode => text().nullable()();
  TextColumn get paymentTerms => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

/// Drift Table for Invoices & Billing History
@DataClassName('InvoiceEntry')
class Invoices extends Table {
  TextColumn get id => text()();
  TextColumn get clientName => text()();
  TextColumn get invoiceNumber => text()();
  DateTimeColumn get invoiceDate => dateTime()();
  RealColumn get amount => real()();
  TextColumn get status => text().withDefault(const Constant('paid'))();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [Products, Parties, Invoices])
class AppDatabase extends _$AppDatabase {
  AppDatabase([QueryExecutor? e]) : super(e ?? _openConnection());

  @override
  int get schemaVersion => 1;

  static QueryExecutor _openConnection() {
    return driftDatabase(name: 'billx_database');
  }

  // ── Products CRUD & Streams ────────────────────────────────────────────────
  Stream<List<ProductEntry>> watchAllProducts() => select(products).watch();
  Future<List<ProductEntry>> getAllProducts() => select(products).get();
  Future<ProductEntry?> getProductById(String id) =>
      (select(products)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  Future<int> insertProduct(ProductsCompanion entry) => into(products).insert(entry, mode: InsertMode.insertOrReplace);
  Future<bool> updateProduct(ProductEntry entry) => update(products).replace(entry);
  Future<int> deleteProductById(String id) =>
      (delete(products)..where((tbl) => tbl.id.equals(id))).go();

  // ── Parties CRUD & Streams ─────────────────────────────────────────────────
  Stream<List<PartyEntry>> watchAllParties() => select(parties).watch();
  Future<List<PartyEntry>> getAllParties() => select(parties).get();
  Future<PartyEntry?> getPartyById(String id) =>
      (select(parties)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  Future<int> insertParty(PartiesCompanion entry) => into(parties).insert(entry, mode: InsertMode.insertOrReplace);
  Future<bool> updateParty(PartyEntry entry) => update(parties).replace(entry);
  Future<int> deletePartyById(String id) =>
      (delete(parties)..where((tbl) => tbl.id.equals(id))).go();

  // ── Invoices CRUD & Streams ────────────────────────────────────────────────
  Stream<List<InvoiceEntry>> watchAllInvoices() => select(invoices).watch();
  Future<List<InvoiceEntry>> getAllInvoices() => select(invoices).get();
  Future<InvoiceEntry?> getInvoiceById(String id) =>
      (select(invoices)..where((tbl) => tbl.id.equals(id))).getSingleOrNull();
  Future<int> insertInvoice(InvoicesCompanion entry) => into(invoices).insert(entry, mode: InsertMode.insertOrReplace);
  Future<bool> updateInvoice(InvoiceEntry entry) => update(invoices).replace(entry);
  Future<int> deleteInvoiceById(String id) =>
      (delete(invoices)..where((tbl) => tbl.id.equals(id))).go();
}
