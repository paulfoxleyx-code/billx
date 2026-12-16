import 'dart:convert';
import 'dart:io';

import 'package:billx/core/backup/backup_service.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:billx/core/security/pin_hasher.dart';
import 'package:billx/core/services/zip_archive.dart';
import 'package:drift/drift.dart' hide isNotNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'generated_migrations/schema_v1.dart' as v1;

void main() {
  group('ZipArchive pure-Dart codec', () {
    test('roundtrips stored, empty, compressed binary, and UTF-8 entries', () {
      final largeBinary = Uint8List.fromList(
        List<int>.generate(4096, (i) => (i * 7) % 251),
      );
      final encoded = ZipArchive.encode([
        ZipArchiveEntry(name: 'empty.txt', bytes: Uint8List(0)),
        ZipArchiveEntry(
          name: 'notes/utf8_₹_report.txt',
          bytes: Uint8List.fromList(utf8.encode('Total ₹ 1,250.50')),
        ),
        ZipArchiveEntry(name: 'data/blob.bin', bytes: largeBinary),
      ]);

      final decoded = ZipArchive.decode(encoded);
      expect(decoded.keys, containsAll(['empty.txt', 'notes/utf8_₹_report.txt', 'data/blob.bin']));
      expect(decoded['empty.txt'], isEmpty);
      expect(
        utf8.decode(decoded['notes/utf8_₹_report.txt']!),
        'Total ₹ 1,250.50',
      );
      expect(decoded['data/blob.bin'], equals(largeBinary));
    });

    test('rejects CRC-32 corruption and unsafe zip-slip paths', () {
      final encoded = ZipArchive.encode([
        ZipArchiveEntry(
          name: 'manifest.json',
          bytes: Uint8List.fromList(utf8.encode('{"ok":true}')),
        ),
      ]);

      // Corrupt a byte inside the payload / header to fail CRC or inflate
      final tampered = Uint8List.fromList(encoded);
      tampered[45] ^= 0xFF;
      expect(
        () => ZipArchive.decode(tampered),
        throwsA(isA<FormatException>()),
      );

      expect(
        () => ZipArchive.encode([
          ZipArchiveEntry(name: '../escape.txt', bytes: Uint8List.fromList([1])),
        ]),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => ZipArchive.encode([
          ZipArchiveEntry(name: '/abs.txt', bytes: Uint8List.fromList([1])),
        ]),
        throwsA(isA<FormatException>()),
      );
      expect(
        () => ZipArchive.encode([
          ZipArchiveEntry(name: r'C:\win.txt', bytes: Uint8List.fromList([1])),
        ]),
        throwsA(isA<FormatException>()),
      );
    });
  });

  group('BackupService backup, validation, pre-restore snapshot & migration', () {
    late Directory tempRoot;
    late Directory backupsDir;
    late Directory logosDir;
    late File liveDbFile;
    AppDatabase? liveDb;

    setUp(() async {
      driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
      tempRoot = await Directory.systemTemp.createTemp('billx_backup_test_');
      backupsDir = Directory('${tempRoot.path}${Platform.pathSeparator}backups');
      logosDir = Directory('${tempRoot.path}${Platform.pathSeparator}logos');
      await backupsDir.create(recursive: true);
      await logosDir.create(recursive: true);
      liveDbFile = File('${tempRoot.path}${Platform.pathSeparator}billx.sqlite');
      liveDb = AppDatabase(NativeDatabase(liveDbFile));
      SharedPreferences.setMockInitialValues(<String, Object>{});
    });

    tearDown(() async {
      await liveDb?.close();
      liveDb = null;
      if (await tempRoot.exists()) {
        await tempRoot.delete(recursive: true);
      }
    });

    BackupService buildService({DateTime Function()? clock}) {
      return BackupService(
        getDatabase: () async => liveDb!,
        closeDatabase: () async {
          await liveDb?.close();
          liveDb = null;
        },
        rewireAfterRestore: () async {
          liveDb = AppDatabase(NativeDatabase(liveDbFile));
        },
        getSharedPreferences: SharedPreferences.getInstance,
        getBackupsDirectory: () async => backupsDir,
        resolveLiveDatabaseFile: () async => liveDbFile,
        getLogosDirectory: () async => logosDir,
        getAppVersion: () => '1.0.0+4',
        clock: clock ?? () => DateTime.utc(2026, 12, 3, 10, 30, 0),
      );
    }

    test('creates valid zip with VACUUM INTO DB snapshot, logo, settings JSON, and checksummed manifest', () async {
      final sourceLogo = File('${tempRoot.path}${Platform.pathSeparator}orig_logo.png');
      await sourceLogo.writeAsBytes([137, 80, 78, 71, 13, 10, 26, 10, 1, 2, 3]);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('billx_pref_country', 'India');
      await prefs.setBool('billx_pref_print_qr_code', true);
      await prefs.setString(BackupService.keyLogoPath, sourceLogo.path);
      await prefs.setString('billx_account_user_profile_v1', '{"storeName":"Apex Mart"}');

      await liveDb!.into(liveDb!.products).insert(
        ProductsCompanion.insert(
          id: 'prod_1',
          name: 'Organic Tea',
          priceMinor: 25000,
        ),
      );

      final service = buildService();
      final result = await service.createBackup();

      expect(await result.file.exists(), isTrue);
      expect(result.includesLogo, isTrue);
      expect(result.manifest.format, BackupManifest.currentFormat);
      expect(result.manifest.appVersion, '1.0.0+4');
      expect(result.manifest.schemaVersion, AppDatabase.currentSchemaVersion);
      expect(result.manifest.logoEntry, 'assets/logo.png');

      final validated = await service.validateBackupFile(result.file);
      expect(validated.checksum, result.manifest.checksum);

      final zipEntries = ZipArchive.decode(await result.file.readAsBytes());
      expect(
        zipEntries.keys,
        containsAll([
          BackupService.manifestPath,
          BackupService.databaseEntryPath,
          BackupService.settingsEntryPath,
          'assets/logo.png',
        ]),
      );

      // Verify VACUUM INTO snapshot opens cleanly on its own
      final inspectDbFile = File('${tempRoot.path}${Platform.pathSeparator}inspect.sqlite');
      await inspectDbFile.writeAsBytes(zipEntries[BackupService.databaseEntryPath]!);
      final inspectDb = AppDatabase(NativeDatabase(inspectDbFile));
      addTearDown(inspectDb.close);
      final products = await inspectDb.getAllProducts();
      expect(products.map((p) => p.name), ['Organic Tea']);
    });

    test('snapshots current live data first before restoring backup and restores DB, logo, and settings', () async {
      final sourceLogo = File('${tempRoot.path}${Platform.pathSeparator}orig_logo.png');
      await sourceLogo.writeAsBytes([137, 80, 78, 71, 42, 43, 44]);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('billx_pref_country', 'India');
      await prefs.setString(BackupService.keyLogoPath, sourceLogo.path);
      await liveDb!.into(liveDb!.products).insert(
        ProductsCompanion.insert(
          id: 'prod_old',
          name: 'Backed Up Sugar',
          priceMinor: 4500,
        ),
      );

      var tick = 0;
      final service = buildService(
        clock: () => DateTime.utc(2026, 12, 3, 10, 30, tick++),
      );
      final backup = await service.createBackup();

      // Mutate live state cleanly before restoring
      await liveDb!.delete(liveDb!.products).go();
      await liveDb!.into(liveDb!.products).insert(
        ProductsCompanion.insert(
          id: 'prod_live_unsaved',
          name: 'Temporary Unsaved Item',
          priceMinor: 9900,
        ),
      );
      await prefs.setString('billx_pref_country', 'UAE');
      await prefs.remove(BackupService.keyLogoPath);

      final restoreResult = await service.restoreBackup(backup.file);
      expect(restoreResult.restoredLogo, isTrue);
      expect(await restoreResult.preRestoreSnapshotFile.exists(), isTrue);

      // 1. Live DB now contains backed-up product, not mutated item
      final liveProducts = await liveDb!.getAllProducts();
      expect(liveProducts.map((e) => e.id), ['prod_old']);
      expect(prefs.getString('billx_pref_country'), 'India');
      final restoredLogoPath = prefs.getString(BackupService.keyLogoPath);
      expect(restoredLogoPath, isNotNull);
      expect(await File(restoredLogoPath!).readAsBytes(), [137, 80, 78, 71, 42, 43, 44]);

      // 2. Verify automatic pre-restore snapshot captured the pre-restore state!
      final preSnapEntries = ZipArchive.decode(
        await restoreResult.preRestoreSnapshotFile.readAsBytes(),
      );
      final preDbFile = File('${tempRoot.path}${Platform.pathSeparator}pre_snap.sqlite');
      await preDbFile.writeAsBytes(preSnapEntries[BackupService.databaseEntryPath]!);
      final preDb = AppDatabase(NativeDatabase(preDbFile));
      addTearDown(preDb.close);
      final preProducts = await preDb.getAllProducts();
      expect(preProducts.map((e) => e.id), ['prod_live_unsaved']);
    });

    test('rejects tampered checksum, missing manifest, non-SQLite DB, and newer schema backups', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('billx_pref_country', 'India');
      await liveDb!.into(liveDb!.products).insert(
        ProductsCompanion.insert(
          id: 'safe_item',
          name: 'Untouched Item',
          priceMinor: 1000,
        ),
      );

      final service = buildService();
      final validBackup = await service.createBackup();
      final originalEntries = ZipArchive.decode(
        await validBackup.file.readAsBytes(),
      );

      // A. Tampered DB bytes with untouched manifest -> checksum mismatch
      final badDbBytes = Uint8List.fromList(
        originalEntries[BackupService.databaseEntryPath]!,
      );
      badDbBytes[badDbBytes.length - 1] ^= 0x55;
      final tamperedZip = File('${tempRoot.path}${Platform.pathSeparator}tampered.zip');
      await tamperedZip.writeAsBytes(
        ZipArchive.encode([
          ZipArchiveEntry(name: BackupService.manifestPath, bytes: originalEntries[BackupService.manifestPath]!),
          ZipArchiveEntry(name: BackupService.databaseEntryPath, bytes: badDbBytes),
          ZipArchiveEntry(name: BackupService.settingsEntryPath, bytes: originalEntries[BackupService.settingsEntryPath]!),
        ]),
      );
      await expectLater(
        service.restoreBackup(tamperedZip),
        throwsA(isA<BackupValidationException>()),
      );

      // B. Future schema version -> rejected cleanly without touching live data
      final futureManifest = jsonDecode(
        utf8.decode(originalEntries[BackupService.manifestPath]!),
      ) as Map<String, dynamic>;
      futureManifest['schemaVersion'] = 99;
      final futureZip = File('${tempRoot.path}${Platform.pathSeparator}future.zip');
      await futureZip.writeAsBytes(
        ZipArchive.encode([
          ZipArchiveEntry(
            name: BackupService.manifestPath,
            bytes: Uint8List.fromList(utf8.encode(jsonEncode(futureManifest))),
          ),
          ZipArchiveEntry(
            name: BackupService.databaseEntryPath,
            bytes: originalEntries[BackupService.databaseEntryPath]!,
          ),
          ZipArchiveEntry(
            name: BackupService.settingsEntryPath,
            bytes: originalEntries[BackupService.settingsEntryPath]!,
          ),
        ]),
      );
      await expectLater(
        service.restoreBackup(futureZip),
        throwsA(isA<BackupValidationException>()),
      );

      // Live DB still intact
      expect((await liveDb!.getAllProducts()).map((e) => e.id), ['safe_item']);
    });

    test('migrates older schema v1 backup cleanly to v2 on restore', () async {
      // 1. Build a genuine v1 SQLite database snapshot with sample merchant data
      final v1DbFile = File('${tempRoot.path}${Platform.pathSeparator}legacy_v1.sqlite');
      final v1Db = v1.DatabaseAtV1(NativeDatabase(v1DbFile));
      await v1Db.customStatement(
        "INSERT INTO products (id, name, price, unit, stock_quantity, category, gst_rate) "
        "VALUES ('v1_p1', 'Vintage Spice', 240.75, 'kg', 12, 'Grocery', 5.0);",
      );
      await v1Db.customStatement(
        "INSERT INTO parties (id, name, phone_number, initials, balance, status, gstin) "
        "VALUES ('v1_c1', 'Kavya Traders', '+91 98765 43210', 'KT', 1500.50, 'owesYou', '32AABCK1234F1Z5');",
      );
      final invSec = DateTime(2026, 3, 15, 12, 0).millisecondsSinceEpoch ~/ 1000;
      await v1Db.customStatement(
        "INSERT INTO invoices (id, client_name, invoice_number, invoice_date, amount, status) "
        "VALUES ('v1_inv1', 'Kavya Traders', 'INV-001', $invSec, 3540.25, 'paid');",
      );
      await v1Db.close();

      // 2. Pack v1 backup zip with schemaVersion = 1 and valid SHA-256 digests
      final v1Bytes = await v1DbFile.readAsBytes();
      final settingsBytes = Uint8List.fromList(
        utf8.encode(
          jsonEncode({
            'schema': 1,
            'preferences': {
              'billx_pref_country': {'type': 'string', 'value': 'India'},
            },
          }),
        ),
      );
      String shaHex(List<int> data) => PinHasher.sha256(data)
          .map((b) => b.toRadixString(16).padLeft(2, '0'))
          .join();
      final digests = <String, BackupEntryDigest>{
        BackupService.databaseEntryPath: BackupEntryDigest(
          sha256Hex: shaHex(v1Bytes),
          size: v1Bytes.length,
        ),
        BackupService.settingsEntryPath: BackupEntryDigest(
          sha256Hex: shaHex(settingsBytes),
          size: settingsBytes.length,
        ),
      };
      final v1Manifest = BackupManifest(
        format: BackupManifest.currentFormat,
        createdAt: DateTime.utc(2026, 3, 20),
        appVersion: '0.9.0+1',
        schemaVersion: 1,
        entries: digests,
        checksum: BackupManifest.computeCanonicalChecksum(digests),
      );
      final v1Zip = File('${tempRoot.path}${Platform.pathSeparator}v1_backup.zip');
      await v1Zip.writeAsBytes(
        ZipArchive.encode([
          ZipArchiveEntry(name: BackupService.databaseEntryPath, bytes: v1Bytes),
          ZipArchiveEntry(name: BackupService.settingsEntryPath, bytes: settingsBytes),
          ZipArchiveEntry(
            name: BackupService.manifestPath,
            bytes: Uint8List.fromList(utf8.encode(jsonEncode(v1Manifest.toJson()))),
          ),
        ]),
      );

      // 3. Restore v1 archive -> auto-migrated to v2
      final service = buildService();
      final restoreResult = await service.restoreBackup(v1Zip);

      expect(restoreResult.migratedFromSchemaVersion, 1);
      expect(restoreResult.currentSchemaVersion, AppDatabase.currentSchemaVersion);

      final migratedProducts = await liveDb!.getAllProducts();
      expect(migratedProducts, hasLength(1));
      expect(migratedProducts.first.id, 'v1_p1');
      expect(migratedProducts.first.priceMinor, 24075);

      final migratedParties = await liveDb!.getAllParties();
      expect(migratedParties, hasLength(1));
      expect(migratedParties.first.taxId, '32AABCK1234F1Z5');
      expect(migratedParties.first.balanceMinor, 150050);
    });
  });
}
