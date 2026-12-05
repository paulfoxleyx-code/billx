import 'dart:convert';
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:xml/xml_events.dart';

import '../../services/zip_archive.dart';

/// Cell value types supported by BillX's OOXML workbook writer and reader.
enum OoxmlCellKind {
  text,
  money,
  integer,
  decimal,
  boolean,
  excelDate,
}

/// Typed cell value written into an OOXML worksheet.
class OoxmlCell {
  final OoxmlCellKind kind;
  final Object? value;

  const OoxmlCell._(this.kind, this.value);

  const factory OoxmlCell.text(String value) = _OoxmlTextCell;
  const factory OoxmlCell.money(double value) = _OoxmlMoneyCell;
  const factory OoxmlCell.integer(int value) = _OoxmlIntCell;
  const factory OoxmlCell.decimal(double value) = _OoxmlDecimalCell;
  const factory OoxmlCell.boolean(bool value) = _OoxmlBoolCell;
  const factory OoxmlCell.excelDate(double serial) = _OoxmlDateCell;
}

class _OoxmlTextCell extends OoxmlCell {
  const _OoxmlTextCell(String value) : super._(OoxmlCellKind.text, value);
}

class _OoxmlMoneyCell extends OoxmlCell {
  const _OoxmlMoneyCell(double value) : super._(OoxmlCellKind.money, value);
}

class _OoxmlIntCell extends OoxmlCell {
  const _OoxmlIntCell(int value) : super._(OoxmlCellKind.integer, value);
}

class _OoxmlDecimalCell extends OoxmlCell {
  const _OoxmlDecimalCell(double value) : super._(OoxmlCellKind.decimal, value);
}

class _OoxmlBoolCell extends OoxmlCell {
  const _OoxmlBoolCell(bool value) : super._(OoxmlCellKind.boolean, value);
}

class _OoxmlDateCell extends OoxmlCell {
  const _OoxmlDateCell(double serial) : super._(OoxmlCellKind.excelDate, serial);
}

/// Worksheet input payload for [OoxmlWorkbookWriter].
class OoxmlSheetData {
  final String name;
  final List<String> headers;
  final List<List<OoxmlCell?>> rows;
  final Map<int, double>? minColumnWidths;
  final double maxColumnWidth;

  const OoxmlSheetData({
    required this.name,
    required this.headers,
    required this.rows,
    this.minColumnWidths,
    this.maxColumnWidth = 48.0,
  });
}

/// Decoded worksheet output returned by [OoxmlWorkbookReader].
class OoxmlParsedSheet {
  final String name;
  final List<List<Object?>> rows;

  const OoxmlParsedSheet({
    required this.name,
    required this.rows,
  });

  int get totalRowCount => rows.length;
  int get dataRowCount => rows.isEmpty ? 0 : rows.length - 1;
}

/// Decoded workbook containing ordered sheets keyed by sheet name.
class OoxmlParsedWorkbook {
  final List<String> sheetOrder;
  final Map<String, OoxmlParsedSheet> sheets;

  const OoxmlParsedWorkbook({
    required this.sheetOrder,
    required this.sheets,
  });

  OoxmlParsedSheet? operator [](String sheetName) => sheets[sheetName];
}

/// Pure-Dart OOXML `.xlsx` utilities shared by writer and reader.
class OoxmlUtils {
  const OoxmlUtils._();

  /// Converts a 0-based column index (`0` -> `'A'`, `25` -> `'Z'`, `26` -> `'AA'`).
  static String columnLetters(int index) {
    if (index < 0) {
      throw RangeError.value(index, 'index', 'Must be non-negative');
    }
    final chars = <int>[];
    var n = index + 1;
    while (n > 0) {
      final rem = (n - 1) % 26;
      chars.add(65 + rem);
      n = (n - 1) ~/ 26;
    }
    return String.fromCharCodes(chars.reversed);
  }

  /// Parses Excel column letters (`'A'` -> `0`, `'AA'` -> `26`) from a cell ref.
  static int? parseColumnIndexFromRef(String? cellRef) {
    if (cellRef == null || cellRef.isEmpty) return null;
    var result = 0;
    var sawLetter = false;
    for (var i = 0; i < cellRef.length; i++) {
      final code = cellRef.codeUnitAt(i);
      if (code >= 65 && code <= 90) {
        result = result * 26 + (code - 64);
        sawLetter = true;
      } else if (code >= 97 && code <= 122) {
        result = result * 26 + (code - 96);
        sawLetter = true;
      } else {
        break;
      }
    }
    return sawLetter ? result - 1 : null;
  }

