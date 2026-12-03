import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

class ZipArchiveEntry {
  final String name;
  final Uint8List bytes;

  const ZipArchiveEntry({
    required this.name,
    required this.bytes,
  });
}

/// Pure-Dart PKZIP encoder & decoder using `dart:io`'s raw DEFLATE codec
/// (`ZLibCodec(raw: true)`) and IEEE 802.3 CRC-32 checksums.
class ZipArchive {
  ZipArchive._();

  static const int _sigLocalFileHeader = 0x04034b50;
  static const int _sigCentralDirHeader = 0x02014b50;
  static const int _sigEndOfCentralDir = 0x06054b50;

  static const int _methodStored = 0;
  static const int _methodDeflated = 8;
  static const int _flagUtf8 = 0x0800;
  static const int _flagDataDescriptor = 0x0008;

  static final Uint32List _crcTable = _buildCrcTable();

  static Uint32List _buildCrcTable() {
    final table = Uint32List(256);
    for (var n = 0; n < 256; n++) {
      var c = n;
      for (var k = 0; k < 8; k++) {
        c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
      }
      table[n] = c & 0xFFFFFFFF;
    }
    return table;
  }

  /// Computes standard IEEE 802.3 CRC-32 over [bytes].
  static int crc32(List<int> bytes) {
    var crc = 0xFFFFFFFF;
    for (final b in bytes) {
      crc = _crcTable[(crc ^ b) & 0xFF] ^ (crc >>> 8);
    }
    return (crc ^ 0xFFFFFFFF) & 0xFFFFFFFF;
  }

  /// Validates and normalizes an archive entry path, blocking zip-slip attacks.
  static String normalizeSafeEntryName(String rawName) {
    if (rawName.contains('\x00') || rawName.contains('\\')) {
      throw FormatException('Unsafe ZIP entry path: $rawName');
    }
    final trimmed = rawName.trim();
    if (trimmed.isEmpty ||
        trimmed.startsWith('/') ||
        RegExp(r'^[A-Za-z]:').hasMatch(trimmed)) {
      throw FormatException('Unsafe absolute ZIP entry path: $rawName');
    }
    final segments = trimmed.split('/');
    for (final segment in segments) {
      if (segment.isEmpty || segment == '.' || segment == '..') {
        throw FormatException('Invalid path segment in ZIP entry: $rawName');
      }
    }
    return segments.join('/');
  }

