import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:drift/drift.dart' as drift;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../features/account/data/datasources/account_local_datasource.dart';
import '../../../features/account/data/datasources/preferences_local_datasource.dart';
import '../../../features/account/data/models/user_profile_model.dart';
import '../../../features/account/domain/entities/onboarding_preferences.dart';
import '../../../features/account/domain/entities/user_profile.dart';
import '../../../features/products/domain/services/barcode_validator.dart';
import '../../database/app_database.dart';
import '../../tax/tax_rules_catalog.dart';
import '../../utils/quantity_formatter.dart';
import '../../utils/uuid_generator.dart';
import 'excel_backup_codecs.dart';
import 'excel_backup_exporter.dart';
import 'excel_backup_schema.dart';
import 'ooxml_workbook.dart';

/// Structured validation problem surfaced when inspecting or importing an
/// `.xlsx` backup file.
class ExcelBackupProblem {
  final String sheet;

  /// 1-based Excel row number (`1` = header, `2+` = data row), or `null` for
  /// workbook/sheet-level issues.
  final int? row;
  final String reason;

  const ExcelBackupProblem({
    required this.sheet,
    this.row,
    required this.reason,
  });

  String formatLine() {
    if (row == null) {
      return '$sheet: $reason';
    }
    return '$sheet (row $row): $reason';
  }

  @override
  String toString() => formatLine();
}

/// Exception thrown when a `.xlsx` backup fails structural, type, or
/// relational validation.
///
/// Formats a concise user-facing summary with up to the first 5 problems so
/// corrupt or tampered files never crash the app.
class ExcelBackupValidationException implements Exception {
  static const int maxSummaryProblems = 5;

  final List<ExcelBackupProblem> problems;
  final int totalProblemCount;
  final String message;

  factory ExcelBackupValidationException.fromProblems(
    List<ExcelBackupProblem> problems, {
    int? totalProblemCount,
  }) {
    final total = totalProblemCount ?? problems.length;
    final preview = problems.take(maxSummaryProblems).toList(growable: false);
    final header = total == 1
        ? 'Could not restore backup:'
        : 'Could not restore backup ($total issues found):';
    final lines = <String>[
      header,
      for (final p in preview) '• ${p.formatLine()}',
      if (total > maxSummaryProblems)
        '• ...and ${total - maxSummaryProblems} more.',
    ];
    return ExcelBackupValidationException._(
      problems: List.unmodifiable(preview),
      totalProblemCount: total,
      message: lines.join('\n'),
    );
  }

  factory ExcelBackupValidationException.single({
    required String sheet,
    int? row,
    required String reason,
  }) {
    return ExcelBackupValidationException.fromProblems([
      ExcelBackupProblem(sheet: sheet, row: row, reason: reason),
    ]);
  }

  const ExcelBackupValidationException._({
    required this.problems,
    required this.totalProblemCount,
    required this.message,
  });

  @override
  String toString() => message;
}

/// Metadata & validation summary returned by [ExcelBackupImporter.inspectBytes].
class ExcelBackupInspectResult {
  final int formatVersion;
  final int schemaVersion;
  final String appVersion;
  final DateTime exportedAtUtc;
  final String businessName;
  final String businessCurrency;
  final Map<String, int> actualSheetRowCounts;
  final Map<String, int> infoDeclaredRowCounts;
  final List<String> warnings;
  final bool hasCompletedBusinessProfile;
  final bool hasLogo;
  final _ValidatedWorkbookPayload _payload;

  const ExcelBackupInspectResult._(
    this._payload, {
    required this.formatVersion,
    required this.schemaVersion,
    required this.appVersion,
    required this.exportedAtUtc,
    required this.businessName,
    required this.businessCurrency,
    required this.actualSheetRowCounts,
    required this.infoDeclaredRowCounts,
    required this.warnings,
    required this.hasCompletedBusinessProfile,
    required this.hasLogo,
  });

  int get totalTableRows =>
      _payload.products.length +
      _payload.productBatches.length +
      _payload.parties.length +
      _payload.invoices.length +
      _payload.invoiceItems.length +
      _payload.payments.length +
      _payload.stockMovements.length +
      _payload.quotes.length +
      _payload.quoteItems.length +
      _payload.documentSeries.length;
}

/// Summary returned after an atomic replace-mode Excel restore succeeds.
class ExcelBackupRestoreResult {
  final ExcelBackupInspectResult inspected;
  final File? preRestoreSnapshotFile;
  final DateTime restoredAtUtc;
  final int totalRowsRestored;
  final bool restoredLogo;
  final bool onboardingCompleted;

  const ExcelBackupRestoreResult({
    required this.inspected,
    required this.preRestoreSnapshotFile,
    required this.restoredAtUtc,
    required this.totalRowsRestored,
    required this.restoredLogo,
    required this.onboardingCompleted,
  });
}

/// Validates and atomically restores full-snapshot BillX `.xlsx` backups.
///
/// - Decodes and validates workbooks inside `Isolate.run`.
/// - Tolerates spreadsheet edits and Excel cell re-typing while enforcing
///   schema versions, required columns, UUID uniqueness, and FK integrity.
/// - Restores all 9 Drift tables in ONE SQLite transaction (`Replace` mode),
///   generating fresh local integer/text PKs while preserving stable `uuid`s,
///   recomputing derived invoice/payment/counter states, and never importing
///   PINs, auth flags/tokens, printer pairing, or device-only keys.
class ExcelBackupImporter {
  final Future<AppDatabase> Function() getDatabase;
  final Future<SharedPreferences> Function() getSharedPreferences;
  final Future<Directory> Function() getBackupsDirectory;
  final Future<Directory> Function() getLogosDirectory;
  final Future<void> Function()? rewireAfterRestore;
  final ExcelBackupExporter? snapshotExporter;
  final DateTime Function() clock;
  final bool useIsolate;

  ExcelBackupImporter({
    required this.getDatabase,
    Future<SharedPreferences> Function()? getSharedPreferences,
    Future<Directory> Function()? getBackupsDirectory,
    Future<Directory> Function()? getLogosDirectory,
    this.rewireAfterRestore,
    this.snapshotExporter,
    DateTime Function()? clock,
    this.useIsolate = true,
  })  : getSharedPreferences =
            getSharedPreferences ?? SharedPreferences.getInstance,
        getBackupsDirectory =
            getBackupsDirectory ?? _defaultBackupsDirectory,
        getLogosDirectory = getLogosDirectory ?? _defaultLogosDirectory,
        clock = clock ?? DateTime.now;

