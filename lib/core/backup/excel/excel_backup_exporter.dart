import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../features/account/data/datasources/account_local_datasource.dart';
import '../../../features/account/data/datasources/preferences_local_datasource.dart';
import '../../../features/account/domain/entities/onboarding_preferences.dart';
import '../../../features/account/domain/entities/user_profile.dart';
import '../../database/app_database.dart';
import '../../security/pin_hasher.dart';
import '../../services/app_info_service.dart';
import '../../tax/tax_rules_catalog.dart';
import 'excel_backup_codecs.dart';
import 'excel_backup_schema.dart';
import 'ooxml_workbook.dart';

/// Result returned by [ExcelBackupExporter.exportBytes].
class ExcelBackupExportResult {
  final Uint8List bytes;
  final String fileName;
  final DateTime exportedAtUtc;
  final String businessName;
  final int schemaVersion;
  final Map<String, int> sheetRowCounts;
  final int totalRecordCount;
  final String sha256Hex;

  const ExcelBackupExportResult({
    required this.bytes,
    required this.fileName,
    required this.exportedAtUtc,
    required this.businessName,
    required this.schemaVersion,
    required this.sheetRowCounts,
    required this.totalRecordCount,
    required this.sha256Hex,
  });
}

/// Pure isolate-sendable business key/value entry.
class ExcelBusinessEntry {
  final String key;
  final Object? value;
  final OoxmlCellKind kind;

  const ExcelBusinessEntry._(this.key, this.value, this.kind);

  const ExcelBusinessEntry.text(String key, String value)
      : this._(key, value, OoxmlCellKind.text);

  const ExcelBusinessEntry.boolean(String key, bool value)
      : this._(key, value, OoxmlCellKind.boolean);

  const ExcelBusinessEntry.integer(String key, int value)
      : this._(key, value, OoxmlCellKind.integer);

  const ExcelBusinessEntry.decimal(String key, double value)
      : this._(key, value, OoxmlCellKind.decimal);
}

/// Isolate-sendable snapshot captured inside a single consistent SQLite
/// read transaction.
class ExcelBackupSnapshot {
  final String appVersion;
  final int schemaVersion;
  final DateTime exportedAtUtc;
  final DateTime localDate;
  final String businessName;
  final String businessCurrency;
  final List<ExcelBusinessEntry> businessEntries;
  final Uint8List? rawLogoBytes;
  final List<ProductEntry> products;
  final List<ProductBatchEntry> productBatches;
  final List<PartyEntry> parties;
  final List<InvoiceEntry> invoices;
  final List<InvoiceItemEntry> invoiceItems;
  final List<PaymentEntry> payments;
  final List<StockMovementEntry> stockMovements;
  final List<QuoteEntry> quotes;
  final List<QuoteItemEntry> quoteItems;
  final List<DocumentSeriesEntry> documentSeries;

  const ExcelBackupSnapshot({
    required this.appVersion,
    required this.schemaVersion,
    required this.exportedAtUtc,
    required this.localDate,
    required this.businessName,
    required this.businessCurrency,
    required this.businessEntries,
    required this.rawLogoBytes,
    required this.products,
    required this.productBatches,
    required this.parties,
    required this.invoices,
    required this.invoiceItems,
    required this.payments,
    required this.stockMovements,
    required this.quotes,
    required this.quoteItems,
    required this.documentSeries,
  });
}

/// Pure-Dart full-snapshot Excel (`.xlsx`) exporter.
///
/// Reads all Drift tables inside ONE read transaction in 1,000-row pages,
/// builds the `.xlsx` workbook inside a background isolate (`Isolate.run`),
/// and re-opens the encoded bytes in memory to verify `Info` row counts before
/// anything is returned or written to disk.
class ExcelBackupExporter {
  static const int pageSize = 1000;

  final Future<AppDatabase> Function() getDatabase;
  final Future<SharedPreferences> Function() getSharedPreferences;
  final String Function() getAppVersion;
  final DateTime Function() clock;
  final bool useIsolate;

  /// Optional test hook allowing verification tests to inject mutated bytes
  /// before the mandatory re-open row-count validation runs.
  final Uint8List Function(Uint8List builtBytes)? postBuildBytesTransform;

  ExcelBackupExporter({
    required this.getDatabase,
    Future<SharedPreferences> Function()? getSharedPreferences,
    String Function()? getAppVersion,
    DateTime Function()? clock,
    this.useIsolate = true,
    this.postBuildBytesTransform,
  })  : getSharedPreferences =
            getSharedPreferences ?? SharedPreferences.getInstance,
        getAppVersion = getAppVersion ?? _defaultAppVersion,
        clock = clock ?? DateTime.now;

  static String _defaultAppVersion() {
    final info = AppInfoService.instance;
    return '${info.version}+${info.buildNumber}';
  }

  /// Captures a consistent snapshot and encodes/verifies the `.xlsx` bytes.
  Future<ExcelBackupExportResult> exportBytes() async {
    final snapshot = await _captureConsistentSnapshot();
    final buildInput = (
      snapshot: snapshot,
      transform: postBuildBytesTransform,
    );

    final built = useIsolate && postBuildBytesTransform == null
        ? await Isolate.run(() => _buildAndVerifyInIsolate(snapshot))
        : _buildAndVerifyInIsolate(
            buildInput.snapshot,
            transform: buildInput.transform,
          );

    final fileName = BackupFileName.build(
      businessName: snapshot.businessName,
      date: snapshot.localDate,
    );

    return ExcelBackupExportResult(
      bytes: built.bytes,
      fileName: fileName,
      exportedAtUtc: snapshot.exportedAtUtc,
      businessName: snapshot.businessName,
      schemaVersion: snapshot.schemaVersion,
      sheetRowCounts: built.sheetRowCounts,
      totalRecordCount: built.totalRecordCount,
      sha256Hex: built.sha256Hex,
    );
  }