  /// Encodes [entries] into a standard PKZIP byte buffer.
  static Uint8List encode(
    List<ZipArchiveEntry> entries, {
    bool compress = true,
  }) {
    final out = BytesBuilder(copy: false);
    final centralDir = BytesBuilder(copy: false);
    final seenNames = <String>{};
    final rawDeflate = ZLibCodec(raw: true);

    for (final entry in entries) {
      final safeName = normalizeSafeEntryName(entry.name);
      if (!seenNames.add(safeName)) {
        throw FormatException('Duplicate ZIP entry: $safeName');
      }

      final nameBytes = utf8.encode(safeName);
      final rawBytes = entry.bytes;
      final crc = crc32(rawBytes);

      var method = _methodStored;
      var payload = rawBytes;
      if (compress && rawBytes.isNotEmpty) {
        final deflated = Uint8List.fromList(rawDeflate.encode(rawBytes));
        if (deflated.length < rawBytes.length) {
          method = _methodDeflated;
          payload = deflated;
        }
      }

      final localOffset = out.length;

      // Local File Header (30 bytes + filename)
      final lf = ByteData(30);
      lf.setUint32(0, _sigLocalFileHeader, Endian.little);
      lf.setUint16(4, 20, Endian.little); // version needed: 2.0
      lf.setUint16(6, _flagUtf8, Endian.little);
      lf.setUint16(8, method, Endian.little);
      lf.setUint16(10, 0, Endian.little); // mod time
      lf.setUint16(12, 0x5421, Endian.little); // mod date (2022-01-01)
      lf.setUint32(14, crc, Endian.little);
      lf.setUint32(18, payload.length, Endian.little);
      lf.setUint32(22, rawBytes.length, Endian.little);
      lf.setUint16(26, nameBytes.length, Endian.little);
      lf.setUint16(28, 0, Endian.little); // extra len

      out.add(lf.buffer.asUint8List());
      out.add(nameBytes);
      out.add(payload);

      // Central Directory Header (46 bytes + filename)
      final cd = ByteData(46);
      cd.setUint32(0, _sigCentralDirHeader, Endian.little);
      cd.setUint16(4, 20, Endian.little); // version made by
      cd.setUint16(6, 20, Endian.little); // version needed
      cd.setUint16(8, _flagUtf8, Endian.little);
      cd.setUint16(10, method, Endian.little);
      cd.setUint16(12, 0, Endian.little);
      cd.setUint16(14, 0x5421, Endian.little);
      cd.setUint32(16, crc, Endian.little);
      cd.setUint32(20, payload.length, Endian.little);
      cd.setUint32(24, rawBytes.length, Endian.little);
      cd.setUint16(28, nameBytes.length, Endian.little);
      cd.setUint16(30, 0, Endian.little); // extra len
      cd.setUint16(32, 0, Endian.little); // comment len
      cd.setUint16(34, 0, Endian.little); // disk number
      cd.setUint16(36, 0, Endian.little); // internal attrs
      cd.setUint32(38, 0, Endian.little); // external attrs
      cd.setUint32(42, localOffset, Endian.little);

      centralDir.add(cd.buffer.asUint8List());
      centralDir.add(nameBytes);
    }

    final cdBytes = centralDir.takeBytes();
    final cdOffset = out.length;
    out.add(cdBytes);

    // End of Central Directory Record (22 bytes)
    final eocd = ByteData(22);
    eocd.setUint32(0, _sigEndOfCentralDir, Endian.little);
    eocd.setUint16(4, 0, Endian.little); // disk number
    eocd.setUint16(6, 0, Endian.little); // start disk
    eocd.setUint16(8, entries.length, Endian.little);
    eocd.setUint16(10, entries.length, Endian.little);
    eocd.setUint32(12, cdBytes.length, Endian.little);
    eocd.setUint32(16, cdOffset, Endian.little);
    eocd.setUint16(20, 0, Endian.little); // comment len
    out.add(eocd.buffer.asUint8List());

    return out.takeBytes();
  }