  static Future<Directory> _defaultBackupsDirectory() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}${Platform.pathSeparator}backups');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  static Future<Directory> _defaultLogosDirectory() async {
    final support = await getApplicationSupportDirectory();
    final dir = Directory('${support.path}${Platform.pathSeparator}logos');
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Checks whether the `.xlsx` container starts with ZIP magic bytes `"PK"`.
  static bool hasZipMagicHeader(Uint8List bytes) {
    return bytes.length >= 4 && bytes[0] == 0x50 && bytes[1] == 0x4B;
  }

  /// Returns `true` when any Drift table contains rows (including soft-deleted)
  /// or when persisted preferences already hold a business profile or completed
  /// onboarding state.
  Future<bool> hasExistingLocalData() async {
    final db = await getDatabase();
    for (final schema in ExcelBackupSchema.tableSheets) {
      final rows = await db
          .customSelect(
            'SELECT EXISTS(SELECT 1 FROM ${schema.sqlTableName} LIMIT 1) AS has_rows',
          )
          .get();
      if (rows.isNotEmpty) {
        final raw = rows.first.data['has_rows'];
        final hasRows = raw == true || raw == 1 || raw?.toString() == '1';
        if (hasRows) return true;
      }
    }

    final prefs = await getSharedPreferences();
    final prefDs = PreferencesLocalDataSourceImpl(prefs);
    final onboardingPrefs = await prefDs.getPreferences();
    if (onboardingPrefs.isOnboardingCompleted) return true;

    final accountDs = AccountLocalDataSource(
      sharedPreferences: prefs,
      preferencesDataSource: prefDs,
    );
    final profile = await accountDs.getUserProfile();
    return profile.name.trim().isNotEmpty || profile.storeName.trim().isNotEmpty;
  }

  /// Decodes and validates [bytes] inside a background isolate (when [useIsolate]
  /// is `true`).
  Future<ExcelBackupInspectResult> inspectBytes(Uint8List bytes) async {
    const supportedSchema = AppDatabase.currentSchemaVersion;
    final _ValidatedWorkbookPayload payload = useIsolate
        ? await Isolate.run(
            () => _decodeAndValidateInIsolate(bytes, supportedSchema),
          )
        : _decodeAndValidateInIsolate(bytes, supportedSchema);

    return ExcelBackupInspectResult._(
      payload,
      formatVersion: payload.formatVersion,
      schemaVersion: payload.schemaVersion,
      appVersion: payload.appVersion,
      exportedAtUtc: payload.exportedAtUtc,
      businessName: payload.businessName,
      businessCurrency: payload.businessCurrency,
      actualSheetRowCounts: payload.actualSheetRowCounts,
      infoDeclaredRowCounts: payload.infoDeclaredRowCounts,
      warnings: payload.warnings,
      hasCompletedBusinessProfile: payload.business.hasCompletedProfile,
      hasLogo: payload.logoAsset != null,
    );
  }

  /// Validates and atomically restores [bytes] in Replace mode.
  Future<ExcelBackupRestoreResult> restoreBytes(
    Uint8List bytes, {
    bool savePreRestoreSnapshotIfNeeded = true,
  }) async {
    final inspected = await inspectBytes(bytes);
    return restorePrepared(
      inspected,
      savePreRestoreSnapshotIfNeeded: savePreRestoreSnapshotIfNeeded,
    );
  }

  /// Atomically restores an already-inspected workbook in Replace mode.
  Future<ExcelBackupRestoreResult> restorePrepared(
    ExcelBackupInspectResult inspected, {
    bool savePreRestoreSnapshotIfNeeded = true,
  }) async {
    final payload = inspected._payload;
    final db = await getDatabase();
    final prefs = await getSharedPreferences();

    File? preRestoreSnapshotFile;
    if (savePreRestoreSnapshotIfNeeded && await hasExistingLocalData()) {
      preRestoreSnapshotFile = await _savePreRestoreSnapshot();
    }

    // Resolve fresh local IDs from UUIDs BEFORE opening SQLite transaction.
    final productIdByUuid = <String, String>{
      for (final p in payload.products) p.uuid: UuidGenerator.newUuidV4(),
    };
    final productBatchIdByUuid = <String, String>{
      for (final b in payload.productBatches) b.uuid: UuidGenerator.newUuidV4(),
    };
    final partyIdByUuid = <String, String>{
      for (final p in payload.parties) p.uuid: UuidGenerator.newUuidV4(),
    };
    final invoiceIdByUuid = <String, String>{
      for (final inv in payload.invoices) inv.uuid: UuidGenerator.newUuidV4(),
    };
    final quoteIdByUuid = <String, String>{
      for (final q in payload.quotes) q.uuid: UuidGenerator.newUuidV4(),
    };

    // Map (series, financialYear) -> counter row IDs cleanly.
    final seriesCompanions = <DocumentSeriesCompanion>[
      for (final s in payload.recomputedSeries)
        DocumentSeriesCompanion(
          id: drift.Value(UuidGenerator.newUuidV4()),
          uuid: drift.Value(s.uuid),
          series: drift.Value(s.series),
          financialYear: drift.Value(s.financialYear),
          lastNumber: drift.Value(s.lastNumber),
          createdAt: drift.Value(s.createdAt),
          updatedAt: drift.Value(s.updatedAt),
          deletedAt: drift.Value(s.deletedAt),
        ),
    ];

    final productCompanions = <ProductsCompanion>[
      for (final p in payload.products)
        ProductsCompanion(
          id: drift.Value(productIdByUuid[p.uuid]!),
          uuid: drift.Value(p.uuid),
          name: drift.Value(p.name),
          priceMinor: drift.Value(p.priceMinor),
          mrpMinor: drift.Value(p.mrpMinor),
          costPriceMinor: drift.Value(p.costPriceMinor),
          unit: drift.Value(p.unit),
          stockQuantity: drift.Value(p.stockQuantity),
          stockMilli: drift.Value(p.stockMilli),
          category: drift.Value(p.category),
          subCategory: drift.Value(p.subCategory),
          gstRate: drift.Value(p.gstRate),
          itemCode: drift.Value(p.itemCode),
          hsnSac: drift.Value(p.hsnSac),
          isService: drift.Value(p.isService),
          durationMinutes: drift.Value(p.durationMinutes),
          specialist: drift.Value(p.specialist),
          lowStockThreshold: drift.Value(p.lowStockThreshold),
          lowStockThresholdMilli: drift.Value(p.lowStockThresholdMilli),
          maxStockLevel: drift.Value(p.maxStockLevel),
          shelfLocation: drift.Value(p.shelfLocation),
          description: drift.Value(p.description),
          iconEmoji: drift.Value(p.iconEmoji),
          imagePath: drift.Value(p.imagePath),
          archivedAt: drift.Value(p.archivedAt),
          barcode: drift.Value(p.barcode),
          barcodeType: drift.Value(p.barcodeType),
          createdAt: drift.Value(p.createdAt),
          updatedAt: drift.Value(p.updatedAt),
          deletedAt: drift.Value(p.deletedAt),
        ),
    ];

    final productBatchCompanions = <ProductBatchesCompanion>[
      for (final b in payload.productBatches)
        ProductBatchesCompanion(
          id: drift.Value(productBatchIdByUuid[b.uuid]!),
          uuid: drift.Value(b.uuid),
          productId: drift.Value(productIdByUuid[b.productUuid]!),
          batchNumber: drift.Value(b.batchNumber),
          expiryDate: drift.Value(b.expiryDate),
          manufacturedDate: drift.Value(b.manufacturedDate),
          quantityMilli: drift.Value(b.quantityMilli),
          costPriceMinor: drift.Value(b.costPriceMinor),
          notes: drift.Value(b.notes),
          createdAt: drift.Value(b.createdAt),
          updatedAt: drift.Value(b.updatedAt),
          deletedAt: drift.Value(b.deletedAt),
        ),
    ];

    final partyCompanions = <PartiesCompanion>[
      for (final p in payload.parties)
        PartiesCompanion(
          id: drift.Value(partyIdByUuid[p.uuid]!),
          uuid: drift.Value(p.uuid),
          name: drift.Value(p.name),
          businessName: drift.Value(p.businessName),
          phoneNumber: drift.Value(p.phoneNumber),
          balanceMinor: drift.Value(p.balanceMinor),
          businessAddress: drift.Value(p.businessAddress),
          taxId: drift.Value(p.taxId),
          taxIdType: drift.Value(p.taxIdType),
          countryCode: drift.Value(p.countryCode),
          stateCode: drift.Value(p.stateCode),
          email: drift.Value(p.email),
          pinCode: drift.Value(p.pinCode),
          paymentTerms: drift.Value(p.paymentTerms),
          createdAt: drift.Value(p.createdAt),
          updatedAt: drift.Value(p.updatedAt),
          deletedAt: drift.Value(p.deletedAt),
        ),
    ];

    final invoiceCompanions = <InvoicesCompanion>[
      for (final inv in payload.invoices)
        InvoicesCompanion(
          id: drift.Value(invoiceIdByUuid[inv.uuid]!),
          uuid: drift.Value(inv.uuid),
          series: drift.Value(inv.series),
          financialYear: drift.Value(inv.financialYear),
          invoiceNumber: drift.Value(inv.invoiceNumber),
          partyId: drift.Value(
            inv.partyUuid != null ? partyIdByUuid[inv.partyUuid!] : null,
          ),
          clientName: drift.Value(inv.clientName),
          invoiceDate: drift.Value(inv.invoiceDate),
          dueDate: drift.Value(inv.dueDate),
          subtotalMinor: drift.Value(inv.subtotalMinor),
          discountTotalMinor: drift.Value(inv.discountTotalMinor),
          taxTotalMinor: drift.Value(inv.taxTotalMinor),
          totalMinor: drift.Value(inv.totalMinor),
          amountPaidMinor: drift.Value(inv.amountPaidMinor),
          currency: drift.Value(inv.currency),
          paymentMethod: drift.Value(inv.paymentMethod),
          status: drift.Value(inv.status),
          notes: drift.Value(inv.notes),
          businessNameSnapshot: drift.Value(inv.businessNameSnapshot),
          businessTaxIdSnapshot: drift.Value(inv.businessTaxIdSnapshot),
          businessAddressSnapshot: drift.Value(inv.businessAddressSnapshot),
          businessPhoneSnapshot: drift.Value(inv.businessPhoneSnapshot),
          customerNameSnapshot: drift.Value(inv.customerNameSnapshot),
          customerPhoneSnapshot: drift.Value(inv.customerPhoneSnapshot),
          customerAddressSnapshot: drift.Value(inv.customerAddressSnapshot),
          customerTaxIdSnapshot: drift.Value(inv.customerTaxIdSnapshot),
          createdAt: drift.Value(inv.createdAt),
          updatedAt: drift.Value(inv.updatedAt),
          deletedAt: drift.Value(inv.deletedAt),
        ),
    ];

    final invoiceItemCompanions = <InvoiceItemsCompanion>[
      for (final item in payload.invoiceItems)
        InvoiceItemsCompanion(
          id: drift.Value(UuidGenerator.newUuidV4()),
          uuid: drift.Value(item.uuid),
          invoiceId: drift.Value(invoiceIdByUuid[item.invoiceUuid]!),
          productId: drift.Value(
            item.productUuid != null
                ? productIdByUuid[item.productUuid!]
                : null,
          ),
          descriptionSnapshot: drift.Value(item.descriptionSnapshot),
          unitSnapshot: drift.Value(item.unitSnapshot),
          hsnSacSnapshot: drift.Value(item.hsnSacSnapshot),
          quantity: drift.Value(item.quantity),
          quantityMilli: drift.Value(item.quantityMilli),
          isService: drift.Value(item.isService),
          unitPriceMinor: drift.Value(item.unitPriceMinor),
          costPriceMinorSnapshot: drift.Value(item.costPriceMinorSnapshot),
          batchId: drift.Value(
            item.batchUuid != null ? productBatchIdByUuid[item.batchUuid!] : null,
          ),
          discountMinor: drift.Value(item.discountMinor),
          gstRate: drift.Value(item.gstRate),
          taxAmountMinor: drift.Value(item.taxAmountMinor),
          lineTotalMinor: drift.Value(item.lineTotalMinor),
          createdAt: drift.Value(item.createdAt),
          updatedAt: drift.Value(item.updatedAt),
          deletedAt: drift.Value(item.deletedAt),
        ),
    ];

    final paymentCompanions = <PaymentsCompanion>[
      for (final pay in payload.payments)
        PaymentsCompanion(
          id: drift.Value(UuidGenerator.newUuidV4()),
          uuid: drift.Value(pay.uuid),
          invoiceId: drift.Value(invoiceIdByUuid[pay.invoiceUuid]!),
          partyId: drift.Value(
            pay.partyUuid != null ? partyIdByUuid[pay.partyUuid!] : null,
          ),
          amountMinor: drift.Value(pay.amountMinor),
          currency: drift.Value(pay.currency),
          method: drift.Value(pay.method),
          paidAt: drift.Value(pay.paidAt),
          reference: drift.Value(pay.reference),
          notes: drift.Value(pay.notes),
          createdAt: drift.Value(pay.createdAt),
          updatedAt: drift.Value(pay.updatedAt),
          deletedAt: drift.Value(pay.deletedAt),
        ),
    ];

    final stockMovementCompanions = <StockMovementsCompanion>[
      for (final sm in payload.stockMovements)
        StockMovementsCompanion(
          id: drift.Value(UuidGenerator.newUuidV4()),
          uuid: drift.Value(sm.uuid),
          productId: drift.Value(productIdByUuid[sm.productUuid]!),
          invoiceId: drift.Value(
            sm.invoiceUuid != null ? invoiceIdByUuid[sm.invoiceUuid!] : null,
          ),
          delta: drift.Value(sm.delta),
          deltaMilli: drift.Value(sm.deltaMilli),
          reason: drift.Value(sm.reason),
          reasonCode: drift.Value(sm.reasonCode),
          balanceAfter: drift.Value(sm.balanceAfter),
          balanceAfterMilli: drift.Value(sm.balanceAfterMilli),
          batchId: drift.Value(
            sm.batchUuid != null ? productBatchIdByUuid[sm.batchUuid!] : null,
          ),
          unitCostMinor: drift.Value(sm.unitCostMinor),
          createdAt: drift.Value(sm.createdAt),
          updatedAt: drift.Value(sm.updatedAt),
          deletedAt: drift.Value(sm.deletedAt),
        ),
    ];

    final quoteCompanions = <QuotesCompanion>[
      for (final q in payload.quotes)
        QuotesCompanion(
          id: drift.Value(quoteIdByUuid[q.uuid]!),
          uuid: drift.Value(q.uuid),
          series: drift.Value(q.series),
          financialYear: drift.Value(q.financialYear),
          quoteNumber: drift.Value(q.quoteNumber),
          partyId: drift.Value(
            q.partyUuid != null ? partyIdByUuid[q.partyUuid!] : null,
          ),
          clientName: drift.Value(q.clientName),
          quoteDate: drift.Value(q.quoteDate),
          validUntil: drift.Value(q.validUntil),
          subtotalMinor: drift.Value(q.subtotalMinor),
          discountTotalMinor: drift.Value(q.discountTotalMinor),
          taxTotalMinor: drift.Value(q.taxTotalMinor),
          totalMinor: drift.Value(q.totalMinor),
          currency: drift.Value(q.currency),
          status: drift.Value(q.status),
          convertedInvoiceId: drift.Value(
            q.convertedInvoiceUuid != null
                ? invoiceIdByUuid[q.convertedInvoiceUuid!]
                : null,
          ),
          notes: drift.Value(q.notes),
          createdAt: drift.Value(q.createdAt),
          updatedAt: drift.Value(q.updatedAt),
          deletedAt: drift.Value(q.deletedAt),
        ),
    ];

    final quoteItemCompanions = <QuoteItemsCompanion>[
      for (final qi in payload.quoteItems)
        QuoteItemsCompanion(
          id: drift.Value(UuidGenerator.newUuidV4()),
          uuid: drift.Value(qi.uuid),
          quoteId: drift.Value(quoteIdByUuid[qi.quoteUuid]!),
          productId: drift.Value(
            qi.productUuid != null ? productIdByUuid[qi.productUuid!] : null,
          ),
          descriptionSnapshot: drift.Value(qi.descriptionSnapshot),
          unitSnapshot: drift.Value(qi.unitSnapshot),
          quantity: drift.Value(qi.quantity),
          unitPriceMinor: drift.Value(qi.unitPriceMinor),
          gstRate: drift.Value(qi.gstRate),
          lineTotalMinor: drift.Value(qi.lineTotalMinor),
          createdAt: drift.Value(qi.createdAt),
          updatedAt: drift.Value(qi.updatedAt),
          deletedAt: drift.Value(qi.deletedAt),
        ),
    ];

    // Stage logo file BEFORE committing SQLite transaction so disk errors abort cleanly.
    String? stagedLogoPath;
    if (payload.logoAsset != null) {
      final logosDir = await getLogosDirectory();
      if (!await logosDir.exists()) {
        await logosDir.create(recursive: true);
      }
      final ext = payload.logoAsset!.fileExtension;
      final destPath = '${logosDir.path}${Platform.pathSeparator}store_logo$ext';
      final tempFile = File('$destPath.tmp');
      await tempFile.writeAsBytes(payload.logoAsset!.bytes, flush: true);
      await for (final entity in logosDir.list()) {
        if (entity is File &&
            entity.path != tempFile.path &&
            entity.path.split(Platform.pathSeparator).last.startsWith('store_logo.')) {
          await entity.delete();
        }
      }
      await tempFile.rename(destPath);
      stagedLogoPath = destPath;
    } else {
      final logosDir = await getLogosDirectory();
      if (await logosDir.exists()) {
        await for (final entity in logosDir.list()) {
          if (entity is File &&
              entity.path.split(Platform.pathSeparator).last.startsWith('store_logo.')) {
            await entity.delete();
          }
        }
      }
    }

    // All database deletes + inserts run atomically in ONE SQLite transaction.
    await db.transaction(() async {
      await db.clearAllBusinessData();

      await db.batch((b) {
        if (productCompanions.isNotEmpty) {
          b.insertAll(db.products, productCompanions);
        }
        if (productBatchCompanions.isNotEmpty) {
          b.insertAll(db.productBatches, productBatchCompanions);
        }
        if (partyCompanions.isNotEmpty) {
          b.insertAll(db.parties, partyCompanions);
        }
        if (invoiceCompanions.isNotEmpty) {
          b.insertAll(db.invoices, invoiceCompanions);
        }
        if (invoiceItemCompanions.isNotEmpty) {
          b.insertAll(db.invoiceItems, invoiceItemCompanions);
        }
        if (paymentCompanions.isNotEmpty) {
          b.insertAll(db.payments, paymentCompanions);
        }
        if (stockMovementCompanions.isNotEmpty) {
          b.insertAll(db.stockMovements, stockMovementCompanions);
        }
        if (quoteCompanions.isNotEmpty) {
          b.insertAll(db.quotes, quoteCompanions);
        }
        if (quoteItemCompanions.isNotEmpty) {
          b.insertAll(db.quoteItems, quoteItemCompanions);
        }
        if (seriesCompanions.isNotEmpty) {
          b.insertAll(db.documentSeries, seriesCompanions);
        }
      });
    });

    // Apply non-secret business profile & settings after DB commit.
    await _applyRestoredBusinessSettings(
      prefs: prefs,
      business: payload.business,
      restoredLogoPath: stagedLogoPath,
    );

    if (rewireAfterRestore != null) {
      await rewireAfterRestore!();
    }

    return ExcelBackupRestoreResult(
      inspected: inspected,
      preRestoreSnapshotFile: preRestoreSnapshotFile,
      restoredAtUtc: clock().toUtc(),
      totalRowsRestored: inspected.totalTableRows,
      restoredLogo: stagedLogoPath != null,
      onboardingCompleted: payload.business.hasCompletedProfile,
    );
  }

  Future<File> _savePreRestoreSnapshot() async {
    final exporter = snapshotExporter ??
        ExcelBackupExporter(
          getDatabase: getDatabase,
          getSharedPreferences: getSharedPreferences,
          clock: clock,
          useIsolate: useIsolate,
        );
    final exported = await exporter.exportBytes();
    final dir = await getBackupsDirectory();
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    final now = clock();
    final stamp = '${now.year.toString().padLeft(4, '0')}'
        '${now.month.toString().padLeft(2, '0')}'
        '${now.day.toString().padLeft(2, '0')}_'
        '${now.hour.toString().padLeft(2, '0')}'
        '${now.minute.toString().padLeft(2, '0')}'
        '${now.second.toString().padLeft(2, '0')}';
    final file = File(
      '${dir.path}${Platform.pathSeparator}BillX_PreRestore_$stamp.xlsx',
    );
    await file.writeAsBytes(exported.bytes, flush: true);
    return file;
  }

  Future<void> _applyRestoredBusinessSettings({
    required SharedPreferences prefs,
    required _ParsedBusinessSettings business,
    required String? restoredLogoPath,
  }) async {
    final prefDs = PreferencesLocalDataSourceImpl(prefs);
    final accountDs = AccountLocalDataSource(
      sharedPreferences: prefs,
      preferencesDataSource: prefDs,
    );

    final restoredProfile = UserProfileModel(
      id: 'usr_local',
      name: business.profileName,
      storeName: business.storeName,
      initials: business.profileInitials,
      phoneNumber: business.profilePhone,
      email: business.profileEmail,
      gstin: business.profileGstin,
      address: business.profileAddress,
      upiId: business.profileUpiId,
      domain: business.profileDomain,
      role: business.profileRole,
      additionalPhoneNumbers: business.additionalPhones,
    );
    await accountDs.updateUserProfile(restoredProfile);

    final restoredPrefs = business.toOnboardingPreferences(
      restoredLogoPath: restoredLogoPath,
    );
    await prefDs.savePreferences(restoredPrefs);

    final resolvedStep = business.hasCompletedProfile
        ? OnboardingStep.completed
        : (business.onboardingStep ?? OnboardingStep.businessType);
    await prefDs.setOnboardingStep(resolvedStep, allowDowngrade: true);

    await prefDs.saveBankDetails(business.bankDetails);
    await prefDs.saveUpiDetails(business.upiDetails);
    await prefDs.saveAcceptedPayments(business.acceptedPayments);

    // Clear stale active cart/last-sale drafts so UI won't point to dead IDs.
    await prefs.remove('billx_quick_bill_draft_v1');
    await prefs.remove('billx_quick_bill_last_sale_v1');
  }
}

// ============================================================================
// Isolate Decoding & Validation Helpers
// ============================================================================