  /// Strips invalid XML 1.0 control characters (`0x00-0x08`, `0x0B-0x0C`, `0x0E-0x1F`)
  /// and escapes XML special entities.
  static String sanitizeXmlText(String input) {
    final sb = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final cu = input.codeUnitAt(i);
      if (cu == 0x09 || cu == 0x0A || cu == 0x0D || cu >= 0x20) {
        switch (cu) {
          case 0x26: // &
            sb.write('&amp;');
            break;
          case 0x3C: // <
            sb.write('&lt;');
            break;
          case 0x3E: // >
            sb.write('&gt;');
            break;
          case 0x22: // "
            sb.write('&quot;');
            break;
          case 0x27: // '
            sb.write('&apos;');
            break;
          default:
            sb.writeCharCode(cu);
        }
      }
    }
    return sb.toString();
  }

  static bool needsXmlPreserveSpace(String raw) {
    if (raw.isEmpty) return false;
    final first = raw.codeUnitAt(0);
    final last = raw.codeUnitAt(raw.length - 1);
    return first <= 0x20 || last <= 0x20 || raw.contains('\n') || raw.contains('\t');
  }
}

/// High-speed streaming OOXML `.xlsx` writer using [ZipArchive.encode] (native zlib).
///
/// Style IDs emitted in `xl/styles.xml`:
/// - `0`: Default General
/// - `1`: Bold header with soft tint & bottom border
/// - `2`: Text (`@` numFmtId 49) — preserves leading zeros & prevents formula parsing
/// - `3`: Money (`0.00` numFmtId 164)
/// - `4`: Calendar Date (`yyyy-mm-dd` numFmtId 165)
/// - `5`: Integer (`0` numFmtId 1)
/// - `6`: Decimal (`General` numFmtId 0)
class OoxmlWorkbookWriter {
  const OoxmlWorkbookWriter._();

  static const int _styleHeader = 1;
  static const int _styleText = 2;
  static const int _styleMoney = 3;
  static const int _styleDate = 4;
  static const int _styleInt = 5;
  static const int _styleDecimal = 6;

  /// Encodes [sheets] into a complete `.xlsx` binary payload.
  static Uint8List write(List<OoxmlSheetData> sheets) {
    if (sheets.isEmpty) {
      throw ArgumentError('At least one worksheet is required.');
    }

    final sharedStrings = <String>[];
    final sharedStringIndex = <String, int>{};

    int internString(String raw) {
      final existing = sharedStringIndex[raw];
      if (existing != null) return existing;
      final idx = sharedStrings.length;
      sharedStrings.add(raw);
      sharedStringIndex[raw] = idx;
      return idx;
    }

    var totalStringOccurrences = 0;
    final entries = <ZipArchiveEntry>[];

    entries.add(
      ZipArchiveEntry(
        name: '[Content_Types].xml',
        bytes: utf8.encode(_buildContentTypesXml(sheets.length)),
      ),
    );
    entries.add(
      ZipArchiveEntry(
        name: '_rels/.rels',
        bytes: utf8.encode(_rootRelsXml),
      ),
    );
    entries.add(
      ZipArchiveEntry(
        name: 'xl/workbook.xml',
        bytes: utf8.encode(_buildWorkbookXml(sheets)),
      ),
    );
    entries.add(
      ZipArchiveEntry(
        name: 'xl/_rels/workbook.xml.rels',
        bytes: utf8.encode(_buildWorkbookRelsXml(sheets.length)),
      ),
    );
    entries.add(
      ZipArchiveEntry(
        name: 'xl/styles.xml',
        bytes: utf8.encode(_stylesXml),
      ),
    );

    for (var sIdx = 0; sIdx < sheets.length; sIdx++) {
      final sheet = sheets[sIdx];
      final xmlResult = _buildWorksheetXml(
        sheet: sheet,
        isFirstSheet: sIdx == 0,
        internString: (str) {
          totalStringOccurrences += 1;
          return internString(str);
        },
      );
      entries.add(
        ZipArchiveEntry(
          name: 'xl/worksheets/sheet${sIdx + 1}.xml',
          bytes: utf8.encode(xmlResult),
        ),
      );
    }

    entries.add(
      ZipArchiveEntry(
        name: 'xl/sharedStrings.xml',
        bytes: utf8.encode(
          _buildSharedStringsXml(sharedStrings, totalStringOccurrences),
        ),
      ),
    );

    return ZipArchive.encode(entries, compress: true);
  }