  Future<ExcelBackupSnapshot> _captureConsistentSnapshot() async {
    final nowLocal = clock();
    final nowUtc = nowLocal.toUtc();
    final db = await getDatabase();
    final prefs = await getSharedPreferences();

    final prefDs = PreferencesLocalDataSourceImpl(prefs);
    final accountDs = AccountLocalDataSource(
      sharedPreferences: prefs,
      preferencesDataSource: prefDs,
    );

    final profile = await accountDs.getUserProfile();
    final onboardingPrefs = await prefDs.getPreferences();
    final onboardingStep = await prefDs.getOnboardingStep();
    final bankDetails = await prefDs.getBankDetails();
    final upiDetails = await prefDs.getUpiDetails();
    final acceptedPayments = await prefDs.getAcceptedPayments();

    Uint8List? rawLogoBytes;
    final logoPath = onboardingPrefs.logoPath?.trim() ?? '';
    if (logoPath.isNotEmpty) {
      final logoFile = File(logoPath);
      if (await logoFile.exists()) {
        final bytes = await logoFile.readAsBytes();
        if (bytes.isNotEmpty) {
          rawLogoBytes = bytes;
        }
      }
    }

    final resolvedBusinessName = profile.storeName.trim().isNotEmpty
        ? profile.storeName.trim()
        : (profile.name.trim().isNotEmpty ? profile.name.trim() : 'Store');
    final businessCurrency =
        TaxRulesCatalog.resolveCurrencyForCountry(onboardingPrefs.country);

    final businessEntries = _buildBusinessEntries(
      profile: profile,
      prefs: onboardingPrefs,
      onboardingStep: onboardingStep,
      bankDetails: bankDetails,
      upiDetails: upiDetails,
      acceptedPayments: acceptedPayments,
    );

    late List<ProductEntry> products;
    late List<ProductBatchEntry> productBatches;
    late List<PartyEntry> parties;
    late List<InvoiceEntry> invoices;
    late List<InvoiceItemEntry> invoiceItems;
    late List<PaymentEntry> payments;
    late List<StockMovementEntry> stockMovements;
    late List<QuoteEntry> quotes;
    late List<QuoteItemEntry> quoteItems;
    late List<DocumentSeriesEntry> documentSeries;

    // Consistent snapshot across all tables inside ONE read transaction,
    // fetched in pages of 1,000 rows (including soft-deleted rows).
    await db.transaction(() async {
      products = await _readTablePaged<ProductEntry>(
        pageFetcher: (offset) => (db.select(db.products)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(pageSize, offset: offset))
            .get(),
      );
      productBatches = await _readTablePaged<ProductBatchEntry>(
        pageFetcher: (offset) => (db.select(db.productBatches)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(pageSize, offset: offset))
            .get(),
      );
      parties = await _readTablePaged<PartyEntry>(
        pageFetcher: (offset) => (db.select(db.parties)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(pageSize, offset: offset))
            .get(),
      );
      invoices = await _readTablePaged<InvoiceEntry>(
        pageFetcher: (offset) => (db.select(db.invoices)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(pageSize, offset: offset))
            .get(),
      );
      invoiceItems = await _readTablePaged<InvoiceItemEntry>(
        pageFetcher: (offset) => (db.select(db.invoiceItems)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(pageSize, offset: offset))
            .get(),
      );
      payments = await _readTablePaged<PaymentEntry>(
        pageFetcher: (offset) => (db.select(db.payments)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(pageSize, offset: offset))
            .get(),
      );
      stockMovements = await _readTablePaged<StockMovementEntry>(
        pageFetcher: (offset) => (db.select(db.stockMovements)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(pageSize, offset: offset))
            .get(),
      );
      quotes = await _readTablePaged<QuoteEntry>(
        pageFetcher: (offset) => (db.select(db.quotes)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(pageSize, offset: offset))
            .get(),
      );
      quoteItems = await _readTablePaged<QuoteItemEntry>(
        pageFetcher: (offset) => (db.select(db.quoteItems)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(pageSize, offset: offset))
            .get(),
      );
      documentSeries = await _readTablePaged<DocumentSeriesEntry>(
        pageFetcher: (offset) => (db.select(db.documentSeries)
              ..orderBy([(t) => OrderingTerm.asc(t.id)])
              ..limit(pageSize, offset: offset))
            .get(),
      );
    });

    return ExcelBackupSnapshot(
      appVersion: getAppVersion(),
      schemaVersion: db.schemaVersion,
      exportedAtUtc: nowUtc,
      localDate: nowLocal,
      businessName: resolvedBusinessName,
      businessCurrency: businessCurrency,
      businessEntries: businessEntries,
      rawLogoBytes: rawLogoBytes,
      products: products,
      productBatches: productBatches,
      parties: parties,
      invoices: invoices,
      invoiceItems: invoiceItems,
      payments: payments,
      stockMovements: stockMovements,
      quotes: quotes,
      quoteItems: quoteItems,
      documentSeries: documentSeries,
    );
  }

