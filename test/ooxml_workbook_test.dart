import 'dart:convert';

import 'package:archive/archive.dart';
import 'package:billx/core/backup/excel/ooxml_workbook.dart';
import 'package:billx/core/services/zip_archive.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('OoxmlWorkbookWriter & OoxmlWorkbookReader', () {
    test('columnLetters and parseColumnIndexFromRef round-trip across AA+ columns', () {
      for (var i = 0; i < 100; i++) {
        final letters = OoxmlUtils.columnLetters(i);
        expect(OoxmlUtils.parseColumnIndexFromRef('${letters}42'), equals(i));
      }
      expect(OoxmlUtils.columnLetters(0), 'A');
      expect(OoxmlUtils.columnLetters(25), 'Z');
      expect(OoxmlUtils.columnLetters(26), 'AA');
      expect(OoxmlUtils.columnLetters(27), 'AB');
    });

    test('writes frozen bold header, autofilter, column widths, text safety, and parses cleanly', () {
      final bytes = OoxmlWorkbookWriter.write([
        const OoxmlSheetData(
          name: 'Parties',
          headers: ['uuid', 'name', 'phoneNumber', 'balance', 'active', 'date'],
          rows: [
            [
              OoxmlCell.text('550e8400-e29b-41d4-a716-446655440000'),
              OoxmlCell.text('=SUM(1,1)'),
              OoxmlCell.text('00919876543210'),
              OoxmlCell.money(-125.5),
              OoxmlCell.boolean(true),
              OoxmlCell.excelDate(46282.0),
            ],
            [
              OoxmlCell.text('550e8400-e29b-41d4-a716-446655440001'),
              OoxmlCell.text('  അനന്യ സ്റ്റോഴ്സ് 🛒 & Co <Test>  '),
              OoxmlCell.text('04842345678'),
              OoxmlCell.money(9999999.95),
              OoxmlCell.boolean(false),
              null,
            ],
          ],
        ),
      ]);

      // Verify ZIP structure contains freeze pane, autofilter, widths, and NO <f> formula elements
      final archive = ZipDecoder().decodeBytes(bytes, verify: true);
      final sheetXml = utf8.decode(
        archive.findFile('xl/worksheets/sheet1.xml')!.readBytes()!,
      );
      expect(sheetXml, contains('state="frozen"'));
      expect(sheetXml, contains('<autoFilter ref="A1:F3"/>'));
      expect(sheetXml, contains('<cols>'));
      expect(sheetXml, isNot(contains('<f>')));
      expect(sheetXml, contains('s="3"><v>-125.50</v>'));

      final stylesXml = utf8.decode(
        archive.findFile('xl/styles.xml')!.readBytes()!,
      );
      expect(stylesXml, contains('formatCode="0.00"'));
      expect(stylesXml, contains('formatCode="yyyy-mm-dd"'));

      // Re-open with OoxmlWorkbookReader
      final workbook = OoxmlWorkbookReader.read(bytes);
      final sheet = workbook['Parties']!;
      expect(sheet.dataRowCount, equals(2));
      expect(sheet.rows[0], equals(['uuid', 'name', 'phoneNumber', 'balance', 'active', 'date']));
      expect(sheet.rows[1][1], equals('=SUM(1,1)'));
      expect(sheet.rows[1][2], equals('00919876543210'));
      expect(sheet.rows[1][3], equals(-125.5));
      expect(sheet.rows[1][4], equals(true));
      expect(sheet.rows[1][5], equals(46282));
      expect(sheet.rows[2][1], equals('  അനന്യ സ്റ്റോഴ്സ് 🛒 & Co <Test>  '));
      expect(sheet.rows[2][2], equals('04842345678'));
      expect(sheet.rows[2][5], isNull);
    });

    test('OoxmlWorkbookReader tolerates inlineStr and rich-text sharedStrings saved by Excel/LibreOffice', () {
      final zipBytes = ZipArchive.encode([
        ZipArchiveEntry(
          name: '[Content_Types].xml',
          bytes: utf8.encode('<Types/>'),
        ),
        ZipArchiveEntry(
          name: 'xl/workbook.xml',
          bytes: utf8.encode(
            '<workbook xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">'
            '<sheets><sheet name="Info" sheetId="1" r:id="rId1"/></sheets>'
            '</workbook>',
          ),
        ),
        ZipArchiveEntry(
          name: 'xl/_rels/workbook.xml.rels',
          bytes: utf8.encode(
            '<Relationships>'
            '<Relationship Id="rId1" Target="/xl/worksheets/sheet1.xml"/>'
            '</Relationships>',
          ),
        ),
        ZipArchiveEntry(
          name: 'xl/sharedStrings.xml',
          bytes: utf8.encode(
            '<sst count="2" uniqueCount="2">'
            '<si><r><t>hello </t></r><r><t>world</t></r><rPh><t>ignore</t></rPh></si>'
            '<si><t>key</t></si>'
            '</sst>',
          ),
        ),
        ZipArchiveEntry(
          name: 'xl/worksheets/sheet1.xml',
          bytes: utf8.encode(
            '<worksheet><sheetData>'
            '<row r="1"><c r="A1" t="s"><v>1</v></c><c r="B1" t="inlineStr"><is><t>value</t></is></c></row>'
            '<row r="2"><c r="A2" t="s"><v>0</v></c><c r="B2" t="inlineStr"><is><r><t>=SUM(1,1)</t></r></is></c></row>'
            '</sheetData></worksheet>',
          ),
        ),
      ]);

      final wb = OoxmlWorkbookReader.read(zipBytes);
      expect(wb['Info']!.rows[0], equals(['key', 'value']));
      expect(wb['Info']!.rows[1], equals(['hello world', '=SUM(1,1)']));
    });
  });
}