  static String _buildWorksheetXml({
    required OoxmlSheetData sheet,
    required bool isFirstSheet,
    required int Function(String) internString,
  }) {
    final colCount = sheet.headers.length;
    final totalRows = sheet.rows.length + 1;
    final lastCol = colCount > 0 ? OoxmlUtils.columnLetters(colCount - 1) : 'A';
    final colWidths = _computeColumnWidths(sheet);

    final sb = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..write('<worksheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">')
      ..write('<dimension ref="A1:$lastCol$totalRows"/>')
      ..write('<sheetViews>')
      ..write('<sheetView tabSelected="${isFirstSheet ? 1 : 0}" workbookViewId="0">')
      ..write('<pane ySplit="1" topLeftCell="A2" activePane="bottomLeft" state="frozen"/>')
      ..write('</sheetView>')
      ..write('</sheetViews>')
      ..write('<sheetFormatPr defaultRowHeight="18"/>');

    if (colWidths.isNotEmpty) {
      sb.write('<cols>');
      for (var c = 0; c < colWidths.length; c++) {
        final colNum = c + 1;
        final w = colWidths[c].toStringAsFixed(1);
        sb.write('<col min="$colNum" max="$colNum" width="$w" customWidth="1"/>');
      }
      sb.write('</cols>');
    }

    sb.write('<sheetData>');

    // Row 1: bold frozen header row
    sb.write('<row r="1" ht="22" customHeight="1">');
    for (var c = 0; c < colCount; c++) {
      final ref = '${OoxmlUtils.columnLetters(c)}1';
      final strId = internString(sheet.headers[c]);
      sb.write('<c r="$ref" t="s" s="$_styleHeader"><v>$strId</v></c>');
    }
    sb.write('</row>');

    // Precompute column letters once for speed across 10,000+ rows
    final colLetters = List<String>.generate(
      colCount,
      OoxmlUtils.columnLetters,
      growable: false,
    );

    for (var rIdx = 0; rIdx < sheet.rows.length; rIdx++) {
      final rowNum = rIdx + 2;
      final row = sheet.rows[rIdx];
      sb..write('<row r="')..write(rowNum)..write('">');
      final limit = row.length < colCount ? row.length : colCount;
      for (var c = 0; c < limit; c++) {
        final cell = row[c];
        if (cell == null || cell.value == null) continue;
        final col = colLetters[c];
        switch (cell.kind) {
          case OoxmlCellKind.text:
            final strId = internString(cell.value.toString());
            sb
              ..write('<c r="')
              ..write(col)
              ..write(rowNum)
              ..write('" t="s" s="')
              ..write(_styleText)
              ..write('"><v>')
              ..write(strId)
              ..write('</v></c>');
            break;
          case OoxmlCellKind.money:
            final numVal = (cell.value as num).toDouble();
            sb
              ..write('<c r="')
              ..write(col)
              ..write(rowNum)
              ..write('" s="')
              ..write(_styleMoney)
              ..write('"><v>')
              ..write(numVal.toStringAsFixed(2))
              ..write('</v></c>');
            break;
          case OoxmlCellKind.excelDate:
            final serial = (cell.value as num).toDouble();
            final formatted = serial == serial.truncateToDouble()
                ? serial.toInt().toString()
                : serial.toString();
            sb
              ..write('<c r="')
              ..write(col)
              ..write(rowNum)
              ..write('" s="')
              ..write(_styleDate)
              ..write('"><v>')
              ..write(formatted)
              ..write('</v></c>');
            break;
          case OoxmlCellKind.integer:
            final intVal = (cell.value as num).toInt();
            sb
              ..write('<c r="')
              ..write(col)
              ..write(rowNum)
              ..write('" s="')
              ..write(_styleInt)
              ..write('"><v>')
              ..write(intVal)
              ..write('</v></c>');
            break;
          case OoxmlCellKind.decimal:
            final dblVal = (cell.value as num).toDouble();
            sb
              ..write('<c r="')
              ..write(col)
              ..write(rowNum)
              ..write('" s="')
              ..write(_styleDecimal)
              ..write('"><v>')
              ..write(dblVal)
              ..write('</v></c>');
            break;
          case OoxmlCellKind.boolean:
            final boolVal = cell.value == true ? 1 : 0;
            sb
              ..write('<c r="')
              ..write(col)
              ..write(rowNum)
              ..write('" t="b"><v>')
              ..write(boolVal)
              ..write('</v></c>');
            break;
        }
      }
      sb.write('</row>');
    }

    sb.write('</sheetData>');
    if (colCount > 0) {
      sb.write('<autoFilter ref="A1:$lastCol$totalRows"/>');
    }
    sb.write('</worksheet>');
    return sb.toString();
  }