  static Future<List<T>> _readTablePaged<T>({
    required Future<List<T>> Function(int offset) pageFetcher,
  }) async {
    final all = <T>[];
    var offset = 0;
    while (true) {
      final page = await pageFetcher(offset);
      all.addAll(page);
      if (page.length < pageSize) break;
      offset += page.length;
    }
    return all;
  }

  static List<ExcelBusinessEntry> _buildBusinessEntries({
    required UserProfile profile,
    required OnboardingPreferences prefs,
    required OnboardingStep? onboardingStep,
    required Map<String, String> bankDetails,
    required Map<String, dynamic> upiDetails,
    required Map<String, bool> acceptedPayments,
  }) {
    final rawEntries = <ExcelBusinessEntry>[
      // Profile
      ExcelBusinessEntry.text('profile.name', profile.name),
      ExcelBusinessEntry.text('profile.storeName', profile.storeName),
      ExcelBusinessEntry.text('profile.initials', profile.initials),
      ExcelBusinessEntry.text('profile.phoneNumber', profile.phoneNumber),
      ExcelBusinessEntry.text('profile.email', profile.email),
      ExcelBusinessEntry.text('profile.gstin', profile.gstin),
      ExcelBusinessEntry.text('profile.address', profile.address),
      ExcelBusinessEntry.text('profile.upiId', profile.upiId),
      ExcelBusinessEntry.text('profile.domain', profile.domain),
      ExcelBusinessEntry.text('profile.role', profile.role),
      ExcelBusinessEntry.text(
        'profile.additionalPhoneNumbersJson',
        jsonEncode(profile.additionalPhoneNumbers),
      ),

      // Business & Onboarding
      ExcelBusinessEntry.text('business.type', prefs.businessType.name),
      ExcelBusinessEntry.text('business.category', prefs.businessCategory),
      ExcelBusinessEntry.boolean(
        'business.isCustomCategory',
        prefs.isCustomCategory,
      ),
      ExcelBusinessEntry.text('business.language', prefs.language),
      ExcelBusinessEntry.boolean(
        'onboarding.isCompleted',
        prefs.isOnboardingCompleted,
      ),
      if (onboardingStep != null)
        ExcelBusinessEntry.text('onboarding.step', onboardingStep.name),
      ExcelBusinessEntry.boolean(
        'onboarding.hasSeenFormatSetupPopup',
        prefs.hasSeenFormatSetupPopup,
      ),

      // Tax & Location
      ExcelBusinessEntry.text('tax.country', prefs.country),
      ExcelBusinessEntry.text('tax.state', prefs.state),
      ExcelBusinessEntry.text('tax.city', prefs.city),
      ExcelBusinessEntry.text('tax.registration', prefs.taxRegistration),
      ExcelBusinessEntry.text('tax.id', prefs.taxId),
      ExcelBusinessEntry.text('tax.pricingMode', prefs.taxPricingMode),
      if (prefs.customTaxRate != null)
        ExcelBusinessEntry.decimal('tax.customRate', prefs.customTaxRate!),

      // Invoice layout & printing
      ExcelBusinessEntry.text('invoice.layout', prefs.invoiceLayout),
      ExcelBusinessEntry.boolean(
        'invoice.printPhone',
        prefs.printPhoneOnInvoice,
      ),
      ExcelBusinessEntry.boolean(
        'invoice.printEmail',
        prefs.printEmailOnInvoice,
      ),
      ExcelBusinessEntry.boolean(
        'invoice.printAddress',
        prefs.printAddressOnInvoice,
      ),
      ExcelBusinessEntry.text('printing.billingType', prefs.billingType.name),
      ExcelBusinessEntry.text('printing.paperSize', prefs.paperSize),
      ExcelBusinessEntry.text('printing.interface', prefs.printerInterface),
      ExcelBusinessEntry.boolean(
        'printing.printGstBreakdown',
        prefs.printGstBreakdown,
      ),
      ExcelBusinessEntry.boolean('printing.printQrCode', prefs.printQrCode),
      ExcelBusinessEntry.text('printing.receiptFooter', prefs.receiptFooter),
      ExcelBusinessEntry.integer('printing.printCopies', prefs.printCopies),
      ExcelBusinessEntry.text('printing.thermalLayout', prefs.thermalLayout),
      ExcelBusinessEntry.boolean('logo.showOnInvoice', prefs.logoShowOnInvoice),
      ExcelBusinessEntry.boolean('logo.showOnThermal', prefs.logoShowOnThermal),

      // Barcode settings
      ExcelBusinessEntry.boolean('barcode.enabled', prefs.barcodeSettings.enabled),
      ExcelBusinessEntry.text(
        'barcode.defaultType',
        prefs.barcodeSettings.defaultType.storageKey,
      ),
      ExcelBusinessEntry.boolean(
        'barcode.autoGenerateOnNewProduct',
        prefs.barcodeSettings.autoGenerateOnNewProduct,
      ),
      ExcelBusinessEntry.text(
        'barcode.code128Prefix',
        prefs.barcodeSettings.code128Prefix,
      ),
      ExcelBusinessEntry.text(
        'barcode.labelSize',
        prefs.barcodeSettings.labelSize.name,
      ),
      ExcelBusinessEntry.decimal(
        'barcode.customWidthMm',
        prefs.barcodeSettings.customWidthMm,
      ),
      ExcelBusinessEntry.decimal(
        'barcode.customHeightMm',
        prefs.barcodeSettings.customHeightMm,
      ),
      ExcelBusinessEntry.boolean(
        'barcode.showName',
        prefs.barcodeSettings.showName,
      ),
      ExcelBusinessEntry.boolean(
        'barcode.showPrice',
        prefs.barcodeSettings.showPrice,
      ),
      ExcelBusinessEntry.boolean(
        'barcode.showCodeText',
        prefs.barcodeSettings.showCodeText,
      ),
      ExcelBusinessEntry.boolean(
        'barcode.showBusinessName',
        prefs.barcodeSettings.showBusinessName,
      ),
      ExcelBusinessEntry.integer(
        'barcode.defaultCopies',
        prefs.barcodeSettings.defaultCopies,
      ),
      ExcelBusinessEntry.boolean(
        'notifications.lowStockAlerts',
        prefs.lowStockAlertsEnabled,
      ),
      ExcelBusinessEntry.boolean(
        'notifications.expiryAlerts',
        prefs.expiryAlertsEnabled,
      ),
      ExcelBusinessEntry.boolean(
        'inventory.customized',
        prefs.inventoryCapabilitiesCustomized,
      ),
      ExcelBusinessEntry.boolean(
        'inventory.trackInventory',
        prefs.effectiveInventoryCapabilities.trackInventory,
      ),
      ExcelBusinessEntry.boolean(
        'inventory.trackCostAndMargin',
        prefs.effectiveInventoryCapabilities.trackCostAndMargin,
      ),
      ExcelBusinessEntry.boolean(
        'inventory.trackExpiryAndBatches',
        prefs.effectiveInventoryCapabilities.trackExpiryAndBatches,
      ),
      ExcelBusinessEntry.boolean(
        'inventory.allowFractionalQuantities',
        prefs.effectiveInventoryCapabilities.allowFractionalQuantities,
      ),
      ExcelBusinessEntry.boolean(
        'inventory.structuredShrinkageReasons',
        prefs.effectiveInventoryCapabilities.structuredShrinkageReasons,
      ),
      ExcelBusinessEntry.boolean(
        'inventory.enableCycleCountAndShelfLocation',
        prefs.effectiveInventoryCapabilities.enableCycleCountAndShelfLocation,
      ),
      ExcelBusinessEntry.integer(
        'inventory.expiryAlertDays',
        prefs.effectiveInventoryCapabilities.expiryAlertDays,
      ),
    ];

    // Bank details (sorted keys for deterministic output)
    final bankKeys = bankDetails.keys.toList()..sort();
    for (final k in bankKeys) {
      rawEntries.add(ExcelBusinessEntry.text('bank.$k', bankDetails[k]!));
    }

    // UPI details
    final upiKeys = upiDetails.keys.toList()..sort();
    for (final k in upiKeys) {
      final v = upiDetails[k];
      if (v is bool) {
        rawEntries.add(ExcelBusinessEntry.boolean('upi.$k', v));
      } else if (v != null) {
        rawEntries.add(ExcelBusinessEntry.text('upi.$k', v.toString()));
      }
    }

    // Accepted payments
    final paymentKeys = acceptedPayments.keys.toList()..sort();
    for (final k in paymentKeys) {
      rawEntries.add(
        ExcelBusinessEntry.boolean('payments.$k', acceptedPayments[k] == true),
      );
    }

    return rawEntries
        .where(
          (e) =>
              !ExcelBackupSchema.forbiddenSecretOrDeviceKeys.contains(e.key),
        )
        .toList(growable: false);
  }