  /// Decodes and validates CRC-32 & sizes for all entries in a PKZIP archive.
  static Map<String, Uint8List> decode(Uint8List archiveBytes) {
    if (archiveBytes.length < 22) {
      throw const FormatException('Not a valid ZIP archive (file too small).');
    }

    final bd = ByteData.sublistView(archiveBytes);
    final minEocdSearch =
        archiveBytes.length > 65557 ? archiveBytes.length - 65557 : 0;
    var eocdOffset = -1;
    for (var i = archiveBytes.length - 22; i >= minEocdSearch; i--) {
      if (bd.getUint32(i, Endian.little) == _sigEndOfCentralDir) {
        final commentLen = bd.getUint16(i + 20, Endian.little);
        if (i + 22 + commentLen == archiveBytes.length) {
          eocdOffset = i;
          break;
        }
      }
    }
    if (eocdOffset < 0) {
      throw const FormatException('Missing ZIP End of Central Directory record.');
    }

    final totalEntries = bd.getUint16(eocdOffset + 10, Endian.little);
    final cdSize = bd.getUint32(eocdOffset + 12, Endian.little);
    final cdOffset = bd.getUint32(eocdOffset + 16, Endian.little);

    if (cdOffset + cdSize > eocdOffset) {
      throw const FormatException('Corrupt ZIP central directory bounds.');
    }

    final rawInflate = ZLibCodec(raw: true);
    final result = <String, Uint8List>{};
    var cursor = cdOffset;

    for (var idx = 0; idx < totalEntries; idx++) {
      if (cursor + 46 > cdOffset + cdSize) {
        throw const FormatException('Truncated ZIP central directory entry.');
      }
      if (bd.getUint32(cursor, Endian.little) != _sigCentralDirHeader) {
        throw const FormatException('Invalid ZIP central directory signature.');
      }

      final flags = bd.getUint16(cursor + 8, Endian.little);
      final method = bd.getUint16(cursor + 10, Endian.little);
      final expectedCrc = bd.getUint32(cursor + 16, Endian.little);
      final compSize = bd.getUint32(cursor + 20, Endian.little);
      final uncompSize = bd.getUint32(cursor + 24, Endian.little);
      final nameLen = bd.getUint16(cursor + 28, Endian.little);
      final extraLen = bd.getUint16(cursor + 30, Endian.little);
      final commentLen = bd.getUint16(cursor + 32, Endian.little);
      final localHeaderOffset = bd.getUint32(cursor + 42, Endian.little);

      final cdHeaderEnd = cursor + 46 + nameLen + extraLen + commentLen;
      if (cdHeaderEnd > cdOffset + cdSize) {
        throw const FormatException('Truncated ZIP entry metadata.');
      }

      final rawNameBytes = archiveBytes.sublist(cursor + 46, cursor + 46 + nameLen);
      final rawName = utf8.decode(rawNameBytes, allowMalformed: false);
      cursor = cdHeaderEnd;

      // Skip explicit directory entries safely.
      if (rawName.endsWith('/')) continue;

      final safeName = normalizeSafeEntryName(rawName);
      if (result.containsKey(safeName)) {
        throw FormatException('Duplicate entry in ZIP archive: $safeName');
      }

      if ((flags & 0x0001) != 0) {
        throw FormatException('Encrypted ZIP entries are not supported: $safeName');
      }
      if (localHeaderOffset + 30 > cdOffset) {
        throw FormatException('Invalid local file header offset for: $safeName');
      }
      if (bd.getUint32(localHeaderOffset, Endian.little) !=
          _sigLocalFileHeader) {
        throw FormatException('Invalid local file header signature for: $safeName');
      }

      final lfFlags = bd.getUint16(localHeaderOffset + 6, Endian.little);
      final lfNameLen = bd.getUint16(localHeaderOffset + 26, Endian.little);
      final lfExtraLen = bd.getUint16(localHeaderOffset + 28, Endian.little);
      final dataStart = localHeaderOffset + 30 + lfNameLen + lfExtraLen;
      final dataEnd = dataStart + compSize;

      // Respect Central Directory compressed sizes even when data descriptor is flagged.
      if ((lfFlags & _flagDataDescriptor) == 0 && dataEnd > cdOffset) {
        throw FormatException('Truncated compressed payload for: $safeName');
      }
      if (dataEnd > cdOffset) {
        throw FormatException('Payload exceeds central directory bounds: $safeName');
      }

      final compressedSlice = Uint8List.sublistView(archiveBytes, dataStart, dataEnd);
      final Uint8List decompressed;
      if (method == _methodStored) {
        decompressed = Uint8List.fromList(compressedSlice);
      } else if (method == _methodDeflated) {
        try {
          decompressed = Uint8List.fromList(rawInflate.decode(compressedSlice));
        } catch (e) {
          throw FormatException('Corrupt compressed stream for $safeName: $e');
        }
      } else {
        throw FormatException(
          'Unsupported ZIP compression method $method for $safeName',
        );
      }

      if (decompressed.length != uncompSize) {
        throw FormatException('Size mismatch while reading ZIP entry $safeName');
      }
      final actualCrc = crc32(decompressed);
      if (actualCrc != expectedCrc) {
        throw FormatException('CRC-32 mismatch in ZIP entry $safeName');
      }

      result[safeName] = decompressed;
    }

    return result;
  }
}