  static List<double> _computeColumnWidths(OoxmlSheetData sheet) {
    final widths = List<double>.generate(
      sheet.headers.length,
      (i) => (sheet.headers[i].length + 4).toDouble(),
    );

    // Sample up to first 200 rows for fast O(1) column width estimation.
    final sampleCount = sheet.rows.length < 200 ? sheet.rows.length : 200;
    for (var r = 0; r < sampleCount; r++) {
      final row = sheet.rows[r];
      final limit = row.length < widths.length ? row.length : widths.length;
      for (var c = 0; c < limit; c++) {
        final cell = row[c];
        if (cell == null || cell.value == null) continue;
        final len = switch (cell.kind) {
          OoxmlCellKind.text => cell.value.toString().length + 2,
          OoxmlCellKind.money => 14,
          OoxmlCellKind.excelDate => 13,
          OoxmlCellKind.integer => cell.value.toString().length + 3,
          OoxmlCellKind.decimal => 10,
          OoxmlCellKind.boolean => 8,
        };
        if (len > widths[c]) {
          widths[c] = len.toDouble();
        }
      }
    }

    for (var c = 0; c < widths.length; c++) {
      final minW = sheet.minColumnWidths?[c] ?? 12.0;
      widths[c] = widths[c].clamp(minW, sheet.maxColumnWidth);
    }
    return widths;
  }

  static String _buildSharedStringsXml(List<String> strings, int uniqueCount) {
    final sb = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..write(
        '<sst xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'count="$uniqueCount" uniqueCount="${strings.length}">',
      );
    for (final raw in strings) {
      final escaped = OoxmlUtils.sanitizeXmlText(raw);
      if (OoxmlUtils.needsXmlPreserveSpace(raw)) {
        sb.write('<si><t xml:space="preserve">$escaped</t></si>');
      } else {
        sb.write('<si><t>$escaped</t></si>');
      }
    }
    sb.write('</sst>');
    return sb.toString();
  }

  static String _buildContentTypesXml(int sheetCount) {
    final sb = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..write(
        '<Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">',
      )
      ..write(
        '<Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>',
      )
      ..write('<Default Extension="xml" ContentType="application/xml"/>')
      ..write(
        '<Override PartName="/xl/workbook.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sheet.main+xml"/>',
      )
      ..write(
        '<Override PartName="/xl/styles.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.styles+xml"/>',
      )
      ..write(
        '<Override PartName="/xl/sharedStrings.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.sharedStrings+xml"/>',
      );
    for (var i = 1; i <= sheetCount; i++) {
      sb.write(
        '<Override PartName="/xl/worksheets/sheet$i.xml" ContentType="application/vnd.openxmlformats-officedocument.spreadsheetml.worksheet+xml"/>',
      );
    }
    sb.write('</Types>');
    return sb.toString();
  }

  static String _buildWorkbookXml(List<OoxmlSheetData> sheets) {
    final sb = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..write(
        '<workbook xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main" '
        'xmlns:r="http://schemas.openxmlformats.org/officeDocument/2006/relationships">',
      )
      ..write('<bookViews><workbookView activeTab="0"/></bookViews>')
      ..write('<sheets>');
    for (var i = 0; i < sheets.length; i++) {
      final safeName = OoxmlUtils.sanitizeXmlText(sheets[i].name);
      final sheetId = i + 1;
      sb.write('<sheet name="$safeName" sheetId="$sheetId" r:id="rId$sheetId"/>');
    }
    sb.write('</sheets></workbook>');
    return sb.toString();
  }

