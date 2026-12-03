import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

/// Salted PBKDF2-HMAC-SHA256 password/PIN hashing & constant-time verifier
/// implemented in pure Dart without storing any plaintext secrets.
class PinHasher {
  const PinHasher._();

  static const String algorithmPrefix = 'pbkdf2_sha256';
  static const int defaultIterations = 50000;
  static const int saltLengthBytes = 16;
  static const int digestLengthBytes = 32;

  static final List<int> _primes64 = <int>[
    2, 3, 5, 7, 11, 13, 17, 19, 23, 29, 31, 37, 41, 43, 47, 53,
    59, 61, 67, 71, 73, 79, 83, 89, 97, 101, 103, 107, 109, 113, 127, 131,
    137, 139, 149, 151, 157, 163, 167, 173, 179, 181, 191, 193, 197, 199, 211, 223,
    227, 229, 233, 239, 241, 251, 257, 263, 269, 271, 277, 281, 283, 293, 307, 311,
  ];

  static final Uint32List _iv = _computeInitialHashValues();
  static final Uint32List _k = _computeRoundConstants();

  static Uint32List _computeInitialHashValues() {
    final out = Uint32List(8);
    for (var i = 0; i < 8; i++) {
      final root = sqrt(_primes64[i].toDouble());
      final frac = root - root.floorToDouble();
      out[i] = (frac * 4294967296.0).floor() & 0xFFFFFFFF;
    }
    return out;
  }

  static Uint32List _computeRoundConstants() {
    final out = Uint32List(64);
    for (var i = 0; i < 64; i++) {
      final cbrt = pow(_primes64[i].toDouble(), 1.0 / 3.0);
      final frac = cbrt - cbrt.floorToDouble();
      out[i] = (frac * 4294967296.0).floor() & 0xFFFFFFFF;
    }
    return out;
  }

  static int _rotr(int x, int n) =>
      ((x & 0xFFFFFFFF) >>> n) | ((x << (32 - n)) & 0xFFFFFFFF);

  /// Standard SHA-256 digest over raw bytes.
  static Uint8List sha256(List<int> input) {
    final bitLen = input.length * 8;
    final zeroPadLen = (55 - input.length) % 64;
    final paddedLen = input.length + 1 + (zeroPadLen < 0 ? zeroPadLen + 64 : zeroPadLen) + 8;
    final msg = Uint8List(paddedLen);
    msg.setRange(0, input.length, input);
    msg[input.length] = 0x80;

    final bd = ByteData.sublistView(msg);
    bd.setUint32(paddedLen - 8, (bitLen ~/ 0x100000000) & 0xFFFFFFFF);
    bd.setUint32(paddedLen - 4, bitLen & 0xFFFFFFFF);

    final h = Uint32List.fromList(_iv);
    final w = Uint32List(64);

    for (var offset = 0; offset < paddedLen; offset += 64) {
      for (var i = 0; i < 16; i++) {
        w[i] = bd.getUint32(offset + i * 4);
      }
      for (var i = 16; i < 64; i++) {
        final s0 = _rotr(w[i - 15], 7) ^ _rotr(w[i - 15], 18) ^ (w[i - 15] >>> 3);
        final s1 = _rotr(w[i - 2], 17) ^ _rotr(w[i - 2], 19) ^ (w[i - 2] >>> 10);
        w[i] = (w[i - 16] + s0 + w[i - 7] + s1) & 0xFFFFFFFF;
      }

      var a = h[0];
      var b = h[1];
      var c = h[2];
      var d = h[3];
      var e = h[4];
      var f = h[5];
      var g = h[6];
      var hh = h[7];

      for (var i = 0; i < 64; i++) {
        final s1 = _rotr(e, 6) ^ _rotr(e, 11) ^ _rotr(e, 25);
        final ch = (e & f) ^ ((~e) & g);
        final temp1 = (hh + s1 + ch + _k[i] + w[i]) & 0xFFFFFFFF;
        final s0 = _rotr(a, 2) ^ _rotr(a, 13) ^ _rotr(a, 22);
        final maj = (a & b) ^ (a & c) ^ (b & c);
        final temp2 = (s0 + maj) & 0xFFFFFFFF;

        hh = g;
        g = f;
        f = e;
        e = (d + temp1) & 0xFFFFFFFF;
        d = c;
        c = b;
        b = a;
        a = (temp1 + temp2) & 0xFFFFFFFF;
      }

      h[0] = (h[0] + a) & 0xFFFFFFFF;
      h[1] = (h[1] + b) & 0xFFFFFFFF;
      h[2] = (h[2] + c) & 0xFFFFFFFF;
      h[3] = (h[3] + d) & 0xFFFFFFFF;
      h[4] = (h[4] + e) & 0xFFFFFFFF;
      h[5] = (h[5] + f) & 0xFFFFFFFF;
      h[6] = (h[6] + g) & 0xFFFFFFFF;
      h[7] = (h[7] + hh) & 0xFFFFFFFF;
    }

    final digest = Uint8List(32);
    final outBd = ByteData.sublistView(digest);
    for (var i = 0; i < 8; i++) {
      outBd.setUint32(i * 4, h[i]);
    }
    return digest;
  }

