import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/backup/excel/excel_backup_importer.dart';
import 'package:billx/core/backup/excel/excel_backup_schema.dart';
import 'package:billx/core/backup/excel/ooxml_workbook.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/models/user_profile_model.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;
import 'package:shared_preferences/shared_preferences.dart';

String _detUuid(int group, int index) {
  final g = group.toString().padLeft(8, '0');
  final tail = index.toString().padLeft(12, '0');
  return '$g-0000-4000-8000-$tail';
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 7 Realistic Round-Trip & Edge Cases', () {
    late Directory tempDir;

    setUp(() {
      tempDir = Directory.systemTemp.createTempSync('billx_phase7_roundtrip_');
    });

    tearDown(() {
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    test(
        'realistic full snapshot round-trip (hundreds of products/parties, thousands of invoices/items, quotes, payments, stock, counters, profile, logo & edge cases)',
        () async {
      // Edge values exercised inside the full realistic dataset
      final veryLongDescription = 'Desc-${'X123456789' * 450}'; // >4,500 chars
      const malayalamEmojiText = '☕ ചായപ്പൊടി · മലയാളം ബിൽ 🧾✨ & <xml> "ok"';
      const formulaCustomerName = '=SUM(1,1)';
      const leadingZeroPhone = '0048219001';
      const leadingZeroBarcode = '0001234567890';
      const negativePartyBalanceMinor = -125075; // -1250.75
      const largeAmountMinor = 99999999999; // 999,999,999.99

      SharedPreferences.setMockInitialValues(<String, Object>{
        'billx_is_authenticated': true,
        'billx_last_auth_phone_v1': '+919876543210',
        'billx_pref_thermal_printer_mac': 'AA:BB:CC:DD:EE:FF',
      });
      final srcPrefs = await SharedPreferences.getInstance();
      final srcPrefDs = PreferencesLocalDataSourceImpl(srcPrefs);
      final srcAccountDs = AccountLocalDataSource(
        sharedPreferences: srcPrefs,
        preferencesDataSource: srcPrefDs,
      );

      final logoImg = img.Image(width: 640, height: 640);
      img.fill(logoImg, color: img.ColorRgb8(15, 62, 153));
      final srcLogoFile = File(
        '${tempDir.path}${Platform.pathSeparator}src_logo.png',
      );
      srcLogoFile.writeAsBytesSync(img.encodePng(logoImg));

      await srcAccountDs.updateUserProfile(
        const UserProfileModel(
          id: 'usr_src',
          name: 'Lakshmi Menon ☕',
          storeName: 'Kochi Spice & Electronics 🧾',
          initials: 'LM',
          phoneNumber: leadingZeroPhone,
          email: 'lakshmi@kochispice.in',
          gstin: '32AABCK9999F1Z5',
          address: 'Broadway, Ernakulam, Kerala',
          upiId: 'kochispice@okhdfcbank',
          domain: 'Retail & Billing',
          role: 'Owner',
          additionalPhoneNumbers: ['04842345000', '00919998887776'],
        ),
      );

      await srcPrefDs.savePreferences(
        OnboardingPreferences(
          billingType: BillingType.both,
          businessType: BusinessType.both,
          businessCategory: 'Grocery & Supermarket',
          isCustomCategory: false,
          language: 'മലയാളം',
          country: 'India',
          state: 'Kerala',
          city: 'Kochi',
          taxRegistration: 'GST Regular',
          taxId: '32AABCK9999F1Z5',
          taxPricingMode: 'taxExclusive',
          invoiceLayout: 'detailedGst',
          printPhoneOnInvoice: true,
          printEmailOnInvoice: false,
          printAddressOnInvoice: true,
          paperSize: '80mm',
          printerInterface: 'bluetooth',
          printGstBreakdown: true,
          printQrCode: true,
          receiptFooter: 'നന്ദി! Visit again 🙏',
          printCopies: 2,
          thermalLayout: 'compact',
          logoPath: srcLogoFile.path,
          logoShowOnInvoice: true,
          logoShowOnThermal: false,
          isOnboardingCompleted: true,
          hasSeenFormatSetupPopup: true,
          barcodeSettings: const BarcodeSettings(
            enabled: true,
            defaultType: BarcodeType.ean13,
            autoGenerateOnNewProduct: true,
            code128Prefix: 'KC',
            labelSize: BarcodeLabelSize.size40x30,
            customWidthMm: 50,
            customHeightMm: 25,
            showName: true,
            showPrice: true,
            showCodeText: true,
            showBusinessName: false,
            defaultCopies: 3,
          ),
        ),
      );
      await srcPrefDs.saveBankDetails({
        'holder': 'Kochi Spice Co',
        'bankName': 'State Bank of India',
        'accountNumber': '000987654321',
        'ifsc': 'SBIN0000865',
      });
      await srcPrefDs.saveUpiDetails({
        'upiId': 'kochispice@okhdfcbank',
        'displayName': 'Kochi Spice',
        'showOnInvoices': true,
      });
      await srcPrefDs.saveAcceptedPayments({
        'cash': true,
        'upi': true,
        'card': false,
        'bankTransfer': true,
      });

      final srcDb = AppDatabase(NativeDatabase.memory());
      addTearDown(srcDb.close);

      const productCount = 220;
      const partyCount = 160;
      const invoiceCount = 1200;
      const paymentCount = 600;
      const stockMovementCount = 300;
      const quoteCount = 120;

      final productCompanions = <ProductsCompanion>[];
      for (var i = 0; i < productCount; i++) {
        final isEdge = i == 0;
        final isSoftDeleted = i == productCount - 1;
        productCompanions.add(
          ProductsCompanion(
            id: drift.Value('src-prod-$i'),
            uuid: drift.Value(_detUuid(1, i)),
            name: drift.Value(isEdge ? malayalamEmojiText : 'Item #$i'),
            priceMinor: drift.Value(
              i == 1 ? largeAmountMinor : (1000 + i * 50),
            ),
            mrpMinor: drift.Value(1200 + i * 50),
            unit: const drift.Value('pcs'),
            stockQuantity: drift.Value(50 + (i % 20)),
            category: const drift.Value('General'),
            gstRate: drift.Value(i.isEven ? 18.0 : 5.0),
            barcode: drift.Value(
              isEdge ? leadingZeroBarcode : '89000000${i.toString().padLeft(4, '0')}',
            ),
            barcodeType: const drift.Value('ean13'),
            description: drift.Value(isEdge ? veryLongDescription : 'Note $i'),
            deletedAt: isSoftDeleted
                ? drift.Value(DateTime.utc(2026, 11, 20, 8, 30))
                : const drift.Value.absent(),
          ),
        );
      }

      final partyCompanions = <PartiesCompanion>[];
      for (var i = 0; i < partyCount; i++) {
        partyCompanions.add(
          PartiesCompanion(
            id: drift.Value('src-party-$i'),
            uuid: drift.Value(_detUuid(2, i)),
            name: drift.Value(
              i == 0
                  ? formulaCustomerName
                  : (i == 1 ? malayalamEmojiText : 'Customer $i'),
            ),
            phoneNumber: drift.Value(
              i == 0
                  ? leadingZeroPhone
                  : '09${(10000000 + i).toString().padLeft(8, '0')}',
            ),
            balanceMinor: drift.Value(
              i == 0
                  ? negativePartyBalanceMinor
                  : (i == 1 ? largeAmountMinor : i * 1000),
            ),
            stateCode: const drift.Value('32'),
            pinCode: const drift.Value('682001'),
            deletedAt: i == partyCount - 1
                ? drift.Value(DateTime.utc(2026, 11, 21, 9, 0))
                : const drift.Value.absent(),
          ),
        );
      }

      final invoiceCompanions = <InvoicesCompanion>[];
      final itemCompanions = <InvoiceItemsCompanion>[];
      for (var i = 0; i < invoiceCount; i++) {
        final partyIdx = i % partyCount;
        final isLarge = i == 0;
        final totalMinor = isLarge ? largeAmountMinor : 25000 + i;
        final paidMinor = i % 3 == 0 ? totalMinor : (i % 3 == 1 ? 5000 : 0);
        final status = paidMinor >= totalMinor
            ? 'PAID'
            : (paidMinor > 0 ? 'PARTIALLY_PAID' : 'PENDING');

        invoiceCompanions.add(
          InvoicesCompanion(
            id: drift.Value('src-inv-$i'),
            uuid: drift.Value(_detUuid(3, i)),
            series: const drift.Value('INV'),
            financialYear: const drift.Value('2026-27'),
            invoiceNumber: drift.Value('INV-2026-${(i + 1).toString().padLeft(4, '0')}'),
            partyId: drift.Value('src-party-$partyIdx'),
            clientName: drift.Value(
              partyIdx == 0 ? formulaCustomerName : 'Customer $partyIdx',
            ),
            invoiceDate: drift.Value(DateTime.utc(2026, 12, 1).add(Duration(days: i % 6))),
            dueDate: drift.Value(DateTime.utc(2026, 12, 15)),
            subtotalMinor: drift.Value(totalMinor),
            totalMinor: drift.Value(totalMinor),
            amountPaidMinor: drift.Value(paidMinor),
            currency: const drift.Value('INR'),
            paymentMethod: const drift.Value('UPI'),
            status: drift.Value(status),
            notes: drift.Value(isLarge ? veryLongDescription : 'Inv note $i'),
            deletedAt: i == invoiceCount - 1
                ? drift.Value(DateTime.utc(2026, 12, 2, 10, 0))
                : const drift.Value.absent(),
          ),
        );

        for (var j = 0; j < 2; j++) {
          final prodIdx = (i + j) % productCount;
          final lineIdx = i * 2 + j;
          itemCompanions.add(
            InvoiceItemsCompanion(
              id: drift.Value('src-ii-$lineIdx'),
              uuid: drift.Value(_detUuid(4, lineIdx)),
              invoiceId: drift.Value('src-inv-$i'),
              productId: drift.Value('src-prod-$prodIdx'),
              descriptionSnapshot: drift.Value(
                prodIdx == 0 ? malayalamEmojiText : 'Item #$prodIdx',
              ),
              unitSnapshot: const drift.Value('pcs'),
              quantity: drift.Value(j + 1),
              unitPriceMinor: drift.Value(isLarge ? 50000000000 : 12500),
              gstRate: const drift.Value(18.0),
              taxAmountMinor: const drift.Value(0),
              lineTotalMinor: drift.Value(isLarge ? largeAmountMinor : 12500),
            ),
          );
        }
      }

      final paymentCompanions = <PaymentsCompanion>[];
      for (var i = 0; i < paymentCount; i++) {
        paymentCompanions.add(
          PaymentsCompanion(
            id: drift.Value('src-pay-$i'),
            uuid: drift.Value(_detUuid(5, i)),
            invoiceId: drift.Value('src-inv-$i'),
            partyId: drift.Value('src-party-${i % partyCount}'),
            amountMinor: drift.Value(i == 0 ? largeAmountMinor : 5000 + i),
            currency: const drift.Value('INR'),
            method: const drift.Value('CASH'),
            paidAt: drift.Value(DateTime.utc(2026, 12, 3, 14, i % 60)),
            reference: drift.Value('REF-$i'),
            notes: drift.Value(i == 0 ? malayalamEmojiText : null),
          ),
        );
      }

      final stockCompanions = <StockMovementsCompanion>[];
      for (var i = 0; i < stockMovementCount; i++) {
        final delta = i.isEven ? -(1 + (i % 10)) : (2 + (i % 5));
        stockCompanions.add(
          StockMovementsCompanion(
            id: drift.Value('src-sm-$i'),
            uuid: drift.Value(_detUuid(6, i)),
            productId: drift.Value('src-prod-${i % productCount}'),
            invoiceId: drift.Value('src-inv-$i'),
            delta: drift.Value(delta),
            reason: drift.Value(delta < 0 ? 'SALE' : 'RESTOCK'),
            balanceAfter: drift.Value(40 + i),
          ),
        );
      }

      final quoteCompanions = <QuotesCompanion>[];
      final quoteItemCompanions = <QuoteItemsCompanion>[];
      for (var i = 0; i < quoteCount; i++) {
        quoteCompanions.add(
          QuotesCompanion(
            id: drift.Value('src-qt-$i'),
            uuid: drift.Value(_detUuid(7, i)),
            series: const drift.Value('QT'),
            financialYear: const drift.Value('2026-27'),
            quoteNumber: drift.Value('QT-2026-${(i + 1).toString().padLeft(4, '0')}'),
            partyId: drift.Value('src-party-${i % partyCount}'),
            clientName: drift.Value('Customer ${i % partyCount}'),
            quoteDate: drift.Value(DateTime.utc(2026, 12, 4)),
            subtotalMinor: const drift.Value(15000),
            totalMinor: const drift.Value(15000),
            currency: const drift.Value('INR'),
            status: drift.Value(i == 0 ? 'CONVERTED' : 'SENT'),
            convertedInvoiceId:
                i == 0 ? const drift.Value('src-inv-0') : const drift.Value.absent(),
          ),
        );
        for (var j = 0; j < 2; j++) {
          final qItemIdx = i * 2 + j;
          quoteItemCompanions.add(
            QuoteItemsCompanion(
              id: drift.Value('src-qi-$qItemIdx'),
              uuid: drift.Value(_detUuid(8, qItemIdx)),
              quoteId: drift.Value('src-qt-$i'),
              productId: drift.Value('src-prod-${(i + j) % productCount}'),
              descriptionSnapshot: drift.Value('Quote line $qItemIdx'),
              quantity: const drift.Value(1),
              unitPriceMinor: const drift.Value(7500),
              gstRate: const drift.Value(18.0),
              lineTotalMinor: const drift.Value(7500),
            ),
          );
        }
      }

      final seriesCompanions = <DocumentSeriesCompanion>[
        DocumentSeriesCompanion(
          id: const drift.Value('src-ser-inv'),
          uuid: drift.Value(_detUuid(9, 1)),
          series: const drift.Value('INV'),
          financialYear: const drift.Value('2026-27'),
          lastNumber: const drift.Value(invoiceCount),
        ),
        DocumentSeriesCompanion(
          id: const drift.Value('src-ser-qt'),
          uuid: drift.Value(_detUuid(9, 2)),
          series: const drift.Value('QT'),
          financialYear: const drift.Value('2026-27'),
          lastNumber: const drift.Value(quoteCount),
        ),
        DocumentSeriesCompanion(
          id: const drift.Value('src-ser-barcode'),
          uuid: drift.Value(_detUuid(9, 3)),
          series: const drift.Value('barcode'),
          financialYear: const drift.Value(''),
          lastNumber: const drift.Value(500),
        ),
      ];

      await srcDb.batch((b) {
        b.insertAll(srcDb.products, productCompanions);
        b.insertAll(srcDb.parties, partyCompanions);
        b.insertAll(srcDb.invoices, invoiceCompanions);
        b.insertAll(srcDb.invoiceItems, itemCompanions);
        b.insertAll(srcDb.payments, paymentCompanions);
        b.insertAll(srcDb.stockMovements, stockCompanions);
        b.insertAll(srcDb.quotes, quoteCompanions);
        b.insertAll(srcDb.quoteItems, quoteItemCompanions);
        b.insertAll(srcDb.documentSeries, seriesCompanions);
      });

      final exporter = ExcelBackupExporter(
        getDatabase: () async => srcDb,
        getSharedPreferences: () async => srcPrefs,
        getAppVersion: () => '1.0.0+4',
        clock: () => DateTime(2026, 12, 7, 17, 0),
        useIsolate: true,
      );
      final exportRes = await exporter.exportBytes();

      // Verify formula-like string stayed literal text without <f> formula tags in Parties sheet XML
      final zipArchive = ZipDecoder().decodeBytes(exportRes.bytes);
      final partiesSheetIdx =
          ExcelBackupSchema.allExpectedSheetNames.indexOf('Parties') + 1;
      final partiesEntry = zipArchive.findFile(
        'xl/worksheets/sheet$partiesSheetIdx.xml',
      )!;
      final partiesXml = utf8.decode(partiesEntry.readBytes()!);
      expect(partiesXml.contains('<f>'), isFalse);
      final sstEntry = zipArchive.findFile('xl/sharedStrings.xml')!;
      final sharedStringsXml = utf8.decode(sstEntry.readBytes()!);
      expect(sharedStringsXml.contains('=SUM(1,1)'), isTrue);

      // Fresh clean install environment ("wipe + restore")
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());
      addTearDown(dstDb.close);

      final restoreLogoDir = Directory(
        '${tempDir.path}${Platform.pathSeparator}dst_logos',
      )..createSync();
      final restoreBackupDir = Directory(
        '${tempDir.path}${Platform.pathSeparator}dst_backups',
      )..createSync();

      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        getLogosDirectory: () async => restoreLogoDir,
        getBackupsDirectory: () async => restoreBackupDir,
        clock: () => DateTime(2026, 12, 7, 18, 0),
        useIsolate: true,
      );

      final restored = await importer.restoreBytes(
        exportRes.bytes,
        savePreRestoreSnapshotIfNeeded: false,
      );
      expect(restored.onboardingCompleted, isTrue);
      expect(restored.restoredLogo, isTrue);

      // Compare all 9 SQLite tables sorted by UUID (local PK IDs differ; data matches)
      final srcProducts = (await srcDb.select(srcDb.products).get())
        ..sort((a, b) => a.uuid.compareTo(b.uuid));
      final dstProducts = (await dstDb.select(dstDb.products).get())
        ..sort((a, b) => a.uuid.compareTo(b.uuid));
      expect(dstProducts.length, srcProducts.length);
      for (var i = 0; i < srcProducts.length; i++) {
        expect(dstProducts[i].uuid, srcProducts[i].uuid);
        expect(dstProducts[i].name, srcProducts[i].name);
        expect(dstProducts[i].priceMinor, srcProducts[i].priceMinor);
        expect(dstProducts[i].barcode, srcProducts[i].barcode);
        expect(dstProducts[i].description, srcProducts[i].description);
        expect(dstProducts[i].deletedAt, srcProducts[i].deletedAt);
      }
      // Verify edge product values specifically
      final edgeProduct =
          dstProducts.firstWhere((p) => p.uuid == _detUuid(1, 0));
      expect(edgeProduct.name, malayalamEmojiText);
      expect(edgeProduct.barcode, leadingZeroBarcode);
      expect(edgeProduct.description, veryLongDescription);
      expect(
        dstProducts.firstWhere((p) => p.uuid == _detUuid(1, 1)).priceMinor,
        largeAmountMinor,
      );

      final dstParties = (await dstDb.select(dstDb.parties).get())
        ..sort((a, b) => a.uuid.compareTo(b.uuid));
      expect(dstParties.length, partyCount);
      final formulaParty =
          dstParties.firstWhere((p) => p.uuid == _detUuid(2, 0));
      expect(formulaParty.name, formulaCustomerName);
      expect(formulaParty.phoneNumber, leadingZeroPhone);
      expect(formulaParty.balanceMinor, negativePartyBalanceMinor);
      expect(
        dstParties.firstWhere((p) => p.uuid == _detUuid(2, 1)).balanceMinor,
        largeAmountMinor,
      );
      expect(dstParties.last.deletedAt, isNotNull);

      expect(
        (await dstDb.select(dstDb.invoices).get()).length,
        invoiceCount,
      );
      expect(
        (await dstDb.select(dstDb.invoiceItems).get()).length,
        invoiceCount * 2,
      );
      expect(
        (await dstDb.select(dstDb.payments).get()).length,
        paymentCount,
      );
      expect(
        (await dstDb.select(dstDb.stockMovements).get()).length,
        stockMovementCount,
      );
      expect(
        (await dstDb.select(dstDb.quotes).get()).length,
        quoteCount,
      );
      expect(
        (await dstDb.select(dstDb.quoteItems).get()).length,
        quoteCount * 2,
      );

      final dstSeries = await dstDb.select(dstDb.documentSeries).get();
      expect(dstSeries.length, 3);
      expect(
        dstSeries.firstWhere((s) => s.series == 'INV').lastNumber,
        invoiceCount,
      );
      expect(
        dstSeries.firstWhere((s) => s.series == 'barcode').lastNumber,
        500,
      );

      // Compare restored Business preferences, profile, bank, UPI, barcode & logo
      final dstPrefDs = PreferencesLocalDataSourceImpl(dstPrefs);
      final dstAccountDs = AccountLocalDataSource(
        sharedPreferences: dstPrefs,
        preferencesDataSource: dstPrefDs,
      );
      final dstProfile = await dstAccountDs.getUserProfile();
      final dstObsPrefs = await dstPrefDs.getPreferences();
      expect(dstProfile.storeName, 'Kochi Spice & Electronics 🧾');
      expect(dstProfile.phoneNumber, leadingZeroPhone);
      expect(dstProfile.additionalPhoneNumbers, [
        '04842345000',
        '00919998887776',
      ]);
      expect(dstObsPrefs.language, 'മലയാളം');
      expect(dstObsPrefs.receiptFooter, 'നന്ദി! Visit again 🙏');
      expect(dstObsPrefs.barcodeSettings.code128Prefix, 'KC');
      expect(dstObsPrefs.barcodeSettings.defaultCopies, 3);
      expect(
        (await dstPrefDs.getBankDetails())['accountNumber'],
        '000987654321',
      );
      expect((await dstPrefDs.getAcceptedPayments())['upi'], isTrue);
      expect(dstObsPrefs.logoPath, isNotNull);
      expect(File(dstObsPrefs.logoPath!).existsSync(), isTrue);

      // Device-only/secret prefs were NOT imported into fresh device
      expect(dstPrefs.getString('billx_pref_thermal_printer_mac'), isNull);
    });

    test(
        'restores .xlsx re-saved by Excel or LibreOffice (prefixed XML, rich-text sharedStrings, inlineStr, serial dates & cached formula values)',
        () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final srcPrefs = await SharedPreferences.getInstance();
      final srcDb = AppDatabase(NativeDatabase.memory());
      addTearDown(srcDb.close);

      await srcDb.insertProduct(
        ProductsCompanion(
          id: const drift.Value('p1'),
          uuid: drift.Value(_detUuid(10, 1)),
          name: const drift.Value('LibreOffice Tea ☕'),
          priceMinor: const drift.Value(12550),
          barcode: const drift.Value('0009911'),
        ),
      );
      await srcDb.insertParty(
        PartiesCompanion(
          id: const drift.Value('c1'),
          uuid: drift.Value(_detUuid(11, 1)),
          name: const drift.Value('=SUM(1,1)'),
          phoneNumber: const drift.Value('0091123456'),
          balanceMinor: const drift.Value(-4500),
        ),
      );
      await srcDb.insertInvoice(
        InvoicesCompanion(
          id: const drift.Value('inv1'),
          uuid: drift.Value(_detUuid(12, 1)),
          series: const drift.Value('INV'),
          financialYear: const drift.Value('2026-27'),
          invoiceNumber: const drift.Value('INV-2026-0001'),
          partyId: const drift.Value('c1'),
          clientName: const drift.Value('=SUM(1,1)'),
          invoiceDate: drift.Value(DateTime.utc(2026, 12, 5)),
          subtotalMinor: const drift.Value(12550),
          totalMinor: const drift.Value(12550),
          amountPaidMinor: const drift.Value(0),
          status: const drift.Value('PENDING'),
        ),
      );

      final exported = await ExcelBackupExporter(
        getDatabase: () async => srcDb,
        getSharedPreferences: () async => srcPrefs,
        clock: () => DateTime(2026, 12, 7, 17, 0),
        useIsolate: false,
      ).exportBytes();

      // Re-encode container mimicking Excel/LibreOffice save quirks:
      // - prefixed `<x:worksheet>`, rich-text `<si><r><t>`, `t="inlineStr"`,
      //   cached `<f>` formula + `<v>`, sparse trailing nulls omitted,
      //   plus an edited Info count (`rows.Products = 999`) -> warning only!
      final parsed = OoxmlWorkbookReader.read(exported.bytes);
      final mutatedSheets = <OoxmlSheetData>[];
      for (final sheetName in parsed.sheetOrder) {
        final s = parsed.sheets[sheetName]!;
        final headers = s.rows.isNotEmpty
            ? s.rows.first.map((h) => (h ?? '').toString()).toList()
            : <String>[];
        final dataRows = s.rows.length > 1 ? s.rows.sublist(1) : const <List<Object?>>[];
        if (s.name == 'Info') {
          final rows = dataRows.map((r) {
            if (r.isNotEmpty && r[0] == 'rows.Products') {
              return <OoxmlCell?>[
                const OoxmlCell.text('rows.Products'),
                const OoxmlCell.integer(999),
              ];
            }
            return [
              for (final cell in r)
                cell == null
                    ? null
                    : (cell is num
                        ? OoxmlCell.integer(cell.toInt())
                        : (cell is bool
                            ? OoxmlCell.boolean(cell)
                            : OoxmlCell.text(cell.toString()))),
            ];
          }).toList();
          mutatedSheets.add(
            OoxmlSheetData(name: s.name, headers: headers, rows: rows),
          );
        } else {
          final rows = dataRows.map((r) {
            return [
              for (final cell in r)
                cell == null
                    ? null
                    : (cell is num
                        ? OoxmlCell.decimal(cell.toDouble())
                        : (cell is bool
                            ? OoxmlCell.boolean(cell)
                            : OoxmlCell.text(cell.toString()))),
            ];
          }).toList();
          mutatedSheets.add(
            OoxmlSheetData(name: s.name, headers: headers, rows: rows),
          );
        }
      }

      final reEncodedBytes = _buildLibreOfficeStyleWorkbook(mutatedSheets);

      SharedPreferences.setMockInitialValues(<String, Object>{});
      final dstPrefs = await SharedPreferences.getInstance();
      final dstDb = AppDatabase(NativeDatabase.memory());
      addTearDown(dstDb.close);

      final importer = ExcelBackupImporter(
        getDatabase: () async => dstDb,
        getSharedPreferences: () async => dstPrefs,
        getLogosDirectory: () async => tempDir,
        getBackupsDirectory: () async => tempDir,
        useIsolate: false,
      );

      final inspected = await importer.inspectBytes(reEncodedBytes);
      expect(
        inspected.warnings.any((w) => w.contains('Products')),
        isTrue,
      );

      await importer.restorePrepared(
        inspected,
        savePreRestoreSnapshotIfNeeded: false,
      );

      final dstProducts = await dstDb.select(dstDb.products).get();
      expect(dstProducts, hasLength(1));
      expect(dstProducts.single.name, 'LibreOffice Tea ☕');
      expect(dstProducts.single.priceMinor, 12550);
      expect(dstProducts.single.barcode, '0009911');

      final dstParties = await dstDb.select(dstDb.parties).get();
      expect(dstParties.single.name, '=SUM(1,1)');
      expect(dstParties.single.balanceMinor, -4500);
      expect(dstParties.single.phoneNumber, '0091123456');
    });
  });
}