  static String _buildWorkbookRelsXml(int sheetCount) {
    final sb = StringBuffer()
      ..write('<?xml version="1.0" encoding="UTF-8" standalone="yes"?>')
      ..write(
        '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">',
      );
    for (var i = 1; i <= sheetCount; i++) {
      sb.write(
        '<Relationship Id="rId$i" '
        'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/worksheet" '
        'Target="worksheets/sheet$i.xml"/>',
      );
    }
    sb.write(
      '<Relationship Id="rId${sheetCount + 1}" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/styles" '
      'Target="styles.xml"/>',
    );
    sb.write(
      '<Relationship Id="rId${sheetCount + 2}" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/sharedStrings" '
      'Target="sharedStrings.xml"/>',
    );
    sb.write('</Relationships>');
    return sb.toString();
  }

  static const String _rootRelsXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">'
      '<Relationship Id="rId1" '
      'Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" '
      'Target="xl/workbook.xml"/>'
      '</Relationships>';

  static const String _stylesXml =
      '<?xml version="1.0" encoding="UTF-8" standalone="yes"?>'
      '<styleSheet xmlns="http://schemas.openxmlformats.org/spreadsheetml/2006/main">'
      '<numFmts count="2">'
      '<numFmt numFmtId="164" formatCode="0.00"/>'
      '<numFmt numFmtId="165" formatCode="yyyy-mm-dd"/>'
      '</numFmts>'
      '<fonts count="2">'
      '<font><sz val="11"/><name val="Calibri"/></font>'
      '<font><b/><sz val="11"/><name val="Calibri"/></font>'
      '</fonts>'
      '<fills count="3">'
      '<fill><patternFill patternType="none"/></fill>'
      '<fill><patternFill patternType="gray125"/></fill>'
      '<fill><patternFill patternType="solid"><fgColor rgb="FFEFF6FF"/></patternFill></fill>'
      '</fills>'
      '<borders count="2">'
      '<border><left/><right/><top/><bottom/><diagonal/></border>'
      '<border><left/><right/><top/><bottom style="thin"><color rgb="FFCBD5E1"/></bottom><diagonal/></border>'
      '</borders>'
      '<cellStyleXfs count="1"><xf numFmtId="0" fontId="0" fillId="0" borderId="0"/></cellStyleXfs>'
      '<cellXfs count="7">'
      '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
      '<xf numFmtId="0" fontId="1" fillId="2" borderId="1" xfId="0" applyFont="1" applyFill="1" applyBorder="1"/>'
      '<xf numFmtId="49" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
      '<xf numFmtId="164" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
      '<xf numFmtId="165" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
      '<xf numFmtId="1" fontId="0" fillId="0" borderId="0" xfId="0" applyNumberFormat="1"/>'
      '<xf numFmtId="0" fontId="0" fillId="0" borderId="0" xfId="0"/>'
      '</cellXfs>'
      '<cellStyles count="1"><cellStyle name="Normal" xfId="0" builtinId="0"/></cellStyles>'
      '</styleSheet>';
}

/// Streaming SAX-event OOXML `.xlsx` reader built over `archive` [ZipDecoder]
/// and `package:xml` [parseEvents].
class OoxmlWorkbookReader {
  const OoxmlWorkbookReader._();

  /// Decodes `.xlsx` [bytes] into sheets with raw typed cell values
  /// (`String`, `int`, `double`, `bool`, or `null`).
  static OoxmlParsedWorkbook read(Uint8List bytes) {
    final container = _openWorkbookContainer(bytes);
    final sheetOrder = <String>[];
    final parsedSheets = <String, OoxmlParsedSheet>{};
    for (final def in container.sheetDefs) {
      final sheetBytes = _readEntryBytes(container.fileIndex, def.targetPath);
      if (sheetBytes == null) {
        throw FormatException(
          'Missing worksheet XML "${def.targetPath}" for sheet "${def.name}".',
        );
      }
      final rows = _parseWorksheetRows(sheetBytes, container.sharedStrings);
      sheetOrder.add(def.name);
      parsedSheets[def.name] = OoxmlParsedSheet(name: def.name, rows: rows);
    }

    return OoxmlParsedWorkbook(
      sheetOrder: sheetOrder,
      sheets: parsedSheets,
    );
  }

