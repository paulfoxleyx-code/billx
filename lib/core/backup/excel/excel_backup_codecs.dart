import 'dart:convert';
import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../../utils/money.dart';

/// Shared money conversion helper used by both Excel backup export and import.
class ExcelMoneyCodec {
  const ExcelMoneyCodec._();

  /// Converts persisted integer [minorUnits] into a decimal major-unit value
  /// suitable for 2-decimal Excel numeric cells.
  static double toMajor(int minorUnits, {String currency = 'INR'}) {
    return Money.fromMinor(minorUnits, currency: currency).majorUnits;
  }

  /// Parses a spreadsheet cell value (numeric or formatted string) back into
  /// integer minor units using [Money.fromMajor].
  static int toMinor(Object? raw, {String currency = 'INR'}) {
    if (raw == null) {
      throw const FormatException('Missing required monetary value.');
    }
    if (raw is num) {
      final d = raw.toDouble();
      if (!d.isFinite) {
        throw FormatException('Non-finite monetary value: $raw');
      }
      return Money.fromMajor(d, currency: currency).minorUnits;
    }

    var text = raw.toString().trim();
    if (text.isEmpty) {
      throw const FormatException('Empty monetary value.');
    }
    // Tolerate Excel/user-formatted currency prefixes and thousands commas.
    text = text
        .replaceAll(',', '')
        .replaceAll('₹', '')
        .replaceAll(r'$', '')
        .replaceAll('£', '')
        .replaceAll('€', '')
        .replaceAll(RegExp(r'^(AED|SAR|INR|USD|CAD|GBP|AUD|EUR)\s*', caseSensitive: false), '')
        .trim();

    final parsed = double.tryParse(text);
    if (parsed == null || !parsed.isFinite) {
      throw FormatException('Invalid monetary value "$raw".');
    }
    return Money.fromMajor(parsed, currency: currency).minorUnits;
  }
}

/// Shared calendar-date and UTC timestamp converter used by both Excel export
/// and import.
class ExcelDateCodec {
  const ExcelDateCodec._();

  static final DateTime _excelEpochUtc = DateTime.utc(1899, 12, 30);
  static final DateTime _excelPreLeapEpochUtc = DateTime.utc(1899, 12, 31);

  /// Converts a local calendar [DateTime] into an Excel 1900 serial number.
  ///
  /// Preserves seconds as fractional days when non-midnight so round-trips do
  /// not lose intra-day ordering, while midnight dates produce exact integers.
  static double toExcelSerial(DateTime value) {
    final wallUtc = DateTime.utc(
      value.year,
      value.month,
      value.day,
      value.hour,
      value.minute,
      value.second,
    );
    final dayStartUtc = DateTime.utc(value.year, value.month, value.day);
    final diffDays = dayStartUtc.difference(_excelEpochUtc).inDays;
    final serialDays = diffDays <= 59 ? diffDays - 1 : diffDays;
    final secondsOfDay = wallUtc.difference(dayStartUtc).inSeconds;
    if (secondsOfDay == 0) {
      return serialDays.toDouble();
    }
    return serialDays + (secondsOfDay / 86400.0);
  }

  /// Parses either an Excel numeric date serial OR an ISO/calendar date string
  /// (tolerating Excel type conversions) into a local [DateTime].
  static DateTime fromExcelDateCell(Object? raw) {
    if (raw == null) {
      throw const FormatException('Missing required calendar date.');
    }
    if (raw is num) {
      return _fromExcelSerial(raw.toDouble());
    }
    final text = raw.toString().trim();
    if (text.isEmpty) {
      throw const FormatException('Empty calendar date.');
    }
    final numeric = double.tryParse(text);
    if (numeric != null && numeric.isFinite && !text.contains('-')) {
      return _fromExcelSerial(numeric);
    }
    final parsed = _tryParseFlexibleDate(text);
    if (parsed != null) {
      return parsed;
    }
    throw FormatException('Invalid calendar date "$raw".');
  }