_ValidatedWorkbookPayload _decodeAndValidateInIsolate(
  Uint8List bytes,
  int maxSchemaVersion,
) {
  if (!ExcelBackupImporter.hasZipMagicHeader(bytes)) {
    throw ExcelBackupValidationException.single(
      sheet: ExcelBackupSchema.infoSheetName,
      reason: 'Selected file is not a valid .xlsx workbook (missing PK signature).',
    );
  }

  final OoxmlParsedWorkbook workbook;
  try {
    workbook = OoxmlWorkbookReader.read(bytes);
  } on FormatException catch (e) {
    throw ExcelBackupValidationException.single(
      sheet: ExcelBackupSchema.infoSheetName,
      reason: 'Invalid or corrupted .xlsx workbook: ${e.message}',
    );
  } catch (e) {
    throw ExcelBackupValidationException.single(
      sheet: ExcelBackupSchema.infoSheetName,
      reason: 'Unable to read .xlsx workbook: $e',
    );
  }

  final collector = _ProblemCollector();

  // 1. Validate Info sheet first; abort early on unsupported format/version or
  // newer database schema versions.
  final infoParsed = _parseInfoSheet(workbook, maxSchemaVersion, collector);
  if (infoParsed == null || collector.hasFatalInfoError) {
    throw collector.buildException();
  }

  // 2. Validate required sheets and parse Business + _Assets.
  final business = _parseBusinessSheet(workbook, collector);
  final logoAsset = _parseAssetsSheet(workbook, collector);
  final businessCurrency =
      TaxRulesCatalog.resolveCurrencyForCountry(business.country);

  // 3. Parse and type-check all Drift table sheets (tolerating v1/v2 workbooks
  // that predate v3 ProductBatches and v3 optional columns).
  final requireV3 = infoParsed.schemaVersion >= 3;
  final products = _parseProductsSheet(
    workbook,
    businessCurrency,
    collector,
    requireV3Columns: requireV3,
  );
  final productBatches = _parseProductBatchesSheet(
    workbook,
    businessCurrency,
    collector,
    requireSheet: requireV3,
  );
  final parties = _parsePartiesSheet(workbook, businessCurrency, collector);
  final invoices = _parseInvoicesSheet(workbook, businessCurrency, collector);
  final invoiceItems = _parseInvoiceItemsSheet(
    workbook,
    invoices: invoices,
    fallbackCurrency: businessCurrency,
    collector: collector,
    requireV3Columns: requireV3,
  );
  final payments = _parsePaymentsSheet(
    workbook,
    invoices: invoices,
    fallbackCurrency: businessCurrency,
    collector: collector,
  );
  final stockMovements = _parseStockMovementsSheet(
    workbook,
    businessCurrency,
    collector,
    requireV3Columns: requireV3,
  );
  final quotes = _parseQuotesSheet(workbook, businessCurrency, collector);
  final quoteItems = _parseQuoteItemsSheet(
    workbook,
    quotes: quotes,
    fallbackCurrency: businessCurrency,
    collector: collector,
  );
  final docSeries = _parseDocumentSeriesSheet(workbook, collector);

  // 4. Verify FK UUID integrity across parsed rows.
  final productUuids = <String>{for (final p in products) p.uuid};
  final productBatchUuids = <String>{for (final b in productBatches) b.uuid};
  final partyUuids = <String>{for (final p in parties) p.uuid};
  final invoiceUuids = <String>{for (final inv in invoices) inv.uuid};
  final quoteUuids = <String>{for (final q in quotes) q.uuid};

  for (final b in productBatches) {
    if (!productUuids.contains(b.productUuid)) {
      collector.add(
        'ProductBatches',
        b.excelRow,
        'Unknown productUuid "${b.productUuid}" (not found in Products).',
      );
    }
  }
  for (final inv in invoices) {
    if (inv.partyUuid != null && !partyUuids.contains(inv.partyUuid)) {
      collector.add(
        'Invoices',
        inv.excelRow,
        'Unknown partyUuid "${inv.partyUuid}" (not found in Parties).',
      );
    }
  }
  for (final item in invoiceItems) {
    if (!invoiceUuids.contains(item.invoiceUuid)) {
      collector.add(
        'InvoiceItems',
        item.excelRow,
        'Unknown invoiceUuid "${item.invoiceUuid}" (not found in Invoices).',
      );
    }
    if (item.productUuid != null && !productUuids.contains(item.productUuid)) {
      collector.add(
        'InvoiceItems',
        item.excelRow,
        'Unknown productUuid "${item.productUuid}" (not found in Products).',
      );
    }
    if (item.batchUuid != null && !productBatchUuids.contains(item.batchUuid)) {
      collector.add(
        'InvoiceItems',
        item.excelRow,
        'Unknown batchUuid "${item.batchUuid}" (not found in ProductBatches).',
      );
    }
  }
  for (final pay in payments) {
    if (!invoiceUuids.contains(pay.invoiceUuid)) {
      collector.add(
        'Payments',
        pay.excelRow,
        'Unknown invoiceUuid "${pay.invoiceUuid}" (not found in Invoices).',
      );
    }
    if (pay.partyUuid != null && !partyUuids.contains(pay.partyUuid)) {
      collector.add(
        'Payments',
        pay.excelRow,
        'Unknown partyUuid "${pay.partyUuid}" (not found in Parties).',
      );
    }
  }
  for (final sm in stockMovements) {
    if (!productUuids.contains(sm.productUuid)) {
      collector.add(
        'StockMovements',
        sm.excelRow,
        'Unknown productUuid "${sm.productUuid}" (not found in Products).',
      );
    }
    if (sm.invoiceUuid != null && !invoiceUuids.contains(sm.invoiceUuid)) {
      collector.add(
        'StockMovements',
        sm.excelRow,
        'Unknown invoiceUuid "${sm.invoiceUuid}" (not found in Invoices).',
      );
    }
    if (sm.batchUuid != null && !productBatchUuids.contains(sm.batchUuid)) {
      collector.add(
        'StockMovements',
        sm.excelRow,
        'Unknown batchUuid "${sm.batchUuid}" (not found in ProductBatches).',
      );
    }
  }
  for (final q in quotes) {
    if (q.partyUuid != null && !partyUuids.contains(q.partyUuid)) {
      collector.add(
        'Quotes',
        q.excelRow,
        'Unknown partyUuid "${q.partyUuid}" (not found in Parties).',
      );
    }
    if (q.convertedInvoiceUuid != null &&
        !invoiceUuids.contains(q.convertedInvoiceUuid)) {
      collector.add(
        'Quotes',
        q.excelRow,
        'Unknown convertedInvoiceUuid "${q.convertedInvoiceUuid}" (not found in Invoices).',
      );
    }
  }
  for (final qi in quoteItems) {
    if (!quoteUuids.contains(qi.quoteUuid)) {
      collector.add(
        'QuoteItems',
        qi.excelRow,
        'Unknown quoteUuid "${qi.quoteUuid}" (not found in Quotes).',
      );
    }
    if (qi.productUuid != null && !productUuids.contains(qi.productUuid)) {
      collector.add(
        'QuoteItems',
        qi.excelRow,
        'Unknown productUuid "${qi.productUuid}" (not found in Products).',
      );
    }
  }

  if (collector.isNotEmpty) {
    throw collector.buildException();
  }

  // 5. Compare actual non-empty row counts against Info sheet (warnings only).
  final actualCounts = <String, int>{
    ExcelBackupSchema.businessSheetName: business.parsedRowCount,
    ExcelBackupSchema.assetsSheetName:
        _countNonEmptyDataRows(workbook[ExcelBackupSchema.assetsSheetName]),
    for (final schema in ExcelBackupSchema.tableSheets)
      if (requireV3 || workbook[schema.sheetName] != null)
        schema.sheetName: _countNonEmptyDataRows(workbook[schema.sheetName]),
  };

  final warnings = <String>[];
  for (final entry in actualCounts.entries) {
    final declared = infoParsed.declaredRowCounts[entry.key];
    if (declared == null) {
      warnings.add(
        'Info sheet does not declare rows.${entry.key} (found ${entry.value} rows).',
      );
    } else if (declared != entry.value) {
      warnings.add(
        'Row count mismatch in ${entry.key}: Info says $declared, found ${entry.value}.',
      );
    }
  }

  // 6. Recompute derived values cleanly before returning.
  final recomputedInvoices = _recomputeDerivedInvoices(
    invoices: invoices,
    payments: payments,
  );
  final recomputedSeries = _recomputeDocumentSeries(
    importedSeries: docSeries,
    invoices: recomputedInvoices,
    quotes: quotes,
    products: products,
    code128Prefix: business.barcodeCode128Prefix,
    fallbackNowUtc: infoParsed.exportedAtUtc,
  );

  return _ValidatedWorkbookPayload(
    formatVersion: infoParsed.formatVersion,
    schemaVersion: infoParsed.schemaVersion,
    appVersion: infoParsed.appVersion,
    exportedAtUtc: infoParsed.exportedAtUtc,
    businessName: infoParsed.businessName,
    businessCurrency: businessCurrency,
    actualSheetRowCounts: actualCounts,
    infoDeclaredRowCounts: infoParsed.declaredRowCounts,
    warnings: warnings,
    business: business,
    logoAsset: logoAsset,
    products: products,
    productBatches: productBatches,
    parties: parties,
    invoices: recomputedInvoices,
    invoiceItems: invoiceItems,
    payments: payments,
    stockMovements: stockMovements,
    quotes: quotes,
    quoteItems: quoteItems,
    recomputedSeries: recomputedSeries,
  );
}

class _ProblemCollector {
  static const int _maxStored = 50;
  final List<ExcelBackupProblem> _items = [];
  int totalCount = 0;
  bool hasFatalInfoError = false;

  bool get isNotEmpty => totalCount > 0;

  void add(
    String sheet,
    int? row,
    String reason, {
    bool fatalInfo = false,
  }) {
    totalCount += 1;
    if (fatalInfo) hasFatalInfoError = true;
    if (_items.length < _maxStored) {
      _items.add(ExcelBackupProblem(sheet: sheet, row: row, reason: reason));
    }
  }

  ExcelBackupValidationException buildException() {
    return ExcelBackupValidationException.fromProblems(
      _items,
      totalProblemCount: totalCount,
    );
  }
}

int _countNonEmptyDataRows(OoxmlParsedSheet? sheet) {
  if (sheet == null || sheet.rows.length <= 1) return 0;
  var count = 0;
  for (var i = 1; i < sheet.rows.length; i++) {
    if (!_isRowBlank(sheet.rows[i])) {
      count += 1;
    }
  }
  return count;
}

bool _isRowBlank(List<Object?> row) {
  for (final cell in row) {
    if (cell != null && cell.toString().trim().isNotEmpty) {
      return false;
    }
  }
  return true;
}

Map<String, int>? _requireHeaderIndices({
  required OoxmlParsedWorkbook workbook,
  required String sheetName,
  required List<String> requiredHeaders,
  required _ProblemCollector collector,
  bool fatalInfo = false,
}) {
  final sheet = workbook[sheetName];
  if (sheet == null) {
    collector.add(
      sheetName,
      null,
      'Missing required worksheet "$sheetName".',
      fatalInfo: fatalInfo,
    );
    return null;
  }
  if (sheet.rows.isEmpty) {
    collector.add(
      sheetName,
      1,
      'Worksheet "$sheetName" has no header row.',
      fatalInfo: fatalInfo,
    );
    return null;
  }

  final headerRow = sheet.rows.first;
  final indices = <String, int>{};
  for (var col = 0; col < headerRow.length; col++) {
    final name = headerRow[col]?.toString().trim() ?? '';
    if (name.isNotEmpty && !indices.containsKey(name)) {
      indices[name] = col;
    }
  }

  var missingAny = false;
  for (final requiredHeader in requiredHeaders) {
    if (!indices.containsKey(requiredHeader)) {
      collector.add(
        sheetName,
        1,
        'Missing required header column "$requiredHeader".',
        fatalInfo: fatalInfo,
      );
      missingAny = true;
    }
  }
  return missingAny ? null : indices;
}

Object? _cellAt(List<Object?> row, Map<String, int> cols, String name) {
  final idx = cols[name];
  if (idx == null || idx < 0 || idx >= row.length) return null;
  return row[idx];
}

String? _readOptionalText(
  List<Object?> row,
  Map<String, int> cols,
  String name, {
  bool preserveEdgeWhitespace = false,
}) {
  final raw = _cellAt(row, cols, name);
  if (raw == null) return null;
  if (raw is int) return raw.toString();
  if (raw is double) {
    if (!raw.isFinite) return raw.toString();
    if (raw == raw.roundToDouble()) return raw.toInt().toString();
    return raw.toString();
  }
  if (raw is bool) return raw ? 'true' : 'false';
  final str = preserveEdgeWhitespace ? raw.toString() : raw.toString().trim();
  return str.isEmpty ? null : str;
}

String? _readRequiredText(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final val = _readOptionalText(row, cols, name);
  if (val == null || val.isEmpty) {
    collector.add(sheetName, excelRow, 'Missing required $name.');
    return null;
  }
  return val;
}

int? _readRequiredInt(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final raw = _cellAt(row, cols, name);
  if (raw == null || raw.toString().trim().isEmpty) {
    collector.add(sheetName, excelRow, 'Missing required integer $name.');
    return null;
  }
  final parsed = _tryParseInt(raw);
  if (parsed == null) {
    collector.add(sheetName, excelRow, 'Invalid integer in $name: "$raw".');
  }
  return parsed;
}

int? _readOptionalInt(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final raw = _cellAt(row, cols, name);
  if (raw == null || raw.toString().trim().isEmpty) return null;
  final parsed = _tryParseInt(raw);
  if (parsed == null) {
    collector.add(sheetName, excelRow, 'Invalid integer in $name: "$raw".');
  }
  return parsed;
}

double? _readRequiredDecimal(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final raw = _cellAt(row, cols, name);
  if (raw == null || raw.toString().trim().isEmpty) {
    collector.add(sheetName, excelRow, 'Missing required number $name.');
    return null;
  }
  final parsed = _tryParseDouble(raw);
  if (parsed == null) {
    collector.add(sheetName, excelRow, 'Invalid number in $name: "$raw".');
  }
  return parsed;
}

bool? _readRequiredBool(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final raw = _cellAt(row, cols, name);
  if (raw == null || raw.toString().trim().isEmpty) {
    collector.add(sheetName, excelRow, 'Missing required boolean $name.');
    return null;
  }
  final parsed = _tryParseBool(raw);
  if (parsed == null) {
    collector.add(sheetName, excelRow, 'Invalid boolean in $name: "$raw".');
  }
  return parsed;
}

int? _readRequiredMoney(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String currency,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final raw = _cellAt(row, cols, name);
  if (raw == null || raw.toString().trim().isEmpty) {
    collector.add(sheetName, excelRow, 'Missing required amount $name.');
    return null;
  }
  try {
    return ExcelMoneyCodec.toMinor(raw, currency: currency);
  } on FormatException catch (e) {
    collector.add(sheetName, excelRow, 'Invalid amount in $name: ${e.message}');
    return null;
  }
}

int? _readOptionalMoney(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String currency,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final raw = _cellAt(row, cols, name);
  if (raw == null || raw.toString().trim().isEmpty) return null;
  try {
    return ExcelMoneyCodec.toMinor(raw, currency: currency);
  } on FormatException catch (e) {
    collector.add(sheetName, excelRow, 'Invalid amount in $name: ${e.message}');
    return null;
  }
}

DateTime? _readRequiredExcelDate(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final raw = _cellAt(row, cols, name);
  if (raw == null || raw.toString().trim().isEmpty) {
    collector.add(sheetName, excelRow, 'Missing required date $name.');
    return null;
  }
  try {
    return ExcelDateCodec.fromExcelDateCell(raw);
  } on FormatException catch (e) {
    collector.add(sheetName, excelRow, 'Invalid date in $name: ${e.message}');
    return null;
  }
}

DateTime? _readOptionalExcelDate(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final raw = _cellAt(row, cols, name);
  if (raw == null || raw.toString().trim().isEmpty) return null;
  try {
    return ExcelDateCodec.fromExcelDateCell(raw);
  } on FormatException catch (e) {
    collector.add(sheetName, excelRow, 'Invalid date in $name: ${e.message}');
    return null;
  }
}

DateTime? _readRequiredTimestamp(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final raw = _cellAt(row, cols, name);
  if (raw == null || raw.toString().trim().isEmpty) {
    collector.add(sheetName, excelRow, 'Missing required timestamp $name.');
    return null;
  }
  try {
    return ExcelDateCodec.fromTimestampCell(raw);
  } on FormatException catch (e) {
    collector.add(
      sheetName,
      excelRow,
      'Invalid timestamp in $name: ${e.message}',
    );
    return null;
  }
}

DateTime? _readOptionalTimestamp(
  List<Object?> row,
  Map<String, int> cols,
  String name,
  String sheetName,
  int excelRow,
  _ProblemCollector collector,
) {
  final raw = _cellAt(row, cols, name);
  if (raw == null || raw.toString().trim().isEmpty) return null;
  try {
    return ExcelDateCodec.fromTimestampCell(raw);
  } on FormatException catch (e) {
    collector.add(
      sheetName,
      excelRow,
      'Invalid timestamp in $name: ${e.message}',
    );
    return null;
  }
}

int? _tryParseInt(Object? raw) {
  if (raw is int) return raw;
  if (raw is double) {
    if (!raw.isFinite || raw != raw.roundToDouble()) return null;
    return raw.toInt();
  }
  final text = raw?.toString().trim() ?? '';
  if (text.isEmpty) return null;
  final i = int.tryParse(text);
  if (i != null) return i;
  final d = double.tryParse(text);
  if (d != null && d.isFinite && d == d.roundToDouble()) {
    return d.toInt();
  }
  return null;
}

double? _tryParseDouble(Object? raw) {
  if (raw is num) {
    final d = raw.toDouble();
    return d.isFinite ? d : null;
  }
  final text = raw?.toString().trim() ?? '';
  if (text.isEmpty) return null;
  final d = double.tryParse(text);
  return (d != null && d.isFinite) ? d : null;
}

bool? _tryParseBool(Object? raw) {
  if (raw is bool) return raw;
  if (raw is num) {
    if (raw == 1) return true;
    if (raw == 0) return false;
    return null;
  }
  final lower = raw?.toString().trim().toLowerCase() ?? '';
  if (lower == 'true' || lower == '1' || lower == 'yes') return true;
  if (lower == 'false' || lower == '0' || lower == 'no') return false;
  return null;
}

class _ParsedInfo {
  final int formatVersion;
  final int schemaVersion;
  final String appVersion;
  final DateTime exportedAtUtc;
  final String businessName;
  final Map<String, int> declaredRowCounts;

  const _ParsedInfo({
    required this.formatVersion,
    required this.schemaVersion,
    required this.appVersion,
    required this.exportedAtUtc,
    required this.businessName,
    required this.declaredRowCounts,
  });
}