  /// Streaming lightweight verification helper: re-opens the `.xlsx` ZIP in
  /// memory, parses `Info`, and counts rows in every worksheet XML without
  /// allocating cell matrices for hundreds of thousands of cells.
  static ({
    List<List<Object?>> infoRows,
    Map<String, int> dataRowCountsBySheet,
  }) readInfoAndSheetRowCounts(Uint8List bytes) {
    final container = _openWorkbookContainer(bytes);
    List<List<Object?>> infoRows = const [];
    final counts = <String, int>{};

    for (final def in container.sheetDefs) {
      final sheetBytes = _readEntryBytes(container.fileIndex, def.targetPath);
      if (sheetBytes == null) {
        throw FormatException(
          'Missing worksheet XML "${def.targetPath}" for sheet "${def.name}".',
        );
      }
      if (def.name == 'Info') {
        infoRows = _parseWorksheetRows(sheetBytes, container.sharedStrings);
        counts[def.name] = infoRows.isEmpty ? 0 : infoRows.length - 1;
      } else {
        final totalRows = _countWorksheetRows(sheetBytes);
        counts[def.name] = totalRows > 0 ? totalRows - 1 : 0;
      }
    }

    return (infoRows: infoRows, dataRowCountsBySheet: counts);
  }

  static ({
    Map<String, Uint8List> fileIndex,
    List<({String name, String targetPath})> sheetDefs,
    List<String> sharedStrings,
  }) _openWorkbookContainer(Uint8List bytes) {
    final fileIndex = _extractZipEntries(bytes);
    final workbookXmlBytes = _readEntryBytes(fileIndex, 'xl/workbook.xml');
    if (workbookXmlBytes == null) {
      throw const FormatException('Invalid .xlsx workbook: missing xl/workbook.xml.');
    }

    final relsMap = _parseWorkbookRels(
      _readEntryBytes(fileIndex, 'xl/_rels/workbook.xml.rels'),
    );
    final sheetDefs = _parseWorkbookSheets(workbookXmlBytes, relsMap);
    if (sheetDefs.isEmpty) {
      throw const FormatException('Invalid .xlsx workbook: contains no sheets.');
    }

    final sharedStrings = _parseSharedStrings(
      _readEntryBytes(fileIndex, 'xl/sharedStrings.xml'),
    );
    return (
      fileIndex: fileIndex,
      sheetDefs: sheetDefs,
      sharedStrings: sharedStrings,
    );
  }

  static Map<String, Uint8List> _extractZipEntries(Uint8List bytes) {
    if (bytes.length < 4 || bytes[0] != 0x50 || bytes[1] != 0x4B) {
      throw const FormatException('Invalid .xlsx file: missing ZIP "PK" signature.');
    }

    try {
      final decoded = ZipArchive.decode(bytes);
      final normalized = <String, Uint8List>{};
      for (final entry in decoded.entries) {
        normalized[_normalizeZipPath(entry.key)] = entry.value;
      }
      return normalized;
    } catch (_) {
      final Archive archive;
      try {
        archive = ZipDecoder().decodeBytes(bytes, verify: true);
      } catch (e) {
        throw FormatException('Corrupted or unreadable .xlsx ZIP container: $e');
      }
      final normalized = <String, Uint8List>{};
      for (final file in archive) {
        if (file.isFile) {
          final data = file.readBytes();
          if (data != null) {
            normalized[_normalizeZipPath(file.name)] = data;
          }
        }
      }
      return normalized;
    }
  }

  static int _countWorksheetRows(Uint8List bytes) {
    final xmlText = utf8.decode(bytes);
    var rowCount = 0;
    for (final event in parseEvents(xmlText)) {
      if (event is XmlStartElementEvent && _localName(event.name) == 'row') {
        rowCount += 1;
      }
    }
    return rowCount;
  }

  static String _normalizeZipPath(String raw) {
    var p = raw.replaceAll('\\', '/').trim();
    while (p.startsWith('./')) {
      p = p.substring(2);
    }
    if (p.startsWith('/')) {
      p = p.substring(1);
    }
    return p;
  }

