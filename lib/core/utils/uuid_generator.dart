import 'dart:math';

/// Pure-Dart RFC 4122 v4 UUID generator using [Random.secure].
class UuidGenerator {
  UuidGenerator._();

  static final Random _secureRandom = Random.secure();
  static final RegExp _uuidV4Pattern = RegExp(
    r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$',
    caseSensitive: false,
  );

  /// Generates a lowercase RFC 4122 version 4 UUID string.
  static String newUuidV4() {
    final bytes = List<int>.generate(16, (_) => _secureRandom.nextInt(256));
    bytes[6] = (bytes[6] & 0x0f) | 0x40; // version 4
    bytes[8] = (bytes[8] & 0x3f) | 0x80; // variant 1

    String hexByte(int b) => b.toRadixString(16).padLeft(2, '0');

    return '${hexByte(bytes[0])}${hexByte(bytes[1])}${hexByte(bytes[2])}${hexByte(bytes[3])}-'
        '${hexByte(bytes[4])}${hexByte(bytes[5])}-'
        '${hexByte(bytes[6])}${hexByte(bytes[7])}-'
        '${hexByte(bytes[8])}${hexByte(bytes[9])}-'
        '${hexByte(bytes[10])}${hexByte(bytes[11])}${hexByte(bytes[12])}'
        '${hexByte(bytes[13])}${hexByte(bytes[14])}${hexByte(bytes[15])}';
  }

  /// Validates whether [value] matches UUID v4 format.
  static bool isValidUuidV4(String value) => _uuidV4Pattern.hasMatch(value);
}