  /// Formats a [DateTime] timestamp strictly as ISO-8601 UTC text.
  static String toIsoUtc(DateTime value) => value.toUtc().toIso8601String();

  /// Parses an ISO-8601 timestamp string OR an Excel date serial (in case a
  /// spreadsheet application re-saved a timestamp column as a date number).
  static DateTime fromTimestampCell(Object? raw) {
    if (raw == null) {
      throw const FormatException('Missing required timestamp.');
    }
    if (raw is num) {
      return _fromExcelSerial(raw.toDouble()).toUtc();
    }
    final text = raw.toString().trim();
    if (text.isEmpty) {
      throw const FormatException('Empty timestamp.');
    }
    final numeric = double.tryParse(text);
    if (numeric != null && numeric.isFinite && !text.contains('-')) {
      return _fromExcelSerial(numeric).toUtc();
    }
    final parsed = DateTime.tryParse(text);
    if (parsed != null) {
      return parsed.toUtc();
    }
    // Tolerate space-separated "YYYY-MM-DD HH:MM:SS" written by spreadsheet apps.
    final normalized = text.contains(' ') && !text.contains('T')
        ? text.replaceFirst(' ', 'T')
        : text;
    final parsedSpace = DateTime.tryParse(normalized);
    if (parsedSpace != null) {
      return parsedSpace.toUtc();
    }
    throw FormatException('Invalid ISO-8601 timestamp "$raw".');
  }

  static DateTime _fromExcelSerial(double serial) {
    if (!serial.isFinite || serial < 0) {
      throw FormatException('Invalid Excel date serial: $serial');
    }
    final wholeDays = serial.floor();
    var extraSeconds = ((serial - wholeDays) * 86400.0).round();
    var adjustedDays = wholeDays;
    if (extraSeconds >= 86400) {
      adjustedDays += 1;
      extraSeconds -= 86400;
    }
    final DateTime utc;
    if (adjustedDays <= 59) {
      utc = _excelPreLeapEpochUtc.add(
        Duration(days: adjustedDays, seconds: extraSeconds),
      );
    } else {
      utc = _excelEpochUtc.add(
        Duration(days: adjustedDays, seconds: extraSeconds),
      );
    }
    return DateTime(
      utc.year,
      utc.month,
      utc.day,
      utc.hour,
      utc.minute,
      utc.second,
    );
  }

  static DateTime? _tryParseFlexibleDate(String text) {
    final iso = DateTime.tryParse(text);
    if (iso != null) {
      return DateTime(
        iso.year,
        iso.month,
        iso.day,
        iso.hour,
        iso.minute,
        iso.second,
      );
    }
    final slashYmd = RegExp(r'^(\d{4})/(\d{1,2})/(\d{1,2})$').firstMatch(text);
    if (slashYmd != null) {
      return DateTime(
        int.parse(slashYmd.group(1)!),
        int.parse(slashYmd.group(2)!),
        int.parse(slashYmd.group(3)!),
      );
    }
    final dmy = RegExp(r'^(\d{1,2})[/-](\d{1,2})[/-](\d{4})$').firstMatch(text);
    if (dmy != null) {
      return DateTime(
        int.parse(dmy.group(3)!),
        int.parse(dmy.group(2)!),
        int.parse(dmy.group(1)!),
      );
    }
    return null;
  }
}

/// Canonical backup file naming utility (`BillX_Backup_<business-slug>_<yyyy-MM-dd>.xlsx`).
class BackupFileName {
  const BackupFileName._();

  static final RegExp validFileNamePattern = RegExp(
    r'^BillX_Backup_[A-Za-z0-9_-]+_\d{4}-\d{2}-\d{2}\.xlsx$',
  );