  static Uint8List? _readEntryBytes(
    Map<String, Uint8List> index,
    String targetPath,
  ) {
    final normalized = _normalizeZipPath(targetPath);
    final exact = index[normalized];
    if (exact != null) return exact;
    final lower = normalized.toLowerCase();
    for (final entry in index.entries) {
      if (entry.key.toLowerCase() == lower) {
        return entry.value;
      }
    }
    return null;
  }

  static Map<String, String> _parseWorkbookRels(Uint8List? bytes) {
    final map = <String, String>{};
    if (bytes == null) return map;
    final xmlText = utf8.decode(bytes);
    for (final event in parseEvents(xmlText, validateNesting: true)) {
      if (event is XmlStartElementEvent &&
          _localName(event.name) == 'Relationship') {
        final id = _attr(event, 'Id');
        final target = _attr(event, 'Target');
        if (id != null && target != null) {
          final cleanTarget = _normalizeZipPath(target);
          final resolved = cleanTarget.startsWith('xl/')
              ? cleanTarget
              : 'xl/$cleanTarget';
          map[id] = resolved;
        }
      }
    }
    return map;
  }

  static List<({String name, String targetPath})> _parseWorkbookSheets(
    Uint8List bytes,
    Map<String, String> relsMap,
  ) {
    final sheets = <({String name, String targetPath})>[];
    final xmlText = utf8.decode(bytes);
    var fallbackIndex = 1;
    for (final event in parseEvents(xmlText, validateNesting: true)) {
      if (event is XmlStartElementEvent && _localName(event.name) == 'sheet') {
        final name = _attr(event, 'name');
        final relId = _attr(event, 'r:id') ?? _attr(event, 'id');
        if (name != null && name.isNotEmpty) {
          final target = (relId != null ? relsMap[relId] : null) ??
              'xl/worksheets/sheet$fallbackIndex.xml';
          sheets.add((name: name, targetPath: target));
          fallbackIndex += 1;
        }
      }
    }
    return sheets;
  }

  static List<String> _parseSharedStrings(Uint8List? bytes) {
    if (bytes == null) return const [];
    final strings = <String>[];
    final xmlText = utf8.decode(bytes);

    var inSi = false;
    var inPhonetic = false;
    var inText = false;
    StringBuffer? currentSi;

    for (final event in parseEvents(xmlText, validateNesting: true)) {
      if (event is XmlStartElementEvent) {
        final local = _localName(event.name);
        if (local == 'si') {
          inSi = true;
          currentSi = StringBuffer();
          if (event.isSelfClosing) {
            strings.add('');
            inSi = false;
            currentSi = null;
          }
        } else if (inSi && local == 'rPh') {
          if (!event.isSelfClosing) inPhonetic = true;
        } else if (inSi && !inPhonetic && local == 't') {
          if (!event.isSelfClosing) inText = true;
        }
      } else if (event is XmlEndElementEvent) {
        final local = _localName(event.name);
        if (local == 't') {
          inText = false;
        } else if (local == 'rPh') {
          inPhonetic = false;
        } else if (local == 'si' && inSi) {
          strings.add(currentSi?.toString() ?? '');
          inSi = false;
          inPhonetic = false;
          inText = false;
          currentSi = null;
        }
      } else if (event is XmlTextEvent && inSi && inText && !inPhonetic) {
        currentSi?.write(event.value);
      } else if (event is XmlCDATAEvent && inSi && inText && !inPhonetic) {
        currentSi?.write(event.value);
      }
    }
    return strings;
  }