Uint8List _buildLibreOfficeStyleWorkbook(List<OoxmlSheetData> sheets) {
  final archive = Archive();
  final contentTypesSb = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8"?>')
    ..write('<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">')
    ..write('<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>')
    ..write('<Default Extension="xml" ContentType="application/xml"/>')
    ..write('<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>')
    ..write('<Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>');
  for (var i = 0; i < sheets.length; i++) {
    contentTypesSb.write(
      '<Override PartName="/xl/worksheets/sheet${i + 1}.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
    );
  }
  contentTypesSb.write('</Types>');
  archive.addFile(
    ArchiveFile.string('[Content_Types].xml', contentTypesSb.toString()),
  );

  archive.addFile(
    ArchiveFile.string(
      '_rels/.rels',
      '<?xml version="1.0" encoding="UTF-8"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" Target="xl/workbook.xml"/>'
      '</Relationships>',
    ),
  );

  final wbSb = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8"?>')
    ..write('<x:workbook xmlns:x="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">')
    ..write('<x:sheets>');
  final wbRelsSb = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8"?>')
    ..write('<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">')
    ..write('<Relationship Id="rId999" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/sharedStrings" Target="sharedStrings.xml"/>');
  for (var i = 0; i < sheets.length; i++) {
    final sName = _xmlEsc(sheets[i].name);
    wbSb.write('<x:sheet name="$sName" sheetId="${i + 1}" r:id="rId${i + 1}"/>');
    wbRelsSb.write(
      '<Relationship Id="rId${i + 1}" Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" Target="worksheets/sheet${i + 1}.xml"/>',
    );
  }
  wbSb.write('</x:sheets></x:workbook>');
  wbRelsSb.write('</Relationships>');
  archive.addFile(ArchiveFile.string('xl/workbook.xml', wbSb.toString()));
  archive.addFile(
    ArchiveFile.string('xl/_rels/workbook.xml.rels', wbRelsSb.toString()),
  );

  final sharedStrings = <String>[];
  for (var sIdx = 0; sIdx < sheets.length; sIdx++) {
    final sheet = sheets[sIdx];
    final sheetSb = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8"?>')
      ..write('<x:worksheet xmlns:x="http://schemas.openxmlformats.org/spreadsheetml/2006/main">')
      ..write('<x:sheetData>');

    // Header row via inlineStr
    sheetSb.write('<x:row r="1">');
    for (var c = 0; c < sheet.headers.length; c++) {
      final ref = '${OoxmlUtils.columnLetters(c)}1';
      sheetSb.write(
        '<x:c r="$ref" t="inlineStr"><x:is><x:t>${_xmlEsc(sheet.headers[c])}</x:t></x:is></x:c>',
      );
    }
    sheetSb.write('</x:row>');

    // Alternate inlineStr and rich-text sharedStrings plus formula-cached numeric cell
    for (var rIdx = 0; rIdx < sheet.rows.length; rIdx++) {
      final rowNum = rIdx + 2;
      final row = sheet.rows[rIdx];
      sheetSb.write('<x:row r="$rowNum">');
      for (var c = 0; c < row.length; c++) {
        final cell = row[c];
        if (cell == null || cell.value == null) continue;
        final ref = '${OoxmlUtils.columnLetters(c)}$rowNum';
        if (cell.kind == OoxmlCellKind.text) {
          final text = cell.value.toString();
          if ((rIdx + c).isEven) {
            final idx = sharedStrings.length;
            sharedStrings.add(text);
            sheetSb.write('<x:c r="$ref" t="s"><x:v>$idx</x:v></x:c>');
          } else {
            sheetSb.write(
              '<x:c r="$ref" t="inlineStr"><x:is><x:t xml:space="preserve">${_xmlEsc(text)}</x:t></x:is></x:c>',
            );
          }
        } else if (cell.kind == OoxmlCellKind.boolean) {
          sheetSb.write(
            '<x:c r="$ref" t="b"><x:v>${cell.value == true ? 1 : 0}</x:v></x:c>',
          );
        } else {
          sheetSb.write(
            '<x:c r="$ref"><x:f>1*${cell.value}</x:f><x:v>${cell.value}</x:v></x:c>',
          );
        }
      }
      sheetSb.write('</x:row>');
    }
    sheetSb.write('</x:sheetData></x:worksheet>');
    archive.addFile(
      ArchiveFile.string(
        'xl/worksheets/sheet${sIdx + 1}.xml',
        sheetSb.toString(),
      ),
    );
  }

  final sstSb = StringBuffer()
    ..write('<?xml version="1.0" encoding="UTF-8"?>')
    ..write('<x:sst xmlns:x="http://schemas.openxmlformats.org/spreadsheetml/2006/main" count="${sharedStrings.length}" uniqueCount="${sharedStrings.length}">');
  for (final s in sharedStrings) {
    // Rich text `<r><t>` style produced by Excel/LibreOffice formatting edits
    sstSb.write(
      '<x:si><x:r><x:t xml:space="preserve">${_xmlEsc(s)}</x:t></x:r></x:si>',
    );
  }
  sstSb.write('</x:sst>');
  archive.addFile(
    ArchiveFile.string('xl/sharedStrings.xml', sstSb.toString()),
  );

  return Uint8List.fromList(ZipEncoder().encode(archive));
}

String _xmlEsc(String s) {
  return s
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;')
      .replaceAll('"', '&quot;')
      .replaceAll("'", '&apos;');
}