  static ({
    Uint8List bytes,
    Map<String, int> sheetRowCounts,
    int totalRecordCount,
    String sha256Hex,
  }) _buildAndVerifyInIsolate(
    ExcelBackupSnapshot snapshot, {
    Uint8List Function(Uint8List builtBytes)? transform,
  }) {
    // 1. Build ID -> UUID lookup maps across all rows (including soft-deleted)
    final productUuidById = <String, String>{
      for (final p in snapshot.products) p.id: p.uuid,
    };
    final batchUuidById = <String, String>{
      for (final b in snapshot.productBatches) b.id: b.uuid,
    };
    final partyUuidById = <String, String>{
      for (final p in snapshot.parties) p.id: p.uuid,
    };
    final invoiceUuidById = <String, String>{
      for (final inv in snapshot.invoices) inv.id: inv.uuid,
    };
    final invoiceCurrencyById = <String, String>{
      for (final inv in snapshot.invoices) inv.id: inv.currency,
    };
    final quoteUuidById = <String, String>{
      for (final q in snapshot.quotes) q.id: q.uuid,
    };
    final quoteCurrencyById = <String, String>{
      for (final q in snapshot.quotes) q.id: q.currency,
    };

    // 2. Build Business sheet
    final businessRows = snapshot.businessEntries
        .map<List<OoxmlCell?>>((entry) {
          final OoxmlCell valCell = switch (entry.kind) {
            OoxmlCellKind.text =>
              OoxmlCell.text((entry.value ?? '').toString()),
            OoxmlCellKind.boolean => OoxmlCell.boolean(entry.value == true),
            OoxmlCellKind.integer =>
              OoxmlCell.integer((entry.value as num).toInt()),
            OoxmlCellKind.decimal =>
              OoxmlCell.decimal((entry.value as num).toDouble()),
            OoxmlCellKind.money =>
              OoxmlCell.money((entry.value as num).toDouble()),
            OoxmlCellKind.excelDate =>
              OoxmlCell.excelDate((entry.value as num).toDouble()),
          };
          return [OoxmlCell.text(entry.key), valCell];
        })
        .toList(growable: false);

    // 3. Build _Assets sheet (downscaled logo split into <=30,000 char chunks)
    final assetRows = <List<OoxmlCell?>>[];
    if (snapshot.rawLogoBytes != null && snapshot.rawLogoBytes!.isNotEmpty) {
      final prepared = LogoAssetCodec.prepareLogoForBackup(snapshot.rawLogoBytes!);
      if (prepared != null) {
        final chunks = LogoAssetCodec.chunkBase64(prepared.bytes);
        for (var i = 0; i < chunks.length; i++) {
          assetRows.add([
            const OoxmlCell.text('logo'),
            OoxmlCell.text(prepared.mimeType),
            OoxmlCell.integer(i),
            OoxmlCell.integer(chunks.length),
            OoxmlCell.text(chunks[i]),
          ]);
        }
      }
    }

    // 4. Build Drift table sheets
    final bizCurr = snapshot.businessCurrency;

    final productRows = snapshot.products.map<List<OoxmlCell?>>((p) {
      return [
        OoxmlCell.text(p.uuid),
        OoxmlCell.text(p.name),
        OoxmlCell.money(ExcelMoneyCodec.toMajor(p.priceMinor, currency: bizCurr)),
        p.mrpMinor != null
            ? OoxmlCell.money(
                ExcelMoneyCodec.toMajor(p.mrpMinor!, currency: bizCurr),
              )
            : null,
        p.costPriceMinor != null
            ? OoxmlCell.money(
                ExcelMoneyCodec.toMajor(p.costPriceMinor!, currency: bizCurr),
              )
            : null,
        OoxmlCell.text(p.unit),
        OoxmlCell.integer(p.stockQuantity),
        p.stockMilli != null ? OoxmlCell.integer(p.stockMilli!) : null,
        OoxmlCell.text(p.category),
        p.subCategory != null ? OoxmlCell.text(p.subCategory!) : null,
        OoxmlCell.decimal(p.gstRate),
        p.itemCode != null ? OoxmlCell.text(p.itemCode!) : null,
        p.hsnSac != null ? OoxmlCell.text(p.hsnSac!) : null,
        OoxmlCell.boolean(p.isService),
        p.durationMinutes != null ? OoxmlCell.integer(p.durationMinutes!) : null,
        p.specialist != null ? OoxmlCell.text(p.specialist!) : null,
        OoxmlCell.integer(p.lowStockThreshold),
        p.lowStockThresholdMilli != null
            ? OoxmlCell.integer(p.lowStockThresholdMilli!)
            : null,
        p.maxStockLevel != null ? OoxmlCell.integer(p.maxStockLevel!) : null,
        p.shelfLocation != null ? OoxmlCell.text(p.shelfLocation!) : null,
        p.description != null ? OoxmlCell.text(p.description!) : null,
        p.iconEmoji != null ? OoxmlCell.text(p.iconEmoji!) : null,
        p.imagePath != null ? OoxmlCell.text(p.imagePath!) : null,
        p.archivedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(p.archivedAt!))
            : null,
        p.barcode != null ? OoxmlCell.text(p.barcode!) : null,
        p.barcodeType != null ? OoxmlCell.text(p.barcodeType!) : null,
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(p.createdAt)),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(p.updatedAt)),
        p.deletedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(p.deletedAt!))
            : null,
      ];
    }).toList(growable: false);

    final productBatchRows =
        snapshot.productBatches.map<List<OoxmlCell?>>((b) {
      final productUuid =
          _requireUuid(productUuidById, b.productId, 'ProductBatches.productId');
      return [
        OoxmlCell.text(b.uuid),
        OoxmlCell.text(productUuid),
        OoxmlCell.text(b.batchNumber),
        b.expiryDate != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(b.expiryDate!))
            : null,
        b.manufacturedDate != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(b.manufacturedDate!))
            : null,
        OoxmlCell.integer(b.quantityMilli),
        b.costPriceMinor != null
            ? OoxmlCell.money(
                ExcelMoneyCodec.toMajor(b.costPriceMinor!, currency: bizCurr),
              )
            : null,
        b.notes != null ? OoxmlCell.text(b.notes!) : null,
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(b.createdAt)),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(b.updatedAt)),
        b.deletedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(b.deletedAt!))
            : null,
      ];
    }).toList(growable: false);

    final partyRows = snapshot.parties.map<List<OoxmlCell?>>((p) {
      return [
        OoxmlCell.text(p.uuid),
        OoxmlCell.text(p.name),
        p.businessName != null ? OoxmlCell.text(p.businessName!) : null,
        OoxmlCell.text(p.phoneNumber),
        OoxmlCell.money(
          ExcelMoneyCodec.toMajor(p.balanceMinor, currency: bizCurr),
        ),
        p.businessAddress != null ? OoxmlCell.text(p.businessAddress!) : null,
        p.taxId != null ? OoxmlCell.text(p.taxId!) : null,
        p.taxIdType != null ? OoxmlCell.text(p.taxIdType!) : null,
        p.countryCode != null ? OoxmlCell.text(p.countryCode!) : null,
        p.stateCode != null ? OoxmlCell.text(p.stateCode!) : null,
        p.email != null ? OoxmlCell.text(p.email!) : null,
        p.pinCode != null ? OoxmlCell.text(p.pinCode!) : null,
        p.paymentTerms != null ? OoxmlCell.text(p.paymentTerms!) : null,
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(p.createdAt)),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(p.updatedAt)),
        p.deletedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(p.deletedAt!))
            : null,
      ];
    }).toList(growable: false);

    final invoiceRows = snapshot.invoices.map<List<OoxmlCell?>>((inv) {
      final partyUuid =
          inv.partyId != null ? _requireUuid(partyUuidById, inv.partyId!, 'Invoices.partyId') : null;
      final c = inv.currency;
      return [
        OoxmlCell.text(inv.uuid),
        OoxmlCell.text(inv.series),
        OoxmlCell.text(inv.financialYear),
        OoxmlCell.text(inv.invoiceNumber),
        partyUuid != null ? OoxmlCell.text(partyUuid) : null,
        OoxmlCell.text(inv.clientName),
        OoxmlCell.excelDate(ExcelDateCodec.toExcelSerial(inv.invoiceDate)),
        inv.dueDate != null
            ? OoxmlCell.excelDate(ExcelDateCodec.toExcelSerial(inv.dueDate!))
            : null,
        OoxmlCell.money(ExcelMoneyCodec.toMajor(inv.subtotalMinor, currency: c)),
        OoxmlCell.money(
          ExcelMoneyCodec.toMajor(inv.discountTotalMinor, currency: c),
        ),
        OoxmlCell.money(ExcelMoneyCodec.toMajor(inv.taxTotalMinor, currency: c)),
        OoxmlCell.money(ExcelMoneyCodec.toMajor(inv.totalMinor, currency: c)),
        OoxmlCell.money(
          ExcelMoneyCodec.toMajor(inv.amountPaidMinor, currency: c),
        ),
        OoxmlCell.text(c),
        OoxmlCell.text(inv.paymentMethod),
        OoxmlCell.text(inv.status),
        inv.notes != null ? OoxmlCell.text(inv.notes!) : null,
        OoxmlCell.text(inv.businessNameSnapshot),
        OoxmlCell.text(inv.businessTaxIdSnapshot),
        OoxmlCell.text(inv.businessAddressSnapshot),
        OoxmlCell.text(inv.businessPhoneSnapshot),
        OoxmlCell.text(inv.customerNameSnapshot),
        OoxmlCell.text(inv.customerPhoneSnapshot),
        OoxmlCell.text(inv.customerAddressSnapshot),
        OoxmlCell.text(inv.customerTaxIdSnapshot),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(inv.createdAt)),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(inv.updatedAt)),
        inv.deletedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(inv.deletedAt!))
            : null,
      ];
    }).toList(growable: false);

    final invoiceItemRows = snapshot.invoiceItems.map<List<OoxmlCell?>>((item) {
      final invoiceUuid =
          _requireUuid(invoiceUuidById, item.invoiceId, 'InvoiceItems.invoiceId');
      final productUuid = item.productId != null
          ? _requireUuid(productUuidById, item.productId!, 'InvoiceItems.productId')
          : null;
      final batchUuid = item.batchId != null
          ? _requireUuid(batchUuidById, item.batchId!, 'InvoiceItems.batchId')
          : null;
      final c = invoiceCurrencyById[item.invoiceId] ?? bizCurr;
      return [
        OoxmlCell.text(item.uuid),
        OoxmlCell.text(invoiceUuid),
        productUuid != null ? OoxmlCell.text(productUuid) : null,
        OoxmlCell.text(item.descriptionSnapshot),
        OoxmlCell.text(item.unitSnapshot),
        item.hsnSacSnapshot != null
            ? OoxmlCell.text(item.hsnSacSnapshot!)
            : null,
        OoxmlCell.integer(item.quantity),
        item.quantityMilli != null ? OoxmlCell.integer(item.quantityMilli!) : null,
        OoxmlCell.boolean(item.isService),
        OoxmlCell.money(
          ExcelMoneyCodec.toMajor(item.unitPriceMinor, currency: c),
        ),
        item.costPriceMinorSnapshot != null
            ? OoxmlCell.money(
                ExcelMoneyCodec.toMajor(item.costPriceMinorSnapshot!, currency: c),
              )
            : null,
        batchUuid != null ? OoxmlCell.text(batchUuid) : null,
        OoxmlCell.money(
          ExcelMoneyCodec.toMajor(item.discountMinor, currency: c),
        ),
        OoxmlCell.decimal(item.gstRate),
        OoxmlCell.money(
          ExcelMoneyCodec.toMajor(item.taxAmountMinor, currency: c),
        ),
        OoxmlCell.money(
          ExcelMoneyCodec.toMajor(item.lineTotalMinor, currency: c),
        ),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(item.createdAt)),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(item.updatedAt)),
        item.deletedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(item.deletedAt!))
            : null,
      ];
    }).toList(growable: false);

    final paymentRows = snapshot.payments.map<List<OoxmlCell?>>((pay) {
      final invoiceUuid =
          _requireUuid(invoiceUuidById, pay.invoiceId, 'Payments.invoiceId');
      final partyUuid = pay.partyId != null
          ? _requireUuid(partyUuidById, pay.partyId!, 'Payments.partyId')
          : null;
      final c = pay.currency;
      return [
        OoxmlCell.text(pay.uuid),
        OoxmlCell.text(invoiceUuid),
        partyUuid != null ? OoxmlCell.text(partyUuid) : null,
        OoxmlCell.money(ExcelMoneyCodec.toMajor(pay.amountMinor, currency: c)),
        OoxmlCell.text(c),
        OoxmlCell.text(pay.method),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(pay.paidAt)),
        pay.reference != null ? OoxmlCell.text(pay.reference!) : null,
        pay.notes != null ? OoxmlCell.text(pay.notes!) : null,
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(pay.createdAt)),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(pay.updatedAt)),
        pay.deletedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(pay.deletedAt!))
            : null,
      ];
    }).toList(growable: false);

    final stockMovementRows =
        snapshot.stockMovements.map<List<OoxmlCell?>>((sm) {
      final productUuid =
          _requireUuid(productUuidById, sm.productId, 'StockMovements.productId');
      final invoiceUuid = sm.invoiceId != null
          ? _requireUuid(invoiceUuidById, sm.invoiceId!, 'StockMovements.invoiceId')
          : null;
      final batchUuid = sm.batchId != null
          ? _requireUuid(batchUuidById, sm.batchId!, 'StockMovements.batchId')
          : null;
      return [
        OoxmlCell.text(sm.uuid),
        OoxmlCell.text(productUuid),
        invoiceUuid != null ? OoxmlCell.text(invoiceUuid) : null,
        OoxmlCell.integer(sm.delta),
        sm.deltaMilli != null ? OoxmlCell.integer(sm.deltaMilli!) : null,
        OoxmlCell.text(sm.reason),
        sm.reasonCode != null ? OoxmlCell.text(sm.reasonCode!) : null,
        OoxmlCell.integer(sm.balanceAfter),
        sm.balanceAfterMilli != null
            ? OoxmlCell.integer(sm.balanceAfterMilli!)
            : null,
        batchUuid != null ? OoxmlCell.text(batchUuid) : null,
        sm.unitCostMinor != null
            ? OoxmlCell.money(
                ExcelMoneyCodec.toMajor(sm.unitCostMinor!, currency: bizCurr),
              )
            : null,
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(sm.createdAt)),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(sm.updatedAt)),
        sm.deletedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(sm.deletedAt!))
            : null,
      ];
    }).toList(growable: false);

    final quoteRows = snapshot.quotes.map<List<OoxmlCell?>>((q) {
      final partyUuid = q.partyId != null
          ? _requireUuid(partyUuidById, q.partyId!, 'Quotes.partyId')
          : null;
      final convertedInvoiceUuid = q.convertedInvoiceId != null
          ? _requireUuid(
              invoiceUuidById,
              q.convertedInvoiceId!,
              'Quotes.convertedInvoiceId',
            )
          : null;
      final c = q.currency;
      return [
        OoxmlCell.text(q.uuid),
        OoxmlCell.text(q.series),
        OoxmlCell.text(q.financialYear),
        OoxmlCell.text(q.quoteNumber),
        partyUuid != null ? OoxmlCell.text(partyUuid) : null,
        OoxmlCell.text(q.clientName),
        OoxmlCell.excelDate(ExcelDateCodec.toExcelSerial(q.quoteDate)),
        q.validUntil != null
            ? OoxmlCell.excelDate(ExcelDateCodec.toExcelSerial(q.validUntil!))
            : null,
        OoxmlCell.money(ExcelMoneyCodec.toMajor(q.subtotalMinor, currency: c)),
        OoxmlCell.money(
          ExcelMoneyCodec.toMajor(q.discountTotalMinor, currency: c),
        ),
        OoxmlCell.money(ExcelMoneyCodec.toMajor(q.taxTotalMinor, currency: c)),
        OoxmlCell.money(ExcelMoneyCodec.toMajor(q.totalMinor, currency: c)),
        OoxmlCell.text(c),
        OoxmlCell.text(q.status),
        convertedInvoiceUuid != null
            ? OoxmlCell.text(convertedInvoiceUuid)
            : null,
        q.notes != null ? OoxmlCell.text(q.notes!) : null,
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(q.createdAt)),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(q.updatedAt)),
        q.deletedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(q.deletedAt!))
            : null,
      ];
    }).toList(growable: false);

    final quoteItemRows = snapshot.quoteItems.map<List<OoxmlCell?>>((qi) {
      final quoteUuid =
          _requireUuid(quoteUuidById, qi.quoteId, 'QuoteItems.quoteId');
      final productUuid = qi.productId != null
          ? _requireUuid(productUuidById, qi.productId!, 'QuoteItems.productId')
          : null;
      final c = quoteCurrencyById[qi.quoteId] ?? bizCurr;
      return [
        OoxmlCell.text(qi.uuid),
        OoxmlCell.text(quoteUuid),
        productUuid != null ? OoxmlCell.text(productUuid) : null,
        OoxmlCell.text(qi.descriptionSnapshot),
        OoxmlCell.text(qi.unitSnapshot),
        OoxmlCell.integer(qi.quantity),
        OoxmlCell.money(
          ExcelMoneyCodec.toMajor(qi.unitPriceMinor, currency: c),
        ),
        OoxmlCell.decimal(qi.gstRate),
        OoxmlCell.money(
          ExcelMoneyCodec.toMajor(qi.lineTotalMinor, currency: c),
        ),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(qi.createdAt)),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(qi.updatedAt)),
        qi.deletedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(qi.deletedAt!))
            : null,
      ];
    }).toList(growable: false);

    final seriesRows = snapshot.documentSeries.map<List<OoxmlCell?>>((s) {
      return [
        OoxmlCell.text(s.uuid),
        OoxmlCell.text(s.series),
        OoxmlCell.text(s.financialYear),
        OoxmlCell.integer(s.lastNumber),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(s.createdAt)),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(s.updatedAt)),
        s.deletedAt != null
            ? OoxmlCell.text(ExcelDateCodec.toIsoUtc(s.deletedAt!))
            : null,
      ];
    }).toList(growable: false);

    final dataRowsBySheet = <String, List<List<OoxmlCell?>>>{
      ExcelBackupSchema.businessSheetName: businessRows,
      ExcelBackupSchema.assetsSheetName: assetRows,
      'Products': productRows,
      'ProductBatches': productBatchRows,
      'Parties': partyRows,
      'Invoices': invoiceRows,
      'InvoiceItems': invoiceItemRows,
      'Payments': paymentRows,
      'StockMovements': stockMovementRows,
      'Quotes': quoteRows,
      'QuoteItems': quoteItemRows,
      'DocumentSeries': seriesRows,
    };

    final sheetRowCounts = <String, int>{
      for (final entry in dataRowsBySheet.entries) entry.key: entry.value.length,
    };

    // 5. Build Info sheet with format metadata + row counts per sheet
    final infoRows = <List<OoxmlCell?>>[
      [
        const OoxmlCell.text('format'),
        const OoxmlCell.text(ExcelBackupSchema.formatId),
      ],
      [
        const OoxmlCell.text('formatVersion'),
        const OoxmlCell.integer(ExcelBackupSchema.formatVersion),
      ],
      [
        const OoxmlCell.text('appVersion'),
        OoxmlCell.text(snapshot.appVersion),
      ],
      [
        const OoxmlCell.text('schemaVersion'),
        OoxmlCell.integer(snapshot.schemaVersion),
      ],
      [
        const OoxmlCell.text('exportedAt'),
        OoxmlCell.text(ExcelDateCodec.toIsoUtc(snapshot.exportedAtUtc)),
      ],
      [
        const OoxmlCell.text('businessName'),
        OoxmlCell.text(snapshot.businessName),
      ],
      for (final entry in sheetRowCounts.entries)
        [
          OoxmlCell.text('rows.${entry.key}'),
          OoxmlCell.integer(entry.value),
        ],
    ];

    final sheets = <OoxmlSheetData>[
      OoxmlSheetData(
        name: ExcelBackupSchema.infoSheetName,
        headers: ExcelBackupSchema.infoHeaders,
        rows: infoRows,
      ),
      OoxmlSheetData(
        name: ExcelBackupSchema.businessSheetName,
        headers: ExcelBackupSchema.businessHeaders,
        rows: businessRows,
      ),
      OoxmlSheetData(
        name: ExcelBackupSchema.assetsSheetName,
        headers: ExcelBackupSchema.assetsHeaders,
        rows: assetRows,
        maxColumnWidth: 60.0,
      ),
      for (final schema in ExcelBackupSchema.tableSheets)
        OoxmlSheetData(
          name: schema.sheetName,
          headers: schema.headerNames,
          rows: dataRowsBySheet[schema.sheetName]!,
        ),
    ];

    var bytes = OoxmlWorkbookWriter.write(sheets);
    if (transform != null) {
      bytes = transform(bytes);
    }

    // 6. Mandatory post-build memory verification BEFORE writing to disk:
    // Re-open the encoded bytes and compare every sheet row count with Info.
    _verifyEncodedWorkbook(bytes);

    final shaDigest = PinHasher.sha256(bytes);
    final shaHex =
        shaDigest.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

    final totalRecordCount =
        snapshot.products.length +
        snapshot.productBatches.length +
        snapshot.parties.length +
        snapshot.invoices.length +
        snapshot.invoiceItems.length +
        snapshot.payments.length +
        snapshot.stockMovements.length +
        snapshot.quotes.length +
        snapshot.quoteItems.length +
        snapshot.documentSeries.length;

    return (
      bytes: bytes,
      sheetRowCounts: sheetRowCounts,
      totalRecordCount: totalRecordCount,
      sha256Hex: shaHex,
    );
  }

  static String _requireUuid(
    Map<String, String> lookup,
    String id,
    String fieldName,
  ) {
    final uuid = lookup[id];
    if (uuid == null || uuid.isEmpty) {
      throw StateError('Missing UUID mapping for $fieldName="$id".');
    }
    return uuid;
  }

  static void _verifyEncodedWorkbook(Uint8List bytes) {
    final inspected = OoxmlWorkbookReader.readInfoAndSheetRowCounts(bytes);
    final infoRows = inspected.infoRows;
    if (infoRows.isEmpty) {
      throw StateError('Backup verification failed: Info sheet is missing.');
    }

    final infoMap = <String, Object?>{};
    for (var i = 1; i < infoRows.length; i++) {
      final row = infoRows[i];
      if (row.isEmpty) continue;
      final key = row[0]?.toString();
      if (key != null && key.isNotEmpty) {
        infoMap[key] = row.length > 1 ? row[1] : null;
      }
    }

    if (infoMap['format'] != ExcelBackupSchema.formatId) {
      throw StateError(
        'Backup verification failed: unexpected Info.format=${infoMap['format']}.',
      );
    }

    for (final sheetName in ExcelBackupSchema.allExpectedSheetNames) {
      if (sheetName == ExcelBackupSchema.infoSheetName) continue;
      final actualCount = inspected.dataRowCountsBySheet[sheetName];
      if (actualCount == null) {
        throw StateError(
          'Backup verification failed: missing sheet "$sheetName".',
        );
      }
      final expectedRaw = infoMap['rows.$sheetName'];
      final expectedCount = expectedRaw is int
          ? expectedRaw
          : int.tryParse(expectedRaw?.toString() ?? '');
      if (expectedCount == null || expectedCount != actualCount) {
        throw StateError(
          'Backup verification failed for "$sheetName": '
          'Info says $expectedCount rows, parsed $actualCount rows.',
        );
      }
    }
  }
}