  static List<List<Object?>> _parseWorksheetRows(
    Uint8List bytes,
    List<String> sharedStrings,
  ) {
    final rows = <List<Object?>>[];
    final xmlText = utf8.decode(bytes);

    var inRow = false;
    List<Object?>? currentRow;
    var sequentialColIdx = 0;

    var inCell = false;
    String? cellType;
    int cellColIdx = 0;
    var inValue = false;
    var inInlineStr = false;
    var inInlineText = false;
    StringBuffer? valueBuf;
    StringBuffer? inlineBuf;

    void finalizeCell() {
      if (!inCell || currentRow == null) return;
      while (currentRow.length <= cellColIdx) {
        currentRow.add(null);
      }

      Object? resolved;
      if (cellType == 'inlineStr') {
        resolved = inlineBuf?.toString() ?? '';
      } else {
        final raw = valueBuf?.toString();
        if (raw == null) {
          resolved = null;
        } else if (cellType == 's') {
          final idx = int.tryParse(raw.trim());
          if (idx == null || idx < 0 || idx >= sharedStrings.length) {
            throw FormatException('Invalid shared string index "$raw".');
          }
          resolved = sharedStrings[idx];
        } else if (cellType == 'b') {
          final norm = raw.trim().toLowerCase();
          resolved = norm == '1' || norm == 'true';
        } else if (cellType == 'str' || cellType == 'e') {
          resolved = raw;
        } else {
          // Numeric cell (`t` omitted or `t="n"`).
          final trimmed = raw.trim();
          if (trimmed.isEmpty) {
            resolved = null;
          } else if (!trimmed.contains('.') &&
              !trimmed.contains('e') &&
              !trimmed.contains('E')) {
            resolved = int.tryParse(trimmed) ?? double.tryParse(trimmed) ?? raw;
          } else {
            resolved = double.tryParse(trimmed) ?? raw;
          }
        }
      }

      currentRow[cellColIdx] = resolved;
      inCell = false;
      cellType = null;
      inValue = false;
      inInlineStr = false;
      inInlineText = false;
      valueBuf = null;
      inlineBuf = null;
    }

    for (final event in parseEvents(xmlText, validateNesting: true)) {
      if (event is XmlStartElementEvent) {
        final local = _localName(event.name);
        if (local == 'row') {
          inRow = true;
          currentRow = <Object?>[];
          sequentialColIdx = 0;
          if (event.isSelfClosing) {
            rows.add(currentRow);
            inRow = false;
            currentRow = null;
          }
        } else if (inRow && local == 'c') {
          inCell = true;
          cellType = _attr(event, 't');
          final ref = _attr(event, 'r');
          cellColIdx =
              OoxmlUtils.parseColumnIndexFromRef(ref) ?? sequentialColIdx;
          sequentialColIdx = cellColIdx + 1;
          valueBuf = null;
          inlineBuf = null;
          if (event.isSelfClosing) {
            finalizeCell();
          }
        } else if (inCell && local == 'v') {
          if (!event.isSelfClosing) {
            inValue = true;
            valueBuf = StringBuffer();
          }
        } else if (inCell && local == 'is') {
          if (!event.isSelfClosing) {
            inInlineStr = true;
            inlineBuf = StringBuffer();
          }
        } else if (inInlineStr && local == 't') {
          if (!event.isSelfClosing) {
            inInlineText = true;
          }
        }
      } else if (event is XmlEndElementEvent) {
        final local = _localName(event.name);
        if (local == 't' && inInlineText) {
          inInlineText = false;
        } else if (local == 'is' && inInlineStr) {
          inInlineStr = false;
        } else if (local == 'v' && inValue) {
          inValue = false;
        } else if (local == 'c' && inCell) {
          finalizeCell();
        } else if (local == 'row' && inRow) {
          if (currentRow != null) {
            rows.add(currentRow);
          }
          inRow = false;
          currentRow = null;
        }
      } else if (event is XmlTextEvent) {
        if (inValue) {
          valueBuf?.write(event.value);
        } else if (inInlineText) {
          inlineBuf?.write(event.value);
        }
      } else if (event is XmlCDATAEvent) {
        if (inValue) {
          valueBuf?.write(event.value);
        } else if (inInlineText) {
          inlineBuf?.write(event.value);
        }
      }
    }

    if (rows.isNotEmpty) {
      final headerLen = rows.first.length;
      for (var i = 1; i < rows.length; i++) {
        while (rows[i].length < headerLen) {
          rows[i].add(null);
        }
      }
    }

    return rows;
  }

  static String _localName(String qName) {
    final idx = qName.indexOf(':');
    return idx >= 0 ? qName.substring(idx + 1) : qName;
  }

  static String? _attr(XmlStartElementEvent event, String name) {
    for (final attr in event.attributes) {
      if (attr.name == name) return attr.value;
    }
    return null;
  }
}
