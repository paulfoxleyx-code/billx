import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:billx/core/backup/excel/backup_file_picker.dart';
import 'package:billx/core/backup/excel/excel_backup_exporter.dart';
import 'package:billx/core/backup/excel/excel_backup_importer.dart';
import 'package:billx/core/backup/excel/ooxml_workbook.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/features/account/data/datasources/account_local_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/data/models/user_profile_model.dart';
import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CsvBytesPickerAdapter implements RawFilePickerAdapter {
  final Uint8List bytes;
  final String name;

  _CsvBytesPickerAdapter({required this.bytes, required this.name});

  @override
  Future<PickedBackupFile?> pick({
    required FileType type,
    List<String>? allowedExtensions,
    required String dialogTitle,
  }) async {
    return PickedBackupFile(fileName: name, bytes: bytes, path: null);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Phase 7 Negative Restore Cases Preserve Local Data', () {
    late AppDatabase db;
    late SharedPreferences prefs;
    late Directory tempDir;
    late Uint8List baselineValidBytes;

    setUpAll(() {
      drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      prefs = await SharedPreferences.getInstance();
      tempDir = Directory.systemTemp.createTempSync('billx_phase7_neg_');
      db = AppDatabase(NativeDatabase.memory());

      final prefDs = PreferencesLocalDataSourceImpl(prefs);
      final accountDs = AccountLocalDataSource(
        sharedPreferences: prefs,
        preferencesDataSource: prefDs,
      );
      await accountDs.updateUserProfile(
        const UserProfileModel(
          id: 'u_keep',
          name: 'Keep Owner',
          storeName: 'Untouched Local Store',
          initials: 'KO',
          phoneNumber: '9876543210',
          email: '',
          gstin: '',
          address: '',
          upiId: '',
        ),
      );

      await db.insertProduct(
        const ProductsCompanion(
          id: drift.Value('keep-prod'),
          uuid: drift.Value('aaaaaaaa-aaaa-4aaa-8aaa-aaaaaaaaaaaa'),
          name: drift.Value('Untouched Soap'),
          priceMinor: drift.Value(3500),
          stockQuantity: drift.Value(25),
        ),
      );
      await db.insertParty(
        const PartiesCompanion(
          id: drift.Value('keep-party'),
          uuid: drift.Value('bbbbbbbb-bbbb-4bbb-8bbb-bbbbbbbbbbbb'),
          name: drift.Value('Untouched Customer'),
          phoneNumber: drift.Value('04841234567'),
        ),
      );
      await db.insertInvoice(
        InvoicesCompanion(
          id: const drift.Value('keep-inv'),
          uuid: const drift.Value('cccccccc-cccc-4ccc-8ccc-cccccccccccc'),
          series: const drift.Value('INV'),
          financialYear: const drift.Value('2026-27'),
          invoiceNumber: const drift.Value('INV-2026-0001'),
          partyId: const drift.Value('keep-party'),
          clientName: const drift.Value('Untouched Customer'),
          invoiceDate: drift.Value(DateTime.utc(2026, 12, 1)),
          subtotalMinor: const drift.Value(3500),
          totalMinor: const drift.Value(3500),
          amountPaidMinor: const drift.Value(3500),
          status: const drift.Value('PAID'),
        ),
      );

      baselineValidBytes = (await ExcelBackupExporter(
        getDatabase: () async => db,
        getSharedPreferences: () async => prefs,
        clock: () => DateTime(2026, 12, 7, 17, 0),
        useIsolate: false,
      ).exportBytes())
          .bytes;
    });

    tearDown(() async {
      await db.close();
      if (tempDir.existsSync()) {
        tempDir.deleteSync(recursive: true);
      }
    });

    Future<void> assertLocalDataUntouched() async {
      final prods = await db.select(db.products).get();
      final parties = await db.select(db.parties).get();
      final invs = await db.select(db.invoices).get();
      expect(prods, hasLength(1));
      expect(prods.single.name, 'Untouched Soap');
      expect(parties, hasLength(1));
      expect(parties.single.name, 'Untouched Customer');
      expect(invs, hasLength(1));

      final profile = await AccountLocalDataSource(
        sharedPreferences: prefs,
        preferencesDataSource: PreferencesLocalDataSourceImpl(prefs),
      ).getUserProfile();
      expect(profile.storeName, 'Untouched Local Store');
    }

    ExcelBackupImporter buildImporter() {
      return ExcelBackupImporter(
        getDatabase: () async => db,
        getSharedPreferences: () async => prefs,
        getLogosDirectory: () async => tempDir,
        getBackupsDirectory: () async => tempDir,
        useIsolate: false,
      );
    }

    test('1. rejects random bytes and leaves local data untouched', () async {
      final importer = buildImporter();
      final randomBytes = Uint8List.fromList([0x12, 0x99, 0xAB, 0xCD, 0xEF, 0x01]);

      await expectLater(
        () => importer.restoreBytes(
          randomBytes,
          savePreRestoreSnapshotIfNeeded: false,
        ),
        throwsA(isA<Exception>()),
      );
      await assertLocalDataUntouched();
    });

    test('2. rejects a CSV file renamed .xlsx in both picker and importer without touching data',
        () async {
      final csvBytes = Uint8List.fromList(
        utf8.encode('uuid,name,price\n1111,Tea,10.00\n'),
      );
      final picker = BackupFilePickerService(
        adapter: _CsvBytesPickerAdapter(
          bytes: csvBytes,
          name: 'fake_backup.xlsx',
        ),
      );
      await expectLater(
        () => picker.pickExcelBackup(),
        throwsA(isA<BackupFilePickerException>()),
      );

      final importer = buildImporter();
      await expectLater(
        () => importer.restoreBytes(
          csvBytes,
          savePreRestoreSnapshotIfNeeded: false,
        ),
        throwsA(isA<Exception>()),
      );
      await assertLocalDataUntouched();
    });

    test('3. rejects truncated .xlsx file cleanly without touching data', () async {
      final truncated = Uint8List.sublistView(
        baselineValidBytes,
        0,
        baselineValidBytes.length ~/ 2,
      );
      final importer = buildImporter();

      await expectLater(
        () => importer.restoreBytes(
          truncated,
          savePreRestoreSnapshotIfNeeded: false,
        ),
        throwsA(isA<Exception>()),
      );
      await assertLocalDataUntouched();
    });

    test('4. rejects missing required sheet cleanly without touching data', () async {
      final rewritten = _rewriteWorkbook(
        baselineValidBytes,
        transform: (sheets) =>
            sheets.where((s) => s.name != 'Payments').toList(),
      );
      final importer = buildImporter();

      await expectLater(
        () => importer.restoreBytes(
          rewritten,
          savePreRestoreSnapshotIfNeeded: false,
        ),
        throwsA(
          predicate<Object>(
            (e) =>
                e is ExcelBackupValidationException &&
                e.message.toLowerCase().contains('payments'),
          ),
        ),
      );
      await assertLocalDataUntouched();
    });

    test('5. rejects wrong column header cleanly without touching data', () async {
      final rewritten = _rewriteWorkbook(
        baselineValidBytes,
        transform: (sheets) => sheets.map((s) {
          if (s.name != 'Products') return s;
          final badHeaders = List<String>.of(s.headers);
          final idx = badHeaders.indexOf('price');
          badHeaders[idx] = 'wrongPriceColumn';
          return OoxmlSheetData(name: s.name, headers: badHeaders, rows: s.rows);
        }).toList(),
      );
      final importer = buildImporter();

      await expectLater(
        () => importer.restoreBytes(
          rewritten,
          savePreRestoreSnapshotIfNeeded: false,
        ),
        throwsA(isA<ExcelBackupValidationException>()),
      );
      await assertLocalDataUntouched();
    });

    test('6. rejects duplicate uuid rows cleanly without touching data', () async {
      final rewritten = _rewriteWorkbook(
        baselineValidBytes,
        transform: (sheets) => sheets.map((s) {
          if (s.name != 'Products' || s.rows.isEmpty) return s;
          return OoxmlSheetData(
            name: s.name,
            headers: s.headers,
            rows: <List<OoxmlCell?>>[s.rows.first, s.rows.first],
          );
        }).toList(),
      );
      final importer = buildImporter();

      await expectLater(
        () => importer.restoreBytes(
          rewritten,
          savePreRestoreSnapshotIfNeeded: false,
        ),
        throwsA(
          predicate<Object>(
            (e) =>
                e is ExcelBackupValidationException &&
                e.message.toLowerCase().contains('duplicate'),
          ),
        ),
      );
      await assertLocalDataUntouched();
    });

    test('7. rejects broken FK uuid reference cleanly without touching data',
        () async {
      final rewritten = _rewriteWorkbook(
        baselineValidBytes,
        transform: (sheets) => sheets.map((s) {
          if (s.name != 'Invoices' || s.rows.isEmpty) return s;
          final partyIdx = s.headers.indexOf('partyUuid');
          final brokenRow = List<OoxmlCell?>.of(s.rows.first);
          brokenRow[partyIdx] =
              const OoxmlCell.text('deadbeef-0000-4000-8000-000000000000');
          return OoxmlSheetData(
            name: s.name,
            headers: s.headers,
            rows: <List<OoxmlCell?>>[brokenRow],
          );
        }).toList(),
      );
      final importer = buildImporter();

      await expectLater(
        () => importer.restoreBytes(
          rewritten,
          savePreRestoreSnapshotIfNeeded: false,
        ),
        throwsA(
          predicate<Object>(
            (e) =>
                e is ExcelBackupValidationException &&
                e.message.toLowerCase().contains('deadbeef'),
          ),
        ),
      );
      await assertLocalDataUntouched();
    });

    test('8. refuses newer schemaVersion cleanly without touching data', () async {
      final rewritten = _rewriteWorkbook(
        baselineValidBytes,
        transform: (sheets) => sheets.map((s) {
          if (s.name != 'Info') return s;
          final updatedRows = s.rows.map((r) {
            if (r.isNotEmpty && r.first?.value == 'schemaVersion') {
              return <OoxmlCell?>[
                const OoxmlCell.text('schemaVersion'),
                const OoxmlCell.integer(999),
              ];
            }
            return r;
          }).toList();
          return OoxmlSheetData(name: s.name, headers: s.headers, rows: updatedRows);
        }).toList(),
      );
      final importer = buildImporter();

      await expectLater(
        () => importer.restoreBytes(
          rewritten,
          savePreRestoreSnapshotIfNeeded: false,
        ),
        throwsA(isA<ExcelBackupValidationException>()),
      );
      await assertLocalDataUntouched();
    });
  });
}

Uint8List _rewriteWorkbook(
  Uint8List sourceBytes, {
  required List<OoxmlSheetData> Function(List<OoxmlSheetData> sheets) transform,
}) {
  final parsed = OoxmlWorkbookReader.read(sourceBytes);
  final rebuilt = <OoxmlSheetData>[];
  for (final name in parsed.sheetOrder) {
    final s = parsed.sheets[name]!;
    final headers = s.rows.isNotEmpty
        ? s.rows.first.map((c) => (c ?? '').toString()).toList()
        : <String>[];
    final rows = <List<OoxmlCell?>>[];
    for (var r = 1; r < s.rows.length; r++) {
      rows.add([
        for (final val in s.rows[r]) _toCell(val),
      ]);
    }
    rebuilt.add(OoxmlSheetData(name: name, headers: headers, rows: rows));
  }
  return OoxmlWorkbookWriter.write(transform(rebuilt));
}

OoxmlCell? _toCell(Object? raw) {
  if (raw == null) return null;
  if (raw is bool) return OoxmlCell.boolean(raw);
  if (raw is int) return OoxmlCell.integer(raw);
  if (raw is double) return OoxmlCell.decimal(raw);
  return OoxmlCell.text(raw.toString());
}