_ParsedInfo? _parseInfoSheet(
  OoxmlParsedWorkbook workbook,
  int maxSchemaVersion,
  _ProblemCollector collector,
) {
  const sheetName = ExcelBackupSchema.infoSheetName;
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: sheetName,
    requiredHeaders: ExcelBackupSchema.infoHeaders,
    collector: collector,
    fatalInfo: true,
  );
  if (cols == null) return null;

  final sheet = workbook[sheetName]!;
  final map = <String, Object?>{};
  final keyRowByKey = <String, int>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final key = _readOptionalText(row, cols, 'key');
    if (key == null) continue;
    map[key] = _cellAt(row, cols, 'value');
    keyRowByKey[key] = i + 1;
  }

  final format = map['format']?.toString().trim() ?? '';
  if (format != ExcelBackupSchema.formatId) {
    collector.add(
      sheetName,
      keyRowByKey['format'],
      'Unsupported backup format "$format" (expected "${ExcelBackupSchema.formatId}").',
      fatalInfo: true,
    );
  }

  final formatVersionRaw = map['formatVersion'];
  final formatVersion = _tryParseInt(formatVersionRaw);
  if (formatVersion == null) {
    collector.add(
      sheetName,
      keyRowByKey['formatVersion'],
      'Missing or invalid Info.formatVersion ("$formatVersionRaw").',
      fatalInfo: true,
    );
  } else if (formatVersion != ExcelBackupSchema.formatVersion) {
    collector.add(
      sheetName,
      keyRowByKey['formatVersion'],
      'Unsupported backup format version v$formatVersion (supported: v${ExcelBackupSchema.formatVersion}).',
      fatalInfo: true,
    );
  }

  final schemaVersionRaw = map['schemaVersion'];
  final schemaVersion = _tryParseInt(schemaVersionRaw);
  if (schemaVersion == null || schemaVersion < 1) {
    collector.add(
      sheetName,
      keyRowByKey['schemaVersion'],
      'Missing or invalid Info.schemaVersion ("$schemaVersionRaw").',
      fatalInfo: true,
    );
  } else if (schemaVersion > maxSchemaVersion) {
    collector.add(
      sheetName,
      keyRowByKey['schemaVersion'],
      'This backup uses schema v$schemaVersion, which requires a newer version of BillX (this version supports up to schema v$maxSchemaVersion).',
      fatalInfo: true,
    );
  }

  DateTime exportedAtUtc = DateTime.fromMillisecondsSinceEpoch(0, isUtc: true);
  final exportedAtRaw = map['exportedAt'];
  if (exportedAtRaw == null || exportedAtRaw.toString().trim().isEmpty) {
    collector.add(
      sheetName,
      keyRowByKey['exportedAt'],
      'Missing required Info.exportedAt timestamp.',
    );
  } else {
    try {
      exportedAtUtc = ExcelDateCodec.fromTimestampCell(exportedAtRaw);
    } on FormatException catch (e) {
      collector.add(
        sheetName,
        keyRowByKey['exportedAt'],
        'Invalid Info.exportedAt timestamp: ${e.message}',
      );
    }
  }

  final appVersion = map['appVersion']?.toString().trim() ?? '';
  final businessName = map['businessName']?.toString().trim() ?? 'Store';

  final declaredRowCounts = <String, int>{};
  for (final entry in map.entries) {
    if (!entry.key.startsWith('rows.')) continue;
    final targetSheet = entry.key.substring('rows.'.length);
    final parsedCount = _tryParseInt(entry.value);
    if (parsedCount == null || parsedCount < 0) {
      collector.add(
        sheetName,
        keyRowByKey[entry.key],
        'Invalid row count in Info.${entry.key}: "${entry.value}".',
      );
    } else {
      declaredRowCounts[targetSheet] = parsedCount;
    }
  }

  if (collector.hasFatalInfoError) return null;

  return _ParsedInfo(
    formatVersion: formatVersion!,
    schemaVersion: schemaVersion!,
    appVersion: appVersion,
    exportedAtUtc: exportedAtUtc,
    businessName: businessName,
    declaredRowCounts: declaredRowCounts,
  );
}

bool _isForbiddenBusinessKey(String key) {
  if (ExcelBackupSchema.forbiddenSecretOrDeviceKeys.contains(key)) {
    return true;
  }
  final lower = key.toLowerCase();
  if (lower.startsWith('billx_pin') ||
      lower.startsWith('billx_is_authenticated') ||
      lower.startsWith('billx_last_auth') ||
      lower.contains('thermal_printer') ||
      lower.contains('printermac') ||
      lower.contains('printername')) {
    return true;
  }
  return ExcelBackupSchema.forbiddenSecretOrDeviceKeys.any(
    (forbidden) => forbidden.toLowerCase() == lower,
  );
}

_ParsedBusinessSettings _parseBusinessSheet(
  OoxmlParsedWorkbook workbook,
  _ProblemCollector collector,
) {
  const sheetName = ExcelBackupSchema.businessSheetName;
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: sheetName,
    requiredHeaders: ExcelBackupSchema.businessHeaders,
    collector: collector,
  );
  if (cols == null) return _ParsedBusinessSettings.empty();

  final sheet = workbook[sheetName]!;
  final values = <String, Object?>{};
  var nonEmptyRows = 0;

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    nonEmptyRows += 1;
    final excelRow = i + 1;
    final key = _readOptionalText(row, cols, 'key');
    if (key == null || key.isEmpty) {
      collector.add(sheetName, excelRow, 'Missing Business key.');
      continue;
    }
    if (_isForbiddenBusinessKey(key)) {
      continue;
    }
    values[key] = _cellAt(row, cols, 'value');
  }

  String textOf(String key, [String fallback = '']) {
    final raw = values[key];
    if (raw == null) return fallback;
    if (raw is int) return raw.toString();
    if (raw is double) {
      if (!raw.isFinite) return fallback;
      return raw == raw.roundToDouble() ? raw.toInt().toString() : raw.toString();
    }
    if (raw is bool) return raw ? 'true' : 'false';
    return raw.toString();
  }

  bool boolOf(String key, bool fallback) {
    final raw = values[key];
    if (raw == null) return fallback;
    return _tryParseBool(raw) ?? fallback;
  }

  int intOf(String key, int fallback) {
    final raw = values[key];
    if (raw == null) return fallback;
    return _tryParseInt(raw) ?? fallback;
  }

  double? nullableDoubleOf(String key) {
    final raw = values[key];
    if (raw == null || raw.toString().trim().isEmpty) return null;
    return _tryParseDouble(raw);
  }

  const defaults = OnboardingPreferences();
  const barcodeDefaults = BarcodeSettings();

  final profileName = textOf('profile.name');
  final storeName = textOf('profile.storeName');
  var profileInitials = textOf('profile.initials');
  if (profileInitials.trim().isEmpty && profileName.trim().isNotEmpty) {
    profileInitials = UserProfile.computeInitials(profileName);
  }

  List<String> additionalPhones = const [];
  final rawPhonesJson = values['profile.additionalPhoneNumbersJson']?.toString();
  if (rawPhonesJson != null && rawPhonesJson.trim().isNotEmpty) {
    try {
      final decoded = jsonDecode(rawPhonesJson);
      if (decoded is List) {
        additionalPhones = decoded
            .map((e) => e.toString().trim())
            .where((e) => e.isNotEmpty)
            .toList(growable: false);
      }
    } catch (_) {
      // Ignore malformed optional additional phones list.
    }
  }

  final businessTypeName = textOf('business.type');
  final businessType = BusinessType.values.firstWhere(
    (b) => b.name == businessTypeName,
    orElse: () => defaults.businessType,
  );

  final billingTypeName = textOf('printing.billingType');
  final billingType = BillingType.values.firstWhere(
    (b) => b.name == billingTypeName,
    orElse: () => defaults.billingType,
  );

  final rawBarcodeType = textOf('barcode.defaultType');
  final barcodeType = BarcodeType.values.firstWhere(
    (t) => t.storageKey == rawBarcodeType || t.name == rawBarcodeType,
    orElse: () => barcodeDefaults.defaultType,
  );

  final rawLabelSize = textOf('barcode.labelSize');
  final barcodeLabelSize = BarcodeLabelSize.values.firstWhere(
    (s) => s.name == rawLabelSize,
    orElse: () => barcodeDefaults.labelSize,
  );

  final bankDetails = <String, String>{};
  final upiDetails = <String, dynamic>{};
  final acceptedPayments = <String, bool>{};

  for (final entry in values.entries) {
    if (entry.key.startsWith('bank.')) {
      final k = entry.key.substring('bank.'.length);
      final v = textOf(entry.key);
      if (k.isNotEmpty) bankDetails[k] = v;
    } else if (entry.key.startsWith('upi.')) {
      final k = entry.key.substring('upi.'.length);
      if (k.isNotEmpty) {
        final rawVal = entry.value;
        final asBool = _tryParseBool(rawVal);
        if (rawVal is bool || k == 'showOnInvoices' && asBool != null) {
          upiDetails[k] = asBool ?? false;
        } else {
          upiDetails[k] = rawVal?.toString() ?? '';
        }
      }
    } else if (entry.key.startsWith('payments.')) {
      final k = entry.key.substring('payments.'.length);
      if (k.isNotEmpty) {
        acceptedPayments[k] = _tryParseBool(entry.value) ?? false;
      }
    }
  }

  final rawOnboardingDone = boolOf('onboarding.isCompleted', false);
  final rawOnboardingStep = OnboardingStep.tryParse(textOf('onboarding.step'));
  final hasCompletedProfile = rawOnboardingDone ||
      rawOnboardingStep == OnboardingStep.completed ||
      (profileName.trim().isNotEmpty && storeName.trim().isNotEmpty);

  final resolvedBusinessCategory =
      textOf('business.category', defaults.businessCategory);
  final defaultCaps = InventoryCapabilities.minimalFor(
    businessType: businessType,
    category: resolvedBusinessCategory,
  );
  final inventoryCapabilitiesCustomized = boolOf('inventory.customized', false);
  final inventoryCapabilities = InventoryCapabilities(
    trackInventory:
        boolOf('inventory.trackInventory', defaultCaps.trackInventory),
    trackCostAndMargin:
        boolOf('inventory.trackCostAndMargin', defaultCaps.trackCostAndMargin),
    trackExpiryAndBatches: boolOf(
      'inventory.trackExpiryAndBatches',
      defaultCaps.trackExpiryAndBatches,
    ),
    allowFractionalQuantities: boolOf(
      'inventory.allowFractionalQuantities',
      defaultCaps.allowFractionalQuantities,
    ),
    structuredShrinkageReasons: boolOf(
      'inventory.structuredShrinkageReasons',
      defaultCaps.structuredShrinkageReasons,
    ),
    enableCycleCountAndShelfLocation: boolOf(
      'inventory.enableCycleCountAndShelfLocation',
      defaultCaps.enableCycleCountAndShelfLocation,
    ),
    expiryAlertDays:
        intOf('inventory.expiryAlertDays', defaultCaps.expiryAlertDays),
  );

  return _ParsedBusinessSettings(
    parsedRowCount: nonEmptyRows,
    profileName: profileName,
    storeName: storeName,
    profileInitials: profileInitials,
    profilePhone: textOf('profile.phoneNumber'),
    profileEmail: textOf('profile.email'),
    profileGstin: textOf('profile.gstin'),
    profileAddress: textOf('profile.address'),
    profileUpiId: textOf('profile.upiId'),
    profileDomain: textOf('profile.domain'),
    profileRole: textOf('profile.role', 'Business Owner'),
    additionalPhones: additionalPhones,
    businessType: businessType,
    businessCategory: resolvedBusinessCategory,
    isCustomCategory:
        boolOf('business.isCustomCategory', defaults.isCustomCategory),
    language: textOf('business.language', defaults.language),
    hasCompletedProfile: hasCompletedProfile,
    onboardingStep: rawOnboardingStep,
    hasSeenFormatSetupPopup: boolOf(
      'onboarding.hasSeenFormatSetupPopup',
      defaults.hasSeenFormatSetupPopup,
    ),
    country: textOf('tax.country', defaults.country),
    state: textOf('tax.state', defaults.state),
    city: textOf('tax.city', defaults.city),
    taxRegistration: textOf('tax.registration', defaults.taxRegistration),
    taxId: textOf('tax.id', defaults.taxId),
    taxPricingMode: textOf('tax.pricingMode', defaults.taxPricingMode),
    customTaxRate: nullableDoubleOf('tax.customRate'),
    invoiceLayout: textOf('invoice.layout', defaults.invoiceLayout),
    printPhoneOnInvoice:
        boolOf('invoice.printPhone', defaults.printPhoneOnInvoice),
    printEmailOnInvoice:
        boolOf('invoice.printEmail', defaults.printEmailOnInvoice),
    printAddressOnInvoice:
        boolOf('invoice.printAddress', defaults.printAddressOnInvoice),
    billingType: billingType,
    paperSize: textOf('printing.paperSize', defaults.paperSize),
    printerInterface: textOf('printing.interface', defaults.printerInterface),
    printGstBreakdown:
        boolOf('printing.printGstBreakdown', defaults.printGstBreakdown),
    printQrCode: boolOf('printing.printQrCode', defaults.printQrCode),
    receiptFooter: textOf('printing.receiptFooter', defaults.receiptFooter),
    printCopies: intOf('printing.printCopies', defaults.printCopies).clamp(1, 5),
    thermalLayout: textOf('printing.thermalLayout', defaults.thermalLayout),
    logoShowOnInvoice: boolOf('logo.showOnInvoice', defaults.logoShowOnInvoice),
    logoShowOnThermal: boolOf('logo.showOnThermal', defaults.logoShowOnThermal),
    barcodeEnabled: boolOf('barcode.enabled', barcodeDefaults.enabled),
    barcodeDefaultType: barcodeType,
    barcodeAutoGenerateOnNewProduct: boolOf(
      'barcode.autoGenerateOnNewProduct',
      barcodeDefaults.autoGenerateOnNewProduct,
    ),
    barcodeCode128Prefix: BarcodeSettings.sanitizePrefix(
      textOf('barcode.code128Prefix', barcodeDefaults.code128Prefix),
    ),
    barcodeLabelSize: barcodeLabelSize,
    barcodeCustomWidthMm: nullableDoubleOf('barcode.customWidthMm') ??
        barcodeDefaults.customWidthMm,
    barcodeCustomHeightMm: nullableDoubleOf('barcode.customHeightMm') ??
        barcodeDefaults.customHeightMm,
    barcodeShowName: boolOf('barcode.showName', barcodeDefaults.showName),
    barcodeShowPrice: boolOf('barcode.showPrice', barcodeDefaults.showPrice),
    barcodeShowCodeText:
        boolOf('barcode.showCodeText', barcodeDefaults.showCodeText),
    barcodeShowBusinessName: boolOf(
      'barcode.showBusinessName',
      barcodeDefaults.showBusinessName,
    ),
    barcodeDefaultCopies:
        intOf('barcode.defaultCopies', barcodeDefaults.defaultCopies)
            .clamp(1, 99),
    lowStockAlertsEnabled: boolOf(
      'notifications.lowStockAlerts',
      defaults.lowStockAlertsEnabled,
    ),
    expiryAlertsEnabled: boolOf(
      'notifications.expiryAlerts',
      defaults.expiryAlertsEnabled,
    ),
    inventoryCapabilities: inventoryCapabilities,
    inventoryCapabilitiesCustomized: inventoryCapabilitiesCustomized,
    bankDetails: bankDetails,
    upiDetails: upiDetails,
    acceptedPayments: acceptedPayments,
  );
}

_DecodedLogoAsset? _parseAssetsSheet(
  OoxmlParsedWorkbook workbook,
  _ProblemCollector collector,
) {
  const sheetName = ExcelBackupSchema.assetsSheetName;
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: sheetName,
    requiredHeaders: ExcelBackupSchema.assetsHeaders,
    collector: collector,
  );
  if (cols == null) return null;

  final sheet = workbook[sheetName]!;
  final logoChunks = <int, String>{};
  int? expectedTotal;
  String? mimeType;
  int? firstLogoRow;

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;
    final assetKey = _readRequiredText(
      row,
      cols,
      'assetKey',
      sheetName,
      excelRow,
      collector,
    );
    if (assetKey != 'logo') continue;
    firstLogoRow ??= excelRow;

    final rowMime = _readOptionalText(row, cols, 'mimeType');
    mimeType ??= rowMime;

    final chunkIdx = _readRequiredInt(
      row,
      cols,
      'chunkIndex',
      sheetName,
      excelRow,
      collector,
    );
    final total = _readRequiredInt(
      row,
      cols,
      'totalChunks',
      sheetName,
      excelRow,
      collector,
    );
    final data = _readRequiredText(
      row,
      cols,
      'data',
      sheetName,
      excelRow,
      collector,
    );

    if (chunkIdx == null || total == null || data == null) continue;
    if (total < 1 || chunkIdx < 0 || chunkIdx >= total) {
      collector.add(
        sheetName,
        excelRow,
        'Invalid chunkIndex=$chunkIdx for totalChunks=$total.',
      );
      continue;
    }
    if (expectedTotal != null && expectedTotal != total) {
      collector.add(
        sheetName,
        excelRow,
        'Inconsistent totalChunks=$total (expected $expectedTotal).',
      );
      continue;
    }
    expectedTotal ??= total;

    if (logoChunks.containsKey(chunkIdx)) {
      collector.add(sheetName, excelRow, 'Duplicate logo chunkIndex=$chunkIdx.');
      continue;
    }
    logoChunks[chunkIdx] = data;
  }

  if (logoChunks.isEmpty) return null;
  if (expectedTotal == null || logoChunks.length != expectedTotal) {
    collector.add(
      sheetName,
      firstLogoRow,
      'Incomplete logo chunks: expected $expectedTotal, found ${logoChunks.length}.',
    );
    return null;
  }

  final ordered = <String>[];
  for (var idx = 0; idx < expectedTotal; idx++) {
    final chunk = logoChunks[idx];
    if (chunk == null) {
      collector.add(
        sheetName,
        firstLogoRow,
        'Missing logo chunkIndex=$idx.',
      );
      return null;
    }
    ordered.add(chunk);
  }

  try {
    final decodedBytes = LogoAssetCodec.decodeChunkedBase64(ordered);
    return _DecodedLogoAsset(
      bytes: decodedBytes,
      mimeType: mimeType ?? 'image/png',
    );
  } on FormatException catch (e) {
    collector.add(
      sheetName,
      firstLogoRow,
      'Invalid base64 logo data: ${e.message}',
    );
    return null;
  }
}

