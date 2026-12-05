import 'dart:typed_data';

import 'package:billx/core/backup/excel/excel_backup_codecs.dart';
import 'package:billx/core/backup/excel/excel_backup_schema.dart';
import 'package:billx/core/database/app_database.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image/image.dart' as img;

String _snakeToCamel(String snake) {
  final parts = snake.split('_');
  if (parts.length == 1) return parts.first;
  return parts.first +
      parts
          .skip(1)
          .map((p) => p.isEmpty ? '' : p[0].toUpperCase() + p.substring(1))
          .join();
}

void main() {
  group('ExcelBackupSchema guard & shared codecs', () {
    test('Guard: every AppDatabase.allTables table and column is exported or explicitly excluded', () async {
      final db = AppDatabase(NativeDatabase.memory());
      addTearDown(db.close);

      final exported = ExcelBackupSchema.exportedSqlTableNames;
      final excluded = ExcelBackupSchema.excludedSqlTableNames;

      for (final table in db.allTables) {
        final sqlName = table.actualTableName;
        final isAccountedFor = exported.contains(sqlName) || excluded.contains(sqlName);
        expect(
          isAccountedFor,
          isTrue,
          reason:
              'Table "$sqlName" in AppDatabase.allTables is neither exported in '
              'ExcelBackupSchema.tableSheets nor listed in excludedSqlTableNames.',
        );

        if (exported.contains(sqlName)) {
          final sheetSchema = ExcelBackupSchema.tableSheets.firstWhere(
            (s) => s.sqlTableName == sqlName,
          );
          final sheetColumnNames = sheetSchema.headerNames.toSet();
          final overrides =
              ExcelBackupSchema.driftColumnMappingOverrides[sqlName] ?? const {};

          for (final column in table.$columns) {
            final dbCol = column.name;
            final mappedCol = overrides[dbCol] ?? _snakeToCamel(dbCol);
            expect(
              sheetColumnNames.contains(mappedCol),
              isTrue,
              reason:
                  'Column "$sqlName.$dbCol" (expected Excel header "$mappedCol") '
                  'is missing from ${sheetSchema.sheetName}.',
            );
          }
        }
      }
    });

    test('ExcelMoneyCodec converts minor <-> major accurately across currencies', () {
      expect(ExcelMoneyCodec.toMajor(24050, currency: 'INR'), 240.5);
      expect(ExcelMoneyCodec.toMinor(240.5, currency: 'INR'), 24050);
      expect(ExcelMoneyCodec.toMinor('1,234.56', currency: 'INR'), 123456);
      expect(ExcelMoneyCodec.toMinor('₹ 99.95', currency: 'INR'), 9995);
      expect(ExcelMoneyCodec.toMinor(-500.25, currency: 'INR'), -50025);
      expect(() => ExcelMoneyCodec.toMinor('not-a-number'), throwsFormatException);
    });

    test('ExcelDateCodec round-trips calendar dates and UTC timestamps', () {
      final midnight = DateTime(2026, 9, 17);
      final serial = ExcelDateCodec.toExcelSerial(midnight);
      expect(serial, equals(46282.0));
      expect(ExcelDateCodec.fromExcelDateCell(serial), equals(midnight));
      expect(ExcelDateCodec.fromExcelDateCell('2026-09-17'), equals(midnight));

      final withTime = DateTime(2026, 9, 17, 14, 30, 45);
      final serialWithTime = ExcelDateCodec.toExcelSerial(withTime);
      expect(ExcelDateCodec.fromExcelDateCell(serialWithTime), equals(withTime));

      final ts = DateTime.utc(2026, 9, 17, 8, 5, 12);
      final iso = ExcelDateCodec.toIsoUtc(ts);
      expect(iso, equals('2026-09-17T08:05:12.000Z'));
      expect(ExcelDateCodec.fromTimestampCell(iso), equals(ts));
    });

    test('BackupFileName generates sanitized BillX_Backup_<slug>_<yyyy-MM-dd>.xlsx', () {
      final name = BackupFileName.build(
        businessName: 'Ananya Stores & Café (Kochi)!',
        date: DateTime(2026, 12, 5),
      );
      expect(name, equals('BillX_Backup_Ananya-Stores-Caf-Kochi_2026-12-05.xlsx'));
      expect(BackupFileName.validFileNamePattern.hasMatch(name), isTrue);

      final fallback = BackupFileName.build(
        businessName: '   ***   ',
        date: DateTime(2026, 1, 9),
      );
      expect(fallback, equals('BillX_Backup_Store_2026-01-09.xlsx'));
      expect(BackupFileName.validFileNamePattern.hasMatch(fallback), isTrue);
    });

    test('LogoAssetCodec downscales oversized logo to <=512px and ~200KB and chunks <=30000 chars', () {
      // Create a noisy 1200x800 PNG image
      final large = img.Image(width: 1200, height: 800);
      for (var y = 0; y < large.height; y++) {
        for (var x = 0; x < large.width; x++) {
          large.setPixelRgb(x, y, (x * 7) % 256, (y * 13) % 256, (x + y) % 256);
        }
      }
      final rawPng = Uint8List.fromList(img.encodePng(large));
      final prepared = LogoAssetCodec.prepareLogoForBackup(rawPng)!;
      expect(prepared.bytes.length, lessThanOrEqualTo(LogoAssetCodec.maxTargetBytes));

      final decoded = img.decodeImage(prepared.bytes)!;
      expect(decoded.width, lessThanOrEqualTo(512));
      expect(decoded.height, lessThanOrEqualTo(512));

      // Verify chunking <= 30,000 chars and lossless base64 decode
      final fakeLargeBytes = Uint8List.fromList(List.generate(90000, (i) => i % 256));
      final chunks = LogoAssetCodec.chunkBase64(fakeLargeBytes);
      expect(chunks.length, greaterThan(3));
      for (final chunk in chunks) {
        expect(chunk.length, lessThanOrEqualTo(30000));
      }
      expect(LogoAssetCodec.decodeChunkedBase64(chunks), equals(fakeLargeBytes));
    });
  });
}