  /// Normalizes [businessName] to letters, digits, `-`, and `_` only.
  static String slugifyBusinessName(String businessName) {
    var slug = businessName
        .trim()
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '-')
        .replaceAll(RegExp(r'-{2,}'), '-')
        .replaceAll(RegExp(r'^[-_]+|[-_]+$'), '');
    if (slug.isEmpty) {
      return 'Store';
    }
    if (slug.length > 40) {
      slug = slug.substring(0, 40).replaceAll(RegExp(r'[-_]+$'), '');
      if (slug.isEmpty) return 'Store';
    }
    return slug;
  }

  /// Formats `BillX_Backup_<business-slug>_<yyyy-MM-dd>.xlsx`.
  static String build({
    required String businessName,
    required DateTime date,
  }) {
    final slug = slugifyBusinessName(businessName);
    final yyyy = date.year.toString().padLeft(4, '0');
    final mm = date.month.toString().padLeft(2, '0');
    final dd = date.day.toString().padLeft(2, '0');
    return 'BillX_Backup_${slug}_$yyyy-$mm-$dd.xlsx';
  }
}

/// Downscales merchant logos to max 512px / ~200 KB and splits/joins base64
/// payloads across Excel cells of at most 30,000 characters.
class LogoAssetCodec {
  const LogoAssetCodec._();

  static const int maxDimensionPx = 512;
  static const int maxTargetBytes = 200 * 1024;
  static const int maxBase64CellLength = 30000;

  /// Downscales [rawBytes] to at most 512px on the longest edge and <= ~200 KB.
  static ({Uint8List bytes, String mimeType})? prepareLogoForBackup(
    Uint8List rawBytes,
  ) {
    if (rawBytes.isEmpty) return null;

    final decoded = img.decodeImage(rawBytes);
    if (decoded == null) {
      if (rawBytes.length <= maxTargetBytes) {
        return (bytes: rawBytes, mimeType: 'application/octet-stream');
      }
      throw const FormatException(
        'Logo image format is unreadable and exceeds 200 KB.',
      );
    }

    var current = decoded;
    if (current.width > maxDimensionPx || current.height > maxDimensionPx) {
      current = current.width >= current.height
          ? img.copyResize(
              current,
              width: maxDimensionPx,
              interpolation: img.Interpolation.linear,
            )
          : img.copyResize(
              current,
              height: maxDimensionPx,
              interpolation: img.Interpolation.linear,
            );
    }

    final pngBytes = Uint8List.fromList(img.encodePng(current, level: 6));
    if (pngBytes.length <= maxTargetBytes) {
      return (bytes: pngBytes, mimeType: 'image/png');
    }

    for (final quality in const [85, 70, 55, 40]) {
      final jpgBytes = Uint8List.fromList(img.encodeJpg(current, quality: quality));
      if (jpgBytes.length <= maxTargetBytes) {
        return (bytes: jpgBytes, mimeType: 'image/jpeg');
      }
    }

    for (final dim in const [384, 256]) {
      final smaller = current.width >= current.height
          ? img.copyResize(current, width: dim, interpolation: img.Interpolation.linear)
          : img.copyResize(current, height: dim, interpolation: img.Interpolation.linear);
      final jpgBytes = Uint8List.fromList(img.encodeJpg(smaller, quality: 65));
      if (jpgBytes.length <= maxTargetBytes) {
        return (bytes: jpgBytes, mimeType: 'image/jpeg');
      }
    }

    final fallbackJpg = Uint8List.fromList(img.encodeJpg(current, quality: 35));
    return (bytes: fallbackJpg, mimeType: 'image/jpeg');
  }

  /// Encodes [bytes] as base64 chunks of at most 30,000 characters.
  static List<String> chunkBase64(Uint8List bytes) {
    final encoded = base64Encode(bytes);
    if (encoded.isEmpty) return const [];
    final chunks = <String>[];
    for (var start = 0; start < encoded.length; start += maxBase64CellLength) {
      final end = (start + maxBase64CellLength).clamp(0, encoded.length);
      chunks.add(encoded.substring(start, end));
    }
    return chunks;
  }

  /// Reassembles base64 chunks back into raw bytes.
  static Uint8List decodeChunkedBase64(List<String> chunks) {
    final joined = chunks.join();
    if (joined.isEmpty) {
      throw const FormatException('Empty base64 asset data.');
    }
    return Uint8List.fromList(base64Decode(joined));
  }
}