List<_ParsedProductRow> _parseProductsSheet(
  OoxmlParsedWorkbook workbook,
  String businessCurrency,
  _ProblemCollector collector, {
  bool requireV3Columns = true,
}) {
  final schema = ExcelBackupSchema.schemaForSheet('Products')!;
  const v3Headers = {
    'costPrice',
    'stockMilli',
    'lowStockThresholdMilli',
    'maxStockLevel',
    'shelfLocation',
  };
  final requiredHeaders = requireV3Columns
      ? schema.headerNames
      : schema.headerNames
          .where((h) => !v3Headers.contains(h))
          .toList(growable: false);
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: schema.sheetName,
    requiredHeaders: requiredHeaders,
    collector: collector,
  );
  if (cols == null) return const [];

  final sheet = workbook[schema.sheetName]!;
  final result = <_ParsedProductRow>[];
  final seenUuids = <String>{};
  final seenActiveBarcodes = <String>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;

    final uuid = _readRequiredText(
      row,
      cols,
      'uuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (uuid != null && !seenUuids.add(uuid)) {
      collector.add(schema.sheetName, excelRow, 'Duplicate uuid "$uuid".');
    }

    final name = _readRequiredText(
      row,
      cols,
      'name',
      schema.sheetName,
      excelRow,
      collector,
    );
    final priceMinor = _readRequiredMoney(
      row,
      cols,
      'price',
      businessCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final mrpMinor = _readOptionalMoney(
      row,
      cols,
      'mrp',
      businessCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final costPriceMinor = _readOptionalMoney(
      row,
      cols,
      'costPrice',
      businessCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final unit = _readRequiredText(
      row,
      cols,
      'unit',
      schema.sheetName,
      excelRow,
      collector,
    );
    final stockQuantity = _readRequiredInt(
      row,
      cols,
      'stockQuantity',
      schema.sheetName,
      excelRow,
      collector,
    );
    final stockMilli = _readOptionalInt(
      row,
      cols,
      'stockMilli',
      schema.sheetName,
      excelRow,
      collector,
    );
    final category = _readRequiredText(
      row,
      cols,
      'category',
      schema.sheetName,
      excelRow,
      collector,
    );
    final subCategory = _readOptionalText(row, cols, 'subCategory');
    final gstRate = _readRequiredDecimal(
      row,
      cols,
      'gstRate',
      schema.sheetName,
      excelRow,
      collector,
    );
    final itemCode = _readOptionalText(row, cols, 'itemCode');
    final hsnSac = _readOptionalText(row, cols, 'hsnSac');
    final isService = _readRequiredBool(
      row,
      cols,
      'isService',
      schema.sheetName,
      excelRow,
      collector,
    );
    final durationMinutes = _readOptionalInt(
      row,
      cols,
      'durationMinutes',
      schema.sheetName,
      excelRow,
      collector,
    );
    final specialist = _readOptionalText(row, cols, 'specialist');
    final lowStockThreshold = _readRequiredInt(
      row,
      cols,
      'lowStockThreshold',
      schema.sheetName,
      excelRow,
      collector,
    );
    final lowStockThresholdMilli = _readOptionalInt(
      row,
      cols,
      'lowStockThresholdMilli',
      schema.sheetName,
      excelRow,
      collector,
    );
    final maxStockLevel = _readOptionalInt(
      row,
      cols,
      'maxStockLevel',
      schema.sheetName,
      excelRow,
      collector,
    );
    final shelfLocation = _readOptionalText(row, cols, 'shelfLocation');
    final description = _readOptionalText(row, cols, 'description');
    final iconEmoji = _readOptionalText(row, cols, 'iconEmoji');
    final imagePath = _readOptionalText(row, cols, 'imagePath');
    final archivedAt = _readOptionalTimestamp(
      row,
      cols,
      'archivedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final barcode = _readOptionalText(row, cols, 'barcode');
    final barcodeType = _readOptionalText(row, cols, 'barcodeType');
    final createdAt = _readRequiredTimestamp(
      row,
      cols,
      'createdAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final updatedAt = _readRequiredTimestamp(
      row,
      cols,
      'updatedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deletedAt = _readOptionalTimestamp(
      row,
      cols,
      'deletedAt',
      schema.sheetName,
      excelRow,
      collector,
    );

    if (barcode != null && archivedAt == null && deletedAt == null) {
      if (!seenActiveBarcodes.add(barcode)) {
        collector.add(
          schema.sheetName,
          excelRow,
          'Duplicate active barcode "$barcode" in Products.',
        );
      }
    }

    if (uuid == null ||
        name == null ||
        priceMinor == null ||
        unit == null ||
        stockQuantity == null ||
        category == null ||
        gstRate == null ||
        isService == null ||
        lowStockThreshold == null ||
        createdAt == null ||
        updatedAt == null) {
      continue;
    }

    result.add(
      _ParsedProductRow(
        uuid: uuid,
        name: name,
        priceMinor: priceMinor,
        mrpMinor: mrpMinor,
        costPriceMinor: costPriceMinor,
        unit: unit,
        stockQuantity: stockQuantity,
        stockMilli: stockMilli ?? (stockQuantity * QuantityFormatter.scale),
        category: category,
        subCategory: subCategory,
        gstRate: gstRate,
        itemCode: itemCode,
        hsnSac: hsnSac,
        isService: isService,
        durationMinutes: durationMinutes,
        specialist: specialist,
        lowStockThreshold: lowStockThreshold,
        lowStockThresholdMilli: lowStockThresholdMilli ??
            (lowStockThreshold * QuantityFormatter.scale),
        maxStockLevel: maxStockLevel,
        shelfLocation: shelfLocation,
        description: description,
        iconEmoji: iconEmoji,
        imagePath: imagePath,
        archivedAt: archivedAt,
        barcode: barcode,
        barcodeType: barcodeType,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      ),
    );
  }
  return result;
}

List<_ParsedProductBatchRow> _parseProductBatchesSheet(
  OoxmlParsedWorkbook workbook,
  String businessCurrency,
  _ProblemCollector collector, {
  bool requireSheet = true,
}) {
  final schema = ExcelBackupSchema.schemaForSheet('ProductBatches')!;
  if (!requireSheet && workbook[schema.sheetName] == null) {
    return const [];
  }
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: schema.sheetName,
    requiredHeaders: schema.headerNames,
    collector: collector,
  );
  if (cols == null) return const [];

  final sheet = workbook[schema.sheetName]!;
  final result = <_ParsedProductBatchRow>[];
  final seenUuids = <String>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;

    final uuid = _readRequiredText(
      row,
      cols,
      'uuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (uuid != null && !seenUuids.add(uuid)) {
      collector.add(schema.sheetName, excelRow, 'Duplicate uuid "$uuid".');
    }

    final productUuid = _readRequiredText(
      row,
      cols,
      'productUuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    final batchNumber = _readRequiredText(
      row,
      cols,
      'batchNumber',
      schema.sheetName,
      excelRow,
      collector,
    );
    final expiryDate = _readOptionalTimestamp(
      row,
      cols,
      'expiryDate',
      schema.sheetName,
      excelRow,
      collector,
    );
    final manufacturedDate = _readOptionalTimestamp(
      row,
      cols,
      'manufacturedDate',
      schema.sheetName,
      excelRow,
      collector,
    );
    final quantityMilli = _readRequiredInt(
      row,
      cols,
      'quantityMilli',
      schema.sheetName,
      excelRow,
      collector,
    );
    final costPriceMinor = _readOptionalMoney(
      row,
      cols,
      'costPrice',
      businessCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final notes = _readOptionalText(row, cols, 'notes');
    final createdAt = _readRequiredTimestamp(
      row,
      cols,
      'createdAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final updatedAt = _readRequiredTimestamp(
      row,
      cols,
      'updatedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deletedAt = _readOptionalTimestamp(
      row,
      cols,
      'deletedAt',
      schema.sheetName,
      excelRow,
      collector,
    );

    if (uuid == null ||
        productUuid == null ||
        batchNumber == null ||
        quantityMilli == null ||
        createdAt == null ||
        updatedAt == null) {
      continue;
    }

    result.add(
      _ParsedProductBatchRow(
        excelRow: excelRow,
        uuid: uuid,
        productUuid: productUuid,
        batchNumber: batchNumber,
        expiryDate: expiryDate,
        manufacturedDate: manufacturedDate,
        quantityMilli: quantityMilli,
        costPriceMinor: costPriceMinor,
        notes: notes,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      ),
    );
  }
  return result;
}

List<_ParsedPartyRow> _parsePartiesSheet(
  OoxmlParsedWorkbook workbook,
  String businessCurrency,
  _ProblemCollector collector,
) {
  final schema = ExcelBackupSchema.schemaForSheet('Parties')!;
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: schema.sheetName,
    requiredHeaders: schema.headerNames,
    collector: collector,
  );
  if (cols == null) return const [];

  final sheet = workbook[schema.sheetName]!;
  final result = <_ParsedPartyRow>[];
  final seenUuids = <String>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;

    final uuid = _readRequiredText(
      row,
      cols,
      'uuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (uuid != null && !seenUuids.add(uuid)) {
      collector.add(schema.sheetName, excelRow, 'Duplicate uuid "$uuid".');
    }

    final name = _readRequiredText(
      row,
      cols,
      'name',
      schema.sheetName,
      excelRow,
      collector,
    );
    final businessName = _readOptionalText(row, cols, 'businessName');
    final phoneNumber = _readOptionalText(row, cols, 'phoneNumber') ?? '';
    final balanceMinor = _readRequiredMoney(
      row,
      cols,
      'balance',
      businessCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final businessAddress = _readOptionalText(row, cols, 'businessAddress');
    final taxId = _readOptionalText(row, cols, 'taxId');
    final taxIdType = _readOptionalText(row, cols, 'taxIdType');
    final countryCode = _readOptionalText(row, cols, 'countryCode');
    final stateCode = _readOptionalText(row, cols, 'stateCode');
    final email = _readOptionalText(row, cols, 'email');
    final pinCode = _readOptionalText(row, cols, 'pinCode');
    final paymentTerms = _readOptionalText(row, cols, 'paymentTerms');
    final createdAt = _readRequiredTimestamp(
      row,
      cols,
      'createdAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final updatedAt = _readRequiredTimestamp(
      row,
      cols,
      'updatedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deletedAt = _readOptionalTimestamp(
      row,
      cols,
      'deletedAt',
      schema.sheetName,
      excelRow,
      collector,
    );

    if (uuid == null ||
        name == null ||
        balanceMinor == null ||
        createdAt == null ||
        updatedAt == null) {
      continue;
    }

    result.add(
      _ParsedPartyRow(
        uuid: uuid,
        name: name,
        businessName: businessName,
        phoneNumber: phoneNumber,
        balanceMinor: balanceMinor,
        businessAddress: businessAddress,
        taxId: taxId,
        taxIdType: taxIdType,
        countryCode: countryCode,
        stateCode: stateCode,
        email: email,
        pinCode: pinCode,
        paymentTerms: paymentTerms,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      ),
    );
  }
  return result;
}