  /// Standard HMAC-SHA256 authentication tag.
  static Uint8List hmacSha256(List<int> key, List<int> message) {
    const blockSize = 64;
    final keyBlock = Uint8List(blockSize);
    if (key.length > blockSize) {
      final hashedKey = sha256(key);
      keyBlock.setRange(0, hashedKey.length, hashedKey);
    } else {
      keyBlock.setRange(0, key.length, key);
    }

    final iKeyPad = Uint8List(blockSize + message.length);
    final oKeyPad = Uint8List(blockSize + 32);
    for (var i = 0; i < blockSize; i++) {
      iKeyPad[i] = keyBlock[i] ^ 0x36;
      oKeyPad[i] = keyBlock[i] ^ 0x5C;
    }
    iKeyPad.setRange(blockSize, blockSize + message.length, message);
    final inner = sha256(iKeyPad);
    oKeyPad.setRange(blockSize, blockSize + 32, inner);
    return sha256(oKeyPad);
  }

  /// RFC 2898 PBKDF2-HMAC-SHA256 key derivation.
  static Uint8List pbkdf2HmacSha256({
    required List<int> password,
    required List<int> salt,
    required int iterations,
    int keyLength = digestLengthBytes,
  }) {
    if (iterations < 1) {
      throw ArgumentError.value(iterations, 'iterations', 'Must be >= 1');
    }
    final blocks = (keyLength + 31) ~/ 32;
    final dk = Uint8List(blocks * 32);

    for (var blockIndex = 1; blockIndex <= blocks; blockIndex++) {
      final saltBlock = Uint8List(salt.length + 4);
      saltBlock.setRange(0, salt.length, salt);
      ByteData.sublistView(saltBlock).setUint32(salt.length, blockIndex);

      var u = hmacSha256(password, saltBlock);
      final t = Uint8List.fromList(u);

      for (var iter = 2; iter <= iterations; iter++) {
        u = hmacSha256(password, u);
        for (var j = 0; j < 32; j++) {
          t[j] ^= u[j];
        }
      }

      dk.setRange((blockIndex - 1) * 32, blockIndex * 32, t);
    }

    return Uint8List.sublistView(dk, 0, keyLength);
  }

  /// Generates a salted PBKDF2-HMAC-SHA256 credential string:
  /// `pbkdf2_sha256$<iterations>$<base64Salt>$<base64Hash>`.
  static String hashPin(
    String pin, {
    int iterations = defaultIterations,
    Uint8List? saltOverride,
  }) {
    final salt = saltOverride ?? _generateRandomBytes(saltLengthBytes);
    final derived = pbkdf2HmacSha256(
      password: utf8.encode(pin),
      salt: salt,
      iterations: iterations,
      keyLength: digestLengthBytes,
    );
    return '$algorithmPrefix\$$iterations\$${base64Encode(salt)}\$${base64Encode(derived)}';
  }

  /// Verifies [candidatePin] against an encoded hash using constant-time compare.
  static bool verifyPin(String candidatePin, String encodedHash) {
    final parts = encodedHash.split(r'$');
    if (parts.length != 4 || parts[0] != algorithmPrefix) {
      return false;
    }
    final iterations = int.tryParse(parts[1]);
    if (iterations == null || iterations < 1) {
      return false;
    }
    try {
      final salt = base64Decode(parts[2]);
      final expected = base64Decode(parts[3]);
      if (salt.isEmpty || expected.isEmpty) return false;
      final actual = pbkdf2HmacSha256(
        password: utf8.encode(candidatePin),
        salt: salt,
        iterations: iterations,
        keyLength: expected.length,
      );
      return _constantTimeEquals(actual, expected);
    } catch (_) {
      return false;
    }
  }

  static Uint8List _generateRandomBytes(int length) {
    final rng = Random.secure();
    final bytes = Uint8List(length);
    for (var i = 0; i < length; i++) {
      bytes[i] = rng.nextInt(256);
    }
    return bytes;
  }

  static bool _constantTimeEquals(List<int> a, List<int> b) {
    if (a.length != b.length) return false;
    var diff = 0;
    for (var i = 0; i < a.length; i++) {
      diff |= a[i] ^ b[i];
    }
    return diff == 0;
  }
}