List<_ParsedInvoiceRow> _parseInvoicesSheet(
  OoxmlParsedWorkbook workbook,
  String businessCurrency,
  _ProblemCollector collector,
) {
  final schema = ExcelBackupSchema.schemaForSheet('Invoices')!;
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: schema.sheetName,
    requiredHeaders: schema.headerNames,
    collector: collector,
  );
  if (cols == null) return const [];

  final sheet = workbook[schema.sheetName]!;
  final result = <_ParsedInvoiceRow>[];
  final seenUuids = <String>{};
  final seenNumbers = <String>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;

    final uuid = _readRequiredText(
      row,
      cols,
      'uuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (uuid != null && !seenUuids.add(uuid)) {
      collector.add(schema.sheetName, excelRow, 'Duplicate uuid "$uuid".');
    }

    final series = _readRequiredText(
      row,
      cols,
      'series',
      schema.sheetName,
      excelRow,
      collector,
    );
    final financialYear = _readRequiredText(
      row,
      cols,
      'financialYear',
      schema.sheetName,
      excelRow,
      collector,
    );
    final invoiceNumber = _readRequiredText(
      row,
      cols,
      'invoiceNumber',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (series != null && invoiceNumber != null) {
      final composite = '$series::$invoiceNumber';
      if (!seenNumbers.add(composite)) {
        collector.add(
          schema.sheetName,
          excelRow,
          'Duplicate invoiceNumber "$invoiceNumber" in series "$series".',
        );
      }
    }

    final partyUuid = _readOptionalText(row, cols, 'partyUuid');
    final clientName = _readRequiredText(
      row,
      cols,
      'clientName',
      schema.sheetName,
      excelRow,
      collector,
    );
    final invoiceDate = _readRequiredExcelDate(
      row,
      cols,
      'invoiceDate',
      schema.sheetName,
      excelRow,
      collector,
    );
    final dueDate = _readOptionalExcelDate(
      row,
      cols,
      'dueDate',
      schema.sheetName,
      excelRow,
      collector,
    );

    final rowCurrency =
        _readOptionalText(row, cols, 'currency') ?? businessCurrency;

    final subtotalMinor = _readRequiredMoney(
      row,
      cols,
      'subtotal',
      rowCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final discountTotalMinor = _readRequiredMoney(
      row,
      cols,
      'discountTotal',
      rowCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final taxTotalMinor = _readRequiredMoney(
      row,
      cols,
      'taxTotal',
      rowCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final totalMinor = _readRequiredMoney(
      row,
      cols,
      'total',
      rowCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final amountPaidMinor = _readRequiredMoney(
      row,
      cols,
      'amountPaid',
      rowCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final currency = _readRequiredText(
      row,
      cols,
      'currency',
      schema.sheetName,
      excelRow,
      collector,
    );
    final paymentMethod = _readRequiredText(
      row,
      cols,
      'paymentMethod',
      schema.sheetName,
      excelRow,
      collector,
    );
    final status = _readRequiredText(
      row,
      cols,
      'status',
      schema.sheetName,
      excelRow,
      collector,
    );
    final notes = _readOptionalText(row, cols, 'notes');
    final businessNameSnapshot =
        _readOptionalText(row, cols, 'businessNameSnapshot') ?? '';
    final businessTaxIdSnapshot =
        _readOptionalText(row, cols, 'businessTaxIdSnapshot') ?? '';
    final businessAddressSnapshot =
        _readOptionalText(row, cols, 'businessAddressSnapshot') ?? '';
    final businessPhoneSnapshot =
        _readOptionalText(row, cols, 'businessPhoneSnapshot') ?? '';
    final customerNameSnapshot =
        _readOptionalText(row, cols, 'customerNameSnapshot') ?? '';
    final customerPhoneSnapshot =
        _readOptionalText(row, cols, 'customerPhoneSnapshot') ?? '';
    final customerAddressSnapshot =
        _readOptionalText(row, cols, 'customerAddressSnapshot') ?? '';
    final customerTaxIdSnapshot =
        _readOptionalText(row, cols, 'customerTaxIdSnapshot') ?? '';

    final createdAt = _readRequiredTimestamp(
      row,
      cols,
      'createdAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final updatedAt = _readRequiredTimestamp(
      row,
      cols,
      'updatedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deletedAt = _readOptionalTimestamp(
      row,
      cols,
      'deletedAt',
      schema.sheetName,
      excelRow,
      collector,
    );

    if (uuid == null ||
        series == null ||
        financialYear == null ||
        invoiceNumber == null ||
        clientName == null ||
        invoiceDate == null ||
        subtotalMinor == null ||
        discountTotalMinor == null ||
        taxTotalMinor == null ||
        totalMinor == null ||
        amountPaidMinor == null ||
        currency == null ||
        paymentMethod == null ||
        status == null ||
        createdAt == null ||
        updatedAt == null) {
      continue;
    }

    result.add(
      _ParsedInvoiceRow(
        excelRow: excelRow,
        uuid: uuid,
        series: series,
        financialYear: financialYear,
        invoiceNumber: invoiceNumber,
        partyUuid: partyUuid,
        clientName: clientName,
        invoiceDate: invoiceDate,
        dueDate: dueDate,
        subtotalMinor: subtotalMinor,
        discountTotalMinor: discountTotalMinor,
        taxTotalMinor: taxTotalMinor,
        totalMinor: totalMinor,
        amountPaidMinor: amountPaidMinor,
        currency: currency,
        paymentMethod: paymentMethod,
        status: status,
        notes: notes,
        businessNameSnapshot: businessNameSnapshot,
        businessTaxIdSnapshot: businessTaxIdSnapshot,
        businessAddressSnapshot: businessAddressSnapshot,
        businessPhoneSnapshot: businessPhoneSnapshot,
        customerNameSnapshot: customerNameSnapshot,
        customerPhoneSnapshot: customerPhoneSnapshot,
        customerAddressSnapshot: customerAddressSnapshot,
        customerTaxIdSnapshot: customerTaxIdSnapshot,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      ),
    );
  }
  return result;
}

List<_ParsedInvoiceItemRow> _parseInvoiceItemsSheet(
  OoxmlParsedWorkbook workbook, {
  required List<_ParsedInvoiceRow> invoices,
  required String fallbackCurrency,
  required _ProblemCollector collector,
  bool requireV3Columns = true,
}) {
  final schema = ExcelBackupSchema.schemaForSheet('InvoiceItems')!;
  const v3Headers = {'quantityMilli', 'costPriceSnapshot', 'batchUuid'};
  final requiredHeaders = requireV3Columns
      ? schema.headerNames
      : schema.headerNames
          .where((h) => !v3Headers.contains(h))
          .toList(growable: false);
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: schema.sheetName,
    requiredHeaders: requiredHeaders,
    collector: collector,
  );
  if (cols == null) return const [];

  final currencyByInvoiceUuid = <String, String>{
    for (final inv in invoices) inv.uuid: inv.currency,
  };

  final sheet = workbook[schema.sheetName]!;
  final result = <_ParsedInvoiceItemRow>[];
  final seenUuids = <String>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;

    final uuid = _readRequiredText(
      row,
      cols,
      'uuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (uuid != null && !seenUuids.add(uuid)) {
      collector.add(schema.sheetName, excelRow, 'Duplicate uuid "$uuid".');
    }

    final invoiceUuid = _readRequiredText(
      row,
      cols,
      'invoiceUuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    final productUuid = _readOptionalText(row, cols, 'productUuid');
    final curr = invoiceUuid != null
        ? (currencyByInvoiceUuid[invoiceUuid] ?? fallbackCurrency)
        : fallbackCurrency;

    final descriptionSnapshot = _readRequiredText(
      row,
      cols,
      'descriptionSnapshot',
      schema.sheetName,
      excelRow,
      collector,
    );
    final unitSnapshot = _readRequiredText(
      row,
      cols,
      'unitSnapshot',
      schema.sheetName,
      excelRow,
      collector,
    );
    final hsnSacSnapshot = _readOptionalText(row, cols, 'hsnSacSnapshot');
    final quantity = _readRequiredInt(
      row,
      cols,
      'quantity',
      schema.sheetName,
      excelRow,
      collector,
    );
    final quantityMilli = _readOptionalInt(
      row,
      cols,
      'quantityMilli',
      schema.sheetName,
      excelRow,
      collector,
    );
    final isService = _readRequiredBool(
      row,
      cols,
      'isService',
      schema.sheetName,
      excelRow,
      collector,
    );
    final unitPriceMinor = _readRequiredMoney(
      row,
      cols,
      'unitPrice',
      curr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final costPriceMinorSnapshot = _readOptionalMoney(
      row,
      cols,
      'costPriceSnapshot',
      curr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final batchUuid = _readOptionalText(row, cols, 'batchUuid');
    final discountMinor = _readRequiredMoney(
      row,
      cols,
      'discount',
      curr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final gstRate = _readRequiredDecimal(
      row,
      cols,
      'gstRate',
      schema.sheetName,
      excelRow,
      collector,
    );
    final taxAmountMinor = _readRequiredMoney(
      row,
      cols,
      'taxAmount',
      curr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final lineTotalMinor = _readRequiredMoney(
      row,
      cols,
      'lineTotal',
      curr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final createdAt = _readRequiredTimestamp(
      row,
      cols,
      'createdAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final updatedAt = _readRequiredTimestamp(
      row,
      cols,
      'updatedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deletedAt = _readOptionalTimestamp(
      row,
      cols,
      'deletedAt',
      schema.sheetName,
      excelRow,
      collector,
    );

    if (uuid == null ||
        invoiceUuid == null ||
        descriptionSnapshot == null ||
        unitSnapshot == null ||
        quantity == null ||
        isService == null ||
        unitPriceMinor == null ||
        discountMinor == null ||
        gstRate == null ||
        taxAmountMinor == null ||
        lineTotalMinor == null ||
        createdAt == null ||
        updatedAt == null) {
      continue;
    }

    result.add(
      _ParsedInvoiceItemRow(
        excelRow: excelRow,
        uuid: uuid,
        invoiceUuid: invoiceUuid,
        productUuid: productUuid,
        descriptionSnapshot: descriptionSnapshot,
        unitSnapshot: unitSnapshot,
        hsnSacSnapshot: hsnSacSnapshot,
        quantity: quantity,
        quantityMilli: quantityMilli ?? (quantity * QuantityFormatter.scale),
        isService: isService,
        unitPriceMinor: unitPriceMinor,
        costPriceMinorSnapshot: costPriceMinorSnapshot,
        batchUuid: batchUuid,
        discountMinor: discountMinor,
        gstRate: gstRate,
        taxAmountMinor: taxAmountMinor,
        lineTotalMinor: lineTotalMinor,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      ),
    );
  }
  return result;
}

List<_ParsedPaymentRow> _parsePaymentsSheet(
  OoxmlParsedWorkbook workbook, {
  required List<_ParsedInvoiceRow> invoices,
  required String fallbackCurrency,
  required _ProblemCollector collector,
}) {
  final schema = ExcelBackupSchema.schemaForSheet('Payments')!;
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: schema.sheetName,
    requiredHeaders: schema.headerNames,
    collector: collector,
  );
  if (cols == null) return const [];

  final currencyByInvoiceUuid = <String, String>{
    for (final inv in invoices) inv.uuid: inv.currency,
  };

  final sheet = workbook[schema.sheetName]!;
  final result = <_ParsedPaymentRow>[];
  final seenUuids = <String>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;

    final uuid = _readRequiredText(
      row,
      cols,
      'uuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (uuid != null && !seenUuids.add(uuid)) {
      collector.add(schema.sheetName, excelRow, 'Duplicate uuid "$uuid".');
    }

    final invoiceUuid = _readRequiredText(
      row,
      cols,
      'invoiceUuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    final partyUuid = _readOptionalText(row, cols, 'partyUuid');
    final curr = _readOptionalText(row, cols, 'currency') ??
        (invoiceUuid != null
            ? (currencyByInvoiceUuid[invoiceUuid] ?? fallbackCurrency)
            : fallbackCurrency);

    final amountMinor = _readRequiredMoney(
      row,
      cols,
      'amount',
      curr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final currency = _readRequiredText(
      row,
      cols,
      'currency',
      schema.sheetName,
      excelRow,
      collector,
    );
    final method = _readRequiredText(
      row,
      cols,
      'method',
      schema.sheetName,
      excelRow,
      collector,
    );
    final paidAt = _readRequiredTimestamp(
      row,
      cols,
      'paidAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final reference = _readOptionalText(row, cols, 'reference');
    final notes = _readOptionalText(row, cols, 'notes');
    final createdAt = _readRequiredTimestamp(
      row,
      cols,
      'createdAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final updatedAt = _readRequiredTimestamp(
      row,
      cols,
      'updatedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deletedAt = _readOptionalTimestamp(
      row,
      cols,
      'deletedAt',
      schema.sheetName,
      excelRow,
      collector,
    );

    if (uuid == null ||
        invoiceUuid == null ||
        amountMinor == null ||
        currency == null ||
        method == null ||
        paidAt == null ||
        createdAt == null ||
        updatedAt == null) {
      continue;
    }

    result.add(
      _ParsedPaymentRow(
        excelRow: excelRow,
        uuid: uuid,
        invoiceUuid: invoiceUuid,
        partyUuid: partyUuid,
        amountMinor: amountMinor,
        currency: currency,
        method: method,
        paidAt: paidAt,
        reference: reference,
        notes: notes,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      ),
    );
  }
  return result;
}

List<_ParsedStockMovementRow> _parseStockMovementsSheet(
  OoxmlParsedWorkbook workbook,
  String businessCurrency,
  _ProblemCollector collector, {
  bool requireV3Columns = true,
}) {
  final schema = ExcelBackupSchema.schemaForSheet('StockMovements')!;
  const v3Headers = {
    'deltaMilli',
    'reasonCode',
    'balanceAfterMilli',
    'batchUuid',
    'unitCost',
  };
  final requiredHeaders = requireV3Columns
      ? schema.headerNames
      : schema.headerNames
          .where((h) => !v3Headers.contains(h))
          .toList(growable: false);
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: schema.sheetName,
    requiredHeaders: requiredHeaders,
    collector: collector,
  );
  if (cols == null) return const [];

  final sheet = workbook[schema.sheetName]!;
  final result = <_ParsedStockMovementRow>[];
  final seenUuids = <String>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;

    final uuid = _readRequiredText(
      row,
      cols,
      'uuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (uuid != null && !seenUuids.add(uuid)) {
      collector.add(schema.sheetName, excelRow, 'Duplicate uuid "$uuid".');
    }

    final productUuid = _readRequiredText(
      row,
      cols,
      'productUuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    final invoiceUuid = _readOptionalText(row, cols, 'invoiceUuid');
    final delta = _readRequiredInt(
      row,
      cols,
      'delta',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deltaMilli = _readOptionalInt(
      row,
      cols,
      'deltaMilli',
      schema.sheetName,
      excelRow,
      collector,
    );
    final reason = _readRequiredText(
      row,
      cols,
      'reason',
      schema.sheetName,
      excelRow,
      collector,
    );
    final reasonCode = _readOptionalText(row, cols, 'reasonCode');
    final balanceAfter = _readRequiredInt(
      row,
      cols,
      'balanceAfter',
      schema.sheetName,
      excelRow,
      collector,
    );
    final balanceAfterMilli = _readOptionalInt(
      row,
      cols,
      'balanceAfterMilli',
      schema.sheetName,
      excelRow,
      collector,
    );
    final batchUuid = _readOptionalText(row, cols, 'batchUuid');
    final unitCostMinor = _readOptionalMoney(
      row,
      cols,
      'unitCost',
      businessCurrency,
      schema.sheetName,
      excelRow,
      collector,
    );
    final createdAt = _readRequiredTimestamp(
      row,
      cols,
      'createdAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final updatedAt = _readRequiredTimestamp(
      row,
      cols,
      'updatedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deletedAt = _readOptionalTimestamp(
      row,
      cols,
      'deletedAt',
      schema.sheetName,
      excelRow,
      collector,
    );

    if (uuid == null ||
        productUuid == null ||
        delta == null ||
        reason == null ||
        balanceAfter == null ||
        createdAt == null ||
        updatedAt == null) {
      continue;
    }

    result.add(
      _ParsedStockMovementRow(
        excelRow: excelRow,
        uuid: uuid,
        productUuid: productUuid,
        invoiceUuid: invoiceUuid,
        delta: delta,
        deltaMilli: deltaMilli ?? (delta * QuantityFormatter.scale),
        reason: reason,
        reasonCode: reasonCode,
        balanceAfter: balanceAfter,
        balanceAfterMilli:
            balanceAfterMilli ?? (balanceAfter * QuantityFormatter.scale),
        batchUuid: batchUuid,
        unitCostMinor: unitCostMinor,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      ),
    );
  }
  return result;
}

List<_ParsedQuoteRow> _parseQuotesSheet(
  OoxmlParsedWorkbook workbook,
  String businessCurrency,
  _ProblemCollector collector,
) {
  final schema = ExcelBackupSchema.schemaForSheet('Quotes')!;
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: schema.sheetName,
    requiredHeaders: schema.headerNames,
    collector: collector,
  );
  if (cols == null) return const [];

  final sheet = workbook[schema.sheetName]!;
  final result = <_ParsedQuoteRow>[];
  final seenUuids = <String>{};
  final seenNumbers = <String>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;

    final uuid = _readRequiredText(
      row,
      cols,
      'uuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (uuid != null && !seenUuids.add(uuid)) {
      collector.add(schema.sheetName, excelRow, 'Duplicate uuid "$uuid".');
    }

    final series = _readRequiredText(
      row,
      cols,
      'series',
      schema.sheetName,
      excelRow,
      collector,
    );
    final financialYear = _readRequiredText(
      row,
      cols,
      'financialYear',
      schema.sheetName,
      excelRow,
      collector,
    );
    final quoteNumber = _readRequiredText(
      row,
      cols,
      'quoteNumber',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (series != null && quoteNumber != null) {
      final composite = '$series::$quoteNumber';
      if (!seenNumbers.add(composite)) {
        collector.add(
          schema.sheetName,
          excelRow,
          'Duplicate quoteNumber "$quoteNumber" in series "$series".',
        );
      }
    }

    final partyUuid = _readOptionalText(row, cols, 'partyUuid');
    final clientName = _readRequiredText(
      row,
      cols,
      'clientName',
      schema.sheetName,
      excelRow,
      collector,
    );
    final quoteDate = _readRequiredExcelDate(
      row,
      cols,
      'quoteDate',
      schema.sheetName,
      excelRow,
      collector,
    );
    final validUntil = _readOptionalExcelDate(
      row,
      cols,
      'validUntil',
      schema.sheetName,
      excelRow,
      collector,
    );

    final rowCurr = _readOptionalText(row, cols, 'currency') ?? businessCurrency;

    final subtotalMinor = _readRequiredMoney(
      row,
      cols,
      'subtotal',
      rowCurr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final discountTotalMinor = _readRequiredMoney(
      row,
      cols,
      'discountTotal',
      rowCurr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final taxTotalMinor = _readRequiredMoney(
      row,
      cols,
      'taxTotal',
      rowCurr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final totalMinor = _readRequiredMoney(
      row,
      cols,
      'total',
      rowCurr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final currency = _readRequiredText(
      row,
      cols,
      'currency',
      schema.sheetName,
      excelRow,
      collector,
    );
    final status = _readRequiredText(
      row,
      cols,
      'status',
      schema.sheetName,
      excelRow,
      collector,
    );
    final convertedInvoiceUuid =
        _readOptionalText(row, cols, 'convertedInvoiceUuid');
    final notes = _readOptionalText(row, cols, 'notes');
    final createdAt = _readRequiredTimestamp(
      row,
      cols,
      'createdAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final updatedAt = _readRequiredTimestamp(
      row,
      cols,
      'updatedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deletedAt = _readOptionalTimestamp(
      row,
      cols,
      'deletedAt',
      schema.sheetName,
      excelRow,
      collector,
    );

    if (uuid == null ||
        series == null ||
        financialYear == null ||
        quoteNumber == null ||
        clientName == null ||
        quoteDate == null ||
        subtotalMinor == null ||
        discountTotalMinor == null ||
        taxTotalMinor == null ||
        totalMinor == null ||
        currency == null ||
        status == null ||
        createdAt == null ||
        updatedAt == null) {
      continue;
    }

    result.add(
      _ParsedQuoteRow(
        excelRow: excelRow,
        uuid: uuid,
        series: series,
        financialYear: financialYear,
        quoteNumber: quoteNumber,
        partyUuid: partyUuid,
        clientName: clientName,
        quoteDate: quoteDate,
        validUntil: validUntil,
        subtotalMinor: subtotalMinor,
        discountTotalMinor: discountTotalMinor,
        taxTotalMinor: taxTotalMinor,
        totalMinor: totalMinor,
        currency: currency,
        status: status,
        convertedInvoiceUuid: convertedInvoiceUuid,
        notes: notes,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      ),
    );
  }
  return result;
}

List<_ParsedQuoteItemRow> _parseQuoteItemsSheet(
  OoxmlParsedWorkbook workbook, {
  required List<_ParsedQuoteRow> quotes,
  required String fallbackCurrency,
  required _ProblemCollector collector,
}) {
  final schema = ExcelBackupSchema.schemaForSheet('QuoteItems')!;
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: schema.sheetName,
    requiredHeaders: schema.headerNames,
    collector: collector,
  );
  if (cols == null) return const [];

  final currencyByQuoteUuid = <String, String>{
    for (final q in quotes) q.uuid: q.currency,
  };

  final sheet = workbook[schema.sheetName]!;
  final result = <_ParsedQuoteItemRow>[];
  final seenUuids = <String>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;

    final uuid = _readRequiredText(
      row,
      cols,
      'uuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (uuid != null && !seenUuids.add(uuid)) {
      collector.add(schema.sheetName, excelRow, 'Duplicate uuid "$uuid".');
    }

    final quoteUuid = _readRequiredText(
      row,
      cols,
      'quoteUuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    final productUuid = _readOptionalText(row, cols, 'productUuid');
    final curr = quoteUuid != null
        ? (currencyByQuoteUuid[quoteUuid] ?? fallbackCurrency)
        : fallbackCurrency;

    final descriptionSnapshot = _readRequiredText(
      row,
      cols,
      'descriptionSnapshot',
      schema.sheetName,
      excelRow,
      collector,
    );
    final unitSnapshot = _readRequiredText(
      row,
      cols,
      'unitSnapshot',
      schema.sheetName,
      excelRow,
      collector,
    );
    final quantity = _readRequiredInt(
      row,
      cols,
      'quantity',
      schema.sheetName,
      excelRow,
      collector,
    );
    final unitPriceMinor = _readRequiredMoney(
      row,
      cols,
      'unitPrice',
      curr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final gstRate = _readRequiredDecimal(
      row,
      cols,
      'gstRate',
      schema.sheetName,
      excelRow,
      collector,
    );
    final lineTotalMinor = _readRequiredMoney(
      row,
      cols,
      'lineTotal',
      curr,
      schema.sheetName,
      excelRow,
      collector,
    );
    final createdAt = _readRequiredTimestamp(
      row,
      cols,
      'createdAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final updatedAt = _readRequiredTimestamp(
      row,
      cols,
      'updatedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deletedAt = _readOptionalTimestamp(
      row,
      cols,
      'deletedAt',
      schema.sheetName,
      excelRow,
      collector,
    );

    if (uuid == null ||
        quoteUuid == null ||
        descriptionSnapshot == null ||
        unitSnapshot == null ||
        quantity == null ||
        unitPriceMinor == null ||
        gstRate == null ||
        lineTotalMinor == null ||
        createdAt == null ||
        updatedAt == null) {
      continue;
    }

    result.add(
      _ParsedQuoteItemRow(
        excelRow: excelRow,
        uuid: uuid,
        quoteUuid: quoteUuid,
        productUuid: productUuid,
        descriptionSnapshot: descriptionSnapshot,
        unitSnapshot: unitSnapshot,
        quantity: quantity,
        unitPriceMinor: unitPriceMinor,
        gstRate: gstRate,
        lineTotalMinor: lineTotalMinor,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      ),
    );
  }
  return result;
}

List<_ParsedDocumentSeriesRow> _parseDocumentSeriesSheet(
  OoxmlParsedWorkbook workbook,
  _ProblemCollector collector,
) {
  final schema = ExcelBackupSchema.schemaForSheet('DocumentSeries')!;
  final cols = _requireHeaderIndices(
    workbook: workbook,
    sheetName: schema.sheetName,
    requiredHeaders: schema.headerNames,
    collector: collector,
  );
  if (cols == null) return const [];

  final sheet = workbook[schema.sheetName]!;
  final result = <_ParsedDocumentSeriesRow>[];
  final seenUuids = <String>{};
  final seenSeriesKeys = <String>{};

  for (var i = 1; i < sheet.rows.length; i++) {
    final row = sheet.rows[i];
    if (_isRowBlank(row)) continue;
    final excelRow = i + 1;

    final uuid = _readRequiredText(
      row,
      cols,
      'uuid',
      schema.sheetName,
      excelRow,
      collector,
    );
    if (uuid != null && !seenUuids.add(uuid)) {
      collector.add(schema.sheetName, excelRow, 'Duplicate uuid "$uuid".');
    }

    final series = _readRequiredText(
      row,
      cols,
      'series',
      schema.sheetName,
      excelRow,
      collector,
    );
    final financialYear =
        _readOptionalText(row, cols, 'financialYear') ?? '';
    final lastNumber = _readRequiredInt(
      row,
      cols,
      'lastNumber',
      schema.sheetName,
      excelRow,
      collector,
    );
    final createdAt = _readRequiredTimestamp(
      row,
      cols,
      'createdAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final updatedAt = _readRequiredTimestamp(
      row,
      cols,
      'updatedAt',
      schema.sheetName,
      excelRow,
      collector,
    );
    final deletedAt = _readOptionalTimestamp(
      row,
      cols,
      'deletedAt',
      schema.sheetName,
      excelRow,
      collector,
    );

    if (series != null) {
      final composite = '$series::$financialYear';
      if (!seenSeriesKeys.add(composite)) {
        collector.add(
          schema.sheetName,
          excelRow,
          'Duplicate series/financialYear "$series" ($financialYear).',
        );
      }
    }

    if (uuid == null ||
        series == null ||
        lastNumber == null ||
        createdAt == null ||
        updatedAt == null) {
      continue;
    }

    result.add(
      _ParsedDocumentSeriesRow(
        uuid: uuid,
        series: series,
        financialYear: financialYear,
        lastNumber: lastNumber < 0 ? 0 : lastNumber,
        createdAt: createdAt,
        updatedAt: updatedAt,
        deletedAt: deletedAt,
      ),
    );
  }
  return result;
}

List<_ParsedInvoiceRow> _recomputeDerivedInvoices({
  required List<_ParsedInvoiceRow> invoices,
  required List<_ParsedPaymentRow> payments,
}) {
  final activePaymentSumByInvoice = <String, int>{};
  for (final p in payments) {
    if (p.deletedAt != null) continue;
    activePaymentSumByInvoice[p.invoiceUuid] =
        (activePaymentSumByInvoice[p.invoiceUuid] ?? 0) + p.amountMinor;
  }

  return invoices.map((inv) {
    final paymentSum = activePaymentSumByInvoice[inv.uuid];
    final effectivePaid = (paymentSum ?? inv.amountPaidMinor).clamp(0, 1 << 60);
    final String effectiveStatus;
    if (inv.totalMinor > 0 && effectivePaid >= inv.totalMinor) {
      effectiveStatus = 'PAID';
    } else if (inv.totalMinor == 0 &&
        effectivePaid == 0 &&
        inv.status.trim().toUpperCase() == 'PAID') {
      effectiveStatus = 'PAID';
    } else if (effectivePaid > 0) {
      effectiveStatus = 'PARTIALLY_PAID';
    } else {
      effectiveStatus = 'PENDING';
    }
    return inv.copyWithDerived(
      amountPaidMinor: effectivePaid,
      status: effectiveStatus,
    );
  }).toList(growable: false);
}

List<_ParsedDocumentSeriesRow> _recomputeDocumentSeries({
  required List<_ParsedDocumentSeriesRow> importedSeries,
  required List<_ParsedInvoiceRow> invoices,
  required List<_ParsedQuoteRow> quotes,
  required List<_ParsedProductRow> products,
  required String code128Prefix,
  required DateTime fallbackNowUtc,
}) {
  final mapByKey = <String, _ParsedDocumentSeriesRow>{
    for (final s in importedSeries) '${s.series}::${s.financialYear}': s,
  };

  void bump({
    required String series,
    required String financialYear,
    required int candidateSeq,
  }) {
    if (candidateSeq <= 0) return;
    final k = '$series::$financialYear';
    final existing = mapByKey[k];
    if (existing == null) {
      mapByKey[k] = _ParsedDocumentSeriesRow(
        uuid: UuidGenerator.newUuidV4(),
        series: series,
        financialYear: financialYear,
        lastNumber: candidateSeq,
        createdAt: fallbackNowUtc,
        updatedAt: fallbackNowUtc,
        deletedAt: null,
      );
    } else if (candidateSeq > existing.lastNumber || existing.deletedAt != null) {
      mapByKey[k] = _ParsedDocumentSeriesRow(
        uuid: existing.uuid,
        series: existing.series,
        financialYear: existing.financialYear,
        lastNumber: candidateSeq > existing.lastNumber
            ? candidateSeq
            : existing.lastNumber,
        createdAt: existing.createdAt,
        updatedAt: fallbackNowUtc,
        deletedAt: null,
      );
    }
  }

  for (final inv in invoices) {
    final seq = _extractTrailingDocumentSeq(inv.invoiceNumber);
    if (seq != null) {
      bump(
        series: inv.series,
        financialYear: inv.financialYear,
        candidateSeq: seq,
      );
    }
  }

  for (final q in quotes) {
    final seq = _extractTrailingDocumentSeq(q.quoteNumber);
    if (seq != null) {
      bump(
        series: q.series,
        financialYear: q.financialYear,
        candidateSeq: seq,
      );
    }
  }

  final cleanPrefix = BarcodeSettings.sanitizePrefix(code128Prefix);
  for (final prod in products) {
    final rawCode = prod.barcode?.trim() ?? '';
    if (rawCode.isEmpty) continue;
    final seq = _extractInHouseBarcodeSeq(rawCode, cleanPrefix);
    if (seq != null) {
      bump(series: 'barcode', financialYear: '', candidateSeq: seq);
    }
  }

  return mapByKey.values.toList(growable: false);
}

int? _extractTrailingDocumentSeq(String docNumber) {
  final parts = docNumber.trim().split('-');
  if (parts.isEmpty) return null;
  final parsed = int.tryParse(parts.last.trim());
  if (parsed == null || parsed <= 0) return null;
  return parsed;
}

int? _extractInHouseBarcodeSeq(String rawCode, String cleanPrefix) {
  if (BarcodeValidator.isInHouseEan13(rawCode)) {
    return int.tryParse(rawCode.substring(1, 12));
  }
  final maxPrefixLen =
      cleanPrefix.length.clamp(0, BarcodeValidator.maxGeneratedCode128Length - 6);
  final effectivePrefix = cleanPrefix.substring(0, maxPrefixLen);
  if (effectivePrefix.isNotEmpty &&
      rawCode.startsWith(effectivePrefix) &&
      rawCode.length <= BarcodeValidator.maxGeneratedCode128Length) {
    final tail = rawCode.substring(effectivePrefix.length);
    if (RegExp(r'^\d+$').hasMatch(tail)) {
      return int.tryParse(tail);
    }
  }
  return null;
}

// ============================================================================
// Pure Value Transfer Objects (Isolate-sendable)
// ============================================================================

class _ValidatedWorkbookPayload {
  final int formatVersion;
  final int schemaVersion;
  final String appVersion;
  final DateTime exportedAtUtc;
  final String businessName;
  final String businessCurrency;
  final Map<String, int> actualSheetRowCounts;
  final Map<String, int> infoDeclaredRowCounts;
  final List<String> warnings;
  final _ParsedBusinessSettings business;
  final _DecodedLogoAsset? logoAsset;
  final List<_ParsedProductRow> products;
  final List<_ParsedProductBatchRow> productBatches;
  final List<_ParsedPartyRow> parties;
  final List<_ParsedInvoiceRow> invoices;
  final List<_ParsedInvoiceItemRow> invoiceItems;
  final List<_ParsedPaymentRow> payments;
  final List<_ParsedStockMovementRow> stockMovements;
  final List<_ParsedQuoteRow> quotes;
  final List<_ParsedQuoteItemRow> quoteItems;
  final List<_ParsedDocumentSeriesRow> recomputedSeries;

  const _ValidatedWorkbookPayload({
    required this.formatVersion,
    required this.schemaVersion,
    required this.appVersion,
    required this.exportedAtUtc,
    required this.businessName,
    required this.businessCurrency,
    required this.actualSheetRowCounts,
    required this.infoDeclaredRowCounts,
    required this.warnings,
    required this.business,
    required this.logoAsset,
    required this.products,
    required this.productBatches,
    required this.parties,
    required this.invoices,
    required this.invoiceItems,
    required this.payments,
    required this.stockMovements,
    required this.quotes,
    required this.quoteItems,
    required this.recomputedSeries,
  });

  List<_ParsedDocumentSeriesRow> get documentSeries => recomputedSeries;
}

class _DecodedLogoAsset {
  final Uint8List bytes;
  final String mimeType;

  const _DecodedLogoAsset({
    required this.bytes,
    required this.mimeType,
  });

  String get fileExtension {
    final lower = mimeType.toLowerCase();
    if (lower.contains('jpeg') || lower.contains('jpg')) return '.jpg';
    if (lower.contains('png')) return '.png';
    if (lower.contains('webp')) return '.webp';
    return '.png';
  }
}

class _ParsedBusinessSettings {
  final int parsedRowCount;
  final String profileName;
  final String storeName;
  final String profileInitials;
  final String profilePhone;
  final String profileEmail;
  final String profileGstin;
  final String profileAddress;
  final String profileUpiId;
  final String profileDomain;
  final String profileRole;
  final List<String> additionalPhones;
  final BusinessType businessType;
  final String businessCategory;
  final bool isCustomCategory;
  final String language;
  final bool hasCompletedProfile;
  final OnboardingStep? onboardingStep;
  final bool hasSeenFormatSetupPopup;
  final String country;
  final String state;
  final String city;
  final String taxRegistration;
  final String taxId;
  final String taxPricingMode;
  final double? customTaxRate;
  final String invoiceLayout;
  final bool printPhoneOnInvoice;
  final bool printEmailOnInvoice;
  final bool printAddressOnInvoice;
  final BillingType billingType;
  final String paperSize;
  final String printerInterface;
  final bool printGstBreakdown;
  final bool printQrCode;
  final String receiptFooter;
  final int printCopies;
  final String thermalLayout;
  final bool logoShowOnInvoice;
  final bool logoShowOnThermal;
  final bool barcodeEnabled;
  final BarcodeType barcodeDefaultType;
  final bool barcodeAutoGenerateOnNewProduct;
  final String barcodeCode128Prefix;
  final BarcodeLabelSize barcodeLabelSize;
  final double barcodeCustomWidthMm;
  final double barcodeCustomHeightMm;
  final bool barcodeShowName;
  final bool barcodeShowPrice;
  final bool barcodeShowCodeText;
  final bool barcodeShowBusinessName;
  final int barcodeDefaultCopies;
  final bool lowStockAlertsEnabled;
  final bool expiryAlertsEnabled;
  final InventoryCapabilities inventoryCapabilities;
  final bool inventoryCapabilitiesCustomized;
  final Map<String, String> bankDetails;
  final Map<String, dynamic> upiDetails;
  final Map<String, bool> acceptedPayments;

  const _ParsedBusinessSettings({
    required this.parsedRowCount,
    required this.profileName,
    required this.storeName,
    required this.profileInitials,
    required this.profilePhone,
    required this.profileEmail,
    required this.profileGstin,
    required this.profileAddress,
    required this.profileUpiId,
    required this.profileDomain,
    required this.profileRole,
    required this.additionalPhones,
    required this.businessType,
    required this.businessCategory,
    required this.isCustomCategory,
    required this.language,
    required this.hasCompletedProfile,
    required this.onboardingStep,
    required this.hasSeenFormatSetupPopup,
    required this.country,
    required this.state,
    required this.city,
    required this.taxRegistration,
    required this.taxId,
    required this.taxPricingMode,
    required this.customTaxRate,
    required this.invoiceLayout,
    required this.printPhoneOnInvoice,
    required this.printEmailOnInvoice,
    required this.printAddressOnInvoice,
    required this.billingType,
    required this.paperSize,
    required this.printerInterface,
    required this.printGstBreakdown,
    required this.printQrCode,
    required this.receiptFooter,
    required this.printCopies,
    required this.thermalLayout,
    required this.logoShowOnInvoice,
    required this.logoShowOnThermal,
    required this.barcodeEnabled,
    required this.barcodeDefaultType,
    required this.barcodeAutoGenerateOnNewProduct,
    required this.barcodeCode128Prefix,
    required this.barcodeLabelSize,
    required this.barcodeCustomWidthMm,
    required this.barcodeCustomHeightMm,
    required this.barcodeShowName,
    required this.barcodeShowPrice,
    required this.barcodeShowCodeText,
    required this.barcodeShowBusinessName,
    required this.barcodeDefaultCopies,
    required this.lowStockAlertsEnabled,
    required this.expiryAlertsEnabled,
    required this.inventoryCapabilities,
    required this.inventoryCapabilitiesCustomized,
    required this.bankDetails,
    required this.upiDetails,
    required this.acceptedPayments,
  });

  factory _ParsedBusinessSettings.empty() {
    const defaults = OnboardingPreferences();
    const b = BarcodeSettings();
    return _ParsedBusinessSettings(
      parsedRowCount: 0,
      profileName: '',
      storeName: '',
      profileInitials: '',
      profilePhone: '',
      profileEmail: '',
      profileGstin: '',
      profileAddress: '',
      profileUpiId: '',
      profileDomain: '',
      profileRole: 'Business Owner',
      additionalPhones: const [],
      businessType: defaults.businessType,
      businessCategory: defaults.businessCategory,
      isCustomCategory: defaults.isCustomCategory,
      language: defaults.language,
      hasCompletedProfile: false,
      onboardingStep: null,
      hasSeenFormatSetupPopup: defaults.hasSeenFormatSetupPopup,
      country: defaults.country,
      state: defaults.state,
      city: defaults.city,
      taxRegistration: defaults.taxRegistration,
      taxId: defaults.taxId,
      taxPricingMode: defaults.taxPricingMode,
      customTaxRate: defaults.customTaxRate,
      invoiceLayout: defaults.invoiceLayout,
      printPhoneOnInvoice: defaults.printPhoneOnInvoice,
      printEmailOnInvoice: defaults.printEmailOnInvoice,
      printAddressOnInvoice: defaults.printAddressOnInvoice,
      billingType: defaults.billingType,
      paperSize: defaults.paperSize,
      printerInterface: defaults.printerInterface,
      printGstBreakdown: defaults.printGstBreakdown,
      printQrCode: defaults.printQrCode,
      receiptFooter: defaults.receiptFooter,
      printCopies: defaults.printCopies,
      thermalLayout: defaults.thermalLayout,
      logoShowOnInvoice: defaults.logoShowOnInvoice,
      logoShowOnThermal: defaults.logoShowOnThermal,
      barcodeEnabled: b.enabled,
      barcodeDefaultType: b.defaultType,
      barcodeAutoGenerateOnNewProduct: b.autoGenerateOnNewProduct,
      barcodeCode128Prefix: b.code128Prefix,
      barcodeLabelSize: b.labelSize,
      barcodeCustomWidthMm: b.customWidthMm,
      barcodeCustomHeightMm: b.customHeightMm,
      barcodeShowName: b.showName,
      barcodeShowPrice: b.showPrice,
      barcodeShowCodeText: b.showCodeText,
      barcodeShowBusinessName: b.showBusinessName,
      barcodeDefaultCopies: b.defaultCopies,
      lowStockAlertsEnabled: defaults.lowStockAlertsEnabled,
      expiryAlertsEnabled: defaults.expiryAlertsEnabled,
      inventoryCapabilities: defaults.effectiveInventoryCapabilities,
      inventoryCapabilitiesCustomized: defaults.inventoryCapabilitiesCustomized,
      bankDetails: const {},
      upiDetails: const {},
      acceptedPayments: const {},
    );
  }

  OnboardingPreferences toOnboardingPreferences({String? restoredLogoPath}) {
    return OnboardingPreferences(
      billingType: billingType,
      businessType: businessType,
      businessCategory: businessCategory,
      isCustomCategory: isCustomCategory,
      isOnboardingCompleted: hasCompletedProfile,
      country: country,
      state: state,
      city: city,
      taxRegistration: taxRegistration,
      taxId: taxId,
      taxPricingMode: taxPricingMode,
      customTaxRate: customTaxRate,
      invoiceLayout: invoiceLayout,
      printPhoneOnInvoice: printPhoneOnInvoice,
      printEmailOnInvoice: printEmailOnInvoice,
      printAddressOnInvoice: printAddressOnInvoice,
      paperSize: paperSize,
      printerInterface: printerInterface,
      printGstBreakdown: printGstBreakdown,
      printQrCode: printQrCode,
      receiptFooter: receiptFooter,
      printCopies: printCopies,
      thermalLayout: thermalLayout,
      logoPath: restoredLogoPath,
      logoShowOnInvoice: logoShowOnInvoice,
      logoShowOnThermal: logoShowOnThermal,
      hasSeenFormatSetupPopup: hasSeenFormatSetupPopup,
      barcodeSettings: BarcodeSettings(
        enabled: barcodeEnabled,
        defaultType: barcodeDefaultType,
        autoGenerateOnNewProduct: barcodeAutoGenerateOnNewProduct,
        code128Prefix: barcodeCode128Prefix,
        labelSize: barcodeLabelSize,
        customWidthMm: barcodeCustomWidthMm,
        customHeightMm: barcodeCustomHeightMm,
        showName: barcodeShowName,
        showPrice: barcodeShowPrice,
        showCodeText: barcodeShowCodeText,
        showBusinessName: barcodeShowBusinessName,
        defaultCopies: barcodeDefaultCopies,
      ),
      language: language,
      lowStockAlertsEnabled: lowStockAlertsEnabled,
      expiryAlertsEnabled: expiryAlertsEnabled,
      inventoryCapabilities: inventoryCapabilities,
      inventoryCapabilitiesCustomized: inventoryCapabilitiesCustomized,
    );
  }
}

class _ParsedProductRow {
  final String uuid;
  final String name;
  final int priceMinor;
  final int? mrpMinor;
  final int? costPriceMinor;
  final String unit;
  final int stockQuantity;
  final int stockMilli;
  final String category;
  final String? subCategory;
  final double gstRate;
  final String? itemCode;
  final String? hsnSac;
  final bool isService;
  final int? durationMinutes;
  final String? specialist;
  final int lowStockThreshold;
  final int lowStockThresholdMilli;
  final int? maxStockLevel;
  final String? shelfLocation;
  final String? description;
  final String? iconEmoji;
  final String? imagePath;
  final DateTime? archivedAt;
  final String? barcode;
  final String? barcodeType;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const _ParsedProductRow({
    required this.uuid,
    required this.name,
    required this.priceMinor,
    required this.mrpMinor,
    required this.costPriceMinor,
    required this.unit,
    required this.stockQuantity,
    required this.stockMilli,
    required this.category,
    required this.subCategory,
    required this.gstRate,
    required this.itemCode,
    required this.hsnSac,
    required this.isService,
    required this.durationMinutes,
    required this.specialist,
    required this.lowStockThreshold,
    required this.lowStockThresholdMilli,
    required this.maxStockLevel,
    required this.shelfLocation,
    required this.description,
    required this.iconEmoji,
    required this.imagePath,
    required this.archivedAt,
    required this.barcode,
    required this.barcodeType,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });
}

class _ParsedProductBatchRow {
  final int excelRow;
  final String uuid;
  final String productUuid;
  final String batchNumber;
  final DateTime? expiryDate;
  final DateTime? manufacturedDate;
  final int quantityMilli;
  final int? costPriceMinor;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const _ParsedProductBatchRow({
    required this.excelRow,
    required this.uuid,
    required this.productUuid,
    required this.batchNumber,
    required this.expiryDate,
    required this.manufacturedDate,
    required this.quantityMilli,
    required this.costPriceMinor,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });
}

class _ParsedPartyRow {
  final String uuid;
  final String name;
  final String? businessName;
  final String phoneNumber;
  final int balanceMinor;
  final String? businessAddress;
  final String? taxId;
  final String? taxIdType;
  final String? countryCode;
  final String? stateCode;
  final String? email;
  final String? pinCode;
  final String? paymentTerms;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const _ParsedPartyRow({
    required this.uuid,
    required this.name,
    required this.businessName,
    required this.phoneNumber,
    required this.balanceMinor,
    required this.businessAddress,
    required this.taxId,
    required this.taxIdType,
    required this.countryCode,
    required this.stateCode,
    required this.email,
    required this.pinCode,
    required this.paymentTerms,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });
}

class _ParsedInvoiceRow {
  final int excelRow;
  final String uuid;
  final String series;
  final String financialYear;
  final String invoiceNumber;
  final String? partyUuid;
  final String clientName;
  final DateTime invoiceDate;
  final DateTime? dueDate;
  final int subtotalMinor;
  final int discountTotalMinor;
  final int taxTotalMinor;
  final int totalMinor;
  final int amountPaidMinor;
  final String currency;
  final String paymentMethod;
  final String status;
  final String? notes;
  final String businessNameSnapshot;
  final String businessTaxIdSnapshot;
  final String businessAddressSnapshot;
  final String businessPhoneSnapshot;
  final String customerNameSnapshot;
  final String customerPhoneSnapshot;
  final String customerAddressSnapshot;
  final String customerTaxIdSnapshot;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const _ParsedInvoiceRow({
    required this.excelRow,
    required this.uuid,
    required this.series,
    required this.financialYear,
    required this.invoiceNumber,
    required this.partyUuid,
    required this.clientName,
    required this.invoiceDate,
    required this.dueDate,
    required this.subtotalMinor,
    required this.discountTotalMinor,
    required this.taxTotalMinor,
    required this.totalMinor,
    required this.amountPaidMinor,
    required this.currency,
    required this.paymentMethod,
    required this.status,
    required this.notes,
    required this.businessNameSnapshot,
    required this.businessTaxIdSnapshot,
    required this.businessAddressSnapshot,
    required this.businessPhoneSnapshot,
    required this.customerNameSnapshot,
    required this.customerPhoneSnapshot,
    required this.customerAddressSnapshot,
    required this.customerTaxIdSnapshot,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });

  _ParsedInvoiceRow copyWithDerived({
    required int amountPaidMinor,
    required String status,
  }) {
    return _ParsedInvoiceRow(
      excelRow: excelRow,
      uuid: uuid,
      series: series,
      financialYear: financialYear,
      invoiceNumber: invoiceNumber,
      partyUuid: partyUuid,
      clientName: clientName,
      invoiceDate: invoiceDate,
      dueDate: dueDate,
      subtotalMinor: subtotalMinor,
      discountTotalMinor: discountTotalMinor,
      taxTotalMinor: taxTotalMinor,
      totalMinor: totalMinor,
      amountPaidMinor: amountPaidMinor,
      currency: currency,
      paymentMethod: paymentMethod,
      status: status,
      notes: notes,
      businessNameSnapshot: businessNameSnapshot,
      businessTaxIdSnapshot: businessTaxIdSnapshot,
      businessAddressSnapshot: businessAddressSnapshot,
      businessPhoneSnapshot: businessPhoneSnapshot,
      customerNameSnapshot: customerNameSnapshot,
      customerPhoneSnapshot: customerPhoneSnapshot,
      customerAddressSnapshot: customerAddressSnapshot,
      customerTaxIdSnapshot: customerTaxIdSnapshot,
      createdAt: createdAt,
      updatedAt: updatedAt,
      deletedAt: deletedAt,
    );
  }
}

class _ParsedInvoiceItemRow {
  final int excelRow;
  final String uuid;
  final String invoiceUuid;
  final String? productUuid;
  final String descriptionSnapshot;
  final String unitSnapshot;
  final String? hsnSacSnapshot;
  final int quantity;
  final int quantityMilli;
  final bool isService;
  final int unitPriceMinor;
  final int? costPriceMinorSnapshot;
  final String? batchUuid;
  final int discountMinor;
  final double gstRate;
  final int taxAmountMinor;
  final int lineTotalMinor;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const _ParsedInvoiceItemRow({
    required this.excelRow,
    required this.uuid,
    required this.invoiceUuid,
    required this.productUuid,
    required this.descriptionSnapshot,
    required this.unitSnapshot,
    required this.hsnSacSnapshot,
    required this.quantity,
    required this.quantityMilli,
    required this.isService,
    required this.unitPriceMinor,
    required this.costPriceMinorSnapshot,
    required this.batchUuid,
    required this.discountMinor,
    required this.gstRate,
    required this.taxAmountMinor,
    required this.lineTotalMinor,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });
}

class _ParsedPaymentRow {
  final int excelRow;
  final String uuid;
  final String invoiceUuid;
  final String? partyUuid;
  final int amountMinor;
  final String currency;
  final String method;
  final DateTime paidAt;
  final String? reference;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const _ParsedPaymentRow({
    required this.excelRow,
    required this.uuid,
    required this.invoiceUuid,
    required this.partyUuid,
    required this.amountMinor,
    required this.currency,
    required this.method,
    required this.paidAt,
    required this.reference,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });
}

class _ParsedStockMovementRow {
  final int excelRow;
  final String uuid;
  final String productUuid;
  final String? invoiceUuid;
  final int delta;
  final int deltaMilli;
  final String reason;
  final String? reasonCode;
  final int balanceAfter;
  final int balanceAfterMilli;
  final String? batchUuid;
  final int? unitCostMinor;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const _ParsedStockMovementRow({
    required this.excelRow,
    required this.uuid,
    required this.productUuid,
    required this.invoiceUuid,
    required this.delta,
    required this.deltaMilli,
    required this.reason,
    required this.reasonCode,
    required this.balanceAfter,
    required this.balanceAfterMilli,
    required this.batchUuid,
    required this.unitCostMinor,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });
}

class _ParsedQuoteRow {
  final int excelRow;
  final String uuid;
  final String series;
  final String financialYear;
  final String quoteNumber;
  final String? partyUuid;
  final String clientName;
  final DateTime quoteDate;
  final DateTime? validUntil;
  final int subtotalMinor;
  final int discountTotalMinor;
  final int taxTotalMinor;
  final int totalMinor;
  final String currency;
  final String status;
  final String? convertedInvoiceUuid;
  final String? notes;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const _ParsedQuoteRow({
    required this.excelRow,
    required this.uuid,
    required this.series,
    required this.financialYear,
    required this.quoteNumber,
    required this.partyUuid,
    required this.clientName,
    required this.quoteDate,
    required this.validUntil,
    required this.subtotalMinor,
    required this.discountTotalMinor,
    required this.taxTotalMinor,
    required this.totalMinor,
    required this.currency,
    required this.status,
    required this.convertedInvoiceUuid,
    required this.notes,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });
}

class _ParsedQuoteItemRow {
  final int excelRow;
  final String uuid;
  final String quoteUuid;
  final String? productUuid;
  final String descriptionSnapshot;
  final String unitSnapshot;
  final int quantity;
  final int unitPriceMinor;
  final double gstRate;
  final int lineTotalMinor;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const _ParsedQuoteItemRow({
    required this.excelRow,
    required this.uuid,
    required this.quoteUuid,
    required this.productUuid,
    required this.descriptionSnapshot,
    required this.unitSnapshot,
    required this.quantity,
    required this.unitPriceMinor,
    required this.gstRate,
    required this.lineTotalMinor,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });
}

class _ParsedDocumentSeriesRow {
  final String uuid;
  final String series;
  final String financialYear;
  final int lastNumber;
  final DateTime createdAt;
  final DateTime updatedAt;
  final DateTime? deletedAt;

  const _ParsedDocumentSeriesRow({
    required this.uuid,
    required this.series,
    required this.financialYear,
    required this.lastNumber,
    required this.createdAt,
    required this.updatedAt,
    required this.deletedAt,
  });
}
