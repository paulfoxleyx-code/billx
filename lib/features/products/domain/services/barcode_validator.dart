import 'package:equatable/equatable.dart';

import '../../../account/domain/entities/onboarding_preferences.dart';
import '../entities/product_item.dart';

/// Result returned when allocating a new in-house product barcode.
class GeneratedBarcode extends Equatable {
  final String value;
  final BarcodeType type;

  const GeneratedBarcode({
    required this.value,
    required this.type,
  });

  @override
  List<Object?> get props => [value, type];
}

/// Summary returned after batch-generating missing barcodes in one transaction.
class BulkBarcodeGenerationResult extends Equatable {
  final int updatedCount;
  final List<ProductItem> updatedProducts;

  const BulkBarcodeGenerationResult({
    required this.updatedCount,
    required this.updatedProducts,
  });

  @override
  List<Object?> get props => [updatedCount, updatedProducts];
}

/// Raised when attempting to assign a barcode already used by an active product.
class DuplicateBarcodeException implements Exception {
  final String barcode;
  final String existingProductId;
  final String existingProductName;

  const DuplicateBarcodeException({
    required this.barcode,
    required this.existingProductId,
    required this.existingProductName,
  });

  String get message => 'Already used by $existingProductName';

  @override
  String toString() => message;
}

/// Result of validating a candidate barcode value.
class BarcodeValidationResult extends Equatable {
  final bool isValid;
  final String? errorMessage;
  final BarcodeType? detectedType;

  const BarcodeValidationResult._({
    required this.isValid,
    this.errorMessage,
    this.detectedType,
  });

  const BarcodeValidationResult.valid(BarcodeType type)
      : this._(
          isValid: true,
          detectedType: type,
        );

  const BarcodeValidationResult.invalid(
    String message, {
    BarcodeType? detectedType,
  }) : this._(
          isValid: false,
          errorMessage: message,
          detectedType: detectedType,
        );

  @override
  List<Object?> get props => [isValid, errorMessage, detectedType];
}

/// Pure-Dart GS1 check-digit calculator, symbology detector, validator, and
/// in-house barcode code formatter.
class BarcodeValidator {
  const BarcodeValidator._();

  static const int maxCode128Length = 48;
  static const int maxGeneratedCode128Length = 12;
  static const int maxQrLength = 512;

  static final RegExp _digitsOnly = RegExp(r'^\d+$');

  /// Detects barcode symbology from raw text:
  /// - 13 digits -> [BarcodeType.ean13]
  /// - 12 digits -> [BarcodeType.upca]
  /// - 8 digits  -> [BarcodeType.ean8]
  /// - anything else -> [BarcodeType.code128]
  static BarcodeType detectType(String value) {
    final trimmed = value.trim();
    if (_digitsOnly.hasMatch(trimmed)) {
      if (trimmed.length == 13) return BarcodeType.ean13;
      if (trimmed.length == 12) return BarcodeType.upca;
      if (trimmed.length == 8) return BarcodeType.ean8;
    }
    return BarcodeType.code128;
  }

  /// Computes the standard GS1 Modulo-10 check digit for [payloadWithoutCheck]
  /// (12 digits for EAN-13, 11 digits for UPC-A, 7 digits for EAN-8).
  static int computeGs1CheckDigit(String payloadWithoutCheck) {
    final trimmed = payloadWithoutCheck.trim();
    if (trimmed.isEmpty || !_digitsOnly.hasMatch(trimmed)) {
      throw ArgumentError.value(
        payloadWithoutCheck,
        'payloadWithoutCheck',
        'Must contain only ASCII digits',
      );
    }

    var sum = 0;
    var positionFromRight = 0;
    for (var i = trimmed.length - 1; i >= 0; i--) {
      final digit = trimmed.codeUnitAt(i) - 0x30;
      final weight = positionFromRight.isEven ? 3 : 1;
      sum += digit * weight;
      positionFromRight++;
    }
    return (10 - (sum % 10)) % 10;
  }

  /// Returns `true` if [value] has [length] ASCII digits and a valid GS1
  /// modulo-10 check digit.
  static bool isValidGs1Code(String value, {required int length}) {
    final trimmed = value.trim();
    if (trimmed.length != length || !_digitsOnly.hasMatch(trimmed)) {
      return false;
    }
    final expected = computeGs1CheckDigit(trimmed.substring(0, length - 1));
    final actual = trimmed.codeUnitAt(length - 1) - 0x30;
    return actual == expected;
  }

  /// Validates [rawValue] against [expectedType] if specified, or against
  /// [detectType] otherwise.
  static BarcodeValidationResult validate(
    String rawValue, {
    BarcodeType? expectedType,
  }) {
    final trimmed = rawValue.trim();
    if (trimmed.isEmpty) {
      return const BarcodeValidationResult.invalid('Barcode cannot be empty');
    }

    final type = expectedType ?? detectType(trimmed);
    switch (type) {
      case BarcodeType.ean13:
        return _validateGs1(trimmed, length: 13, label: 'EAN-13', type: type);
      case BarcodeType.upca:
        return _validateGs1(trimmed, length: 12, label: 'UPC-A', type: type);
      case BarcodeType.ean8:
        return _validateGs1(trimmed, length: 8, label: 'EAN-8', type: type);
      case BarcodeType.code128:
        if (trimmed.length > maxCode128Length) {
          return const BarcodeValidationResult.invalid(
            'Code 128 must be at most $maxCode128Length characters',
            detectedType: BarcodeType.code128,
          );
        }
        for (final unit in trimmed.codeUnits) {
          if (unit < 0x20 || unit > 0x7E) {
            return const BarcodeValidationResult.invalid(
              'Code 128 supports printable ASCII characters only',
              detectedType: BarcodeType.code128,
            );
          }
        }
        return const BarcodeValidationResult.valid(BarcodeType.code128);
      case BarcodeType.qr:
        if (trimmed.length > maxQrLength) {
          return const BarcodeValidationResult.invalid(
            'QR code must be at most $maxQrLength characters',
            detectedType: BarcodeType.qr,
          );
        }
        for (final unit in trimmed.codeUnits) {
          final isDisallowedControl =
              (unit < 0x20 && unit != 0x09 && unit != 0x0A && unit != 0x0D) ||
                  unit == 0x7F;
          if (isDisallowedControl) {
            return const BarcodeValidationResult.invalid(
              'QR code contains unsupported control characters',
              detectedType: BarcodeType.qr,
            );
          }
        }
        return const BarcodeValidationResult.valid(BarcodeType.qr);
    }
  }

  static BarcodeValidationResult _validateGs1(
    String trimmed, {
    required int length,
    required String label,
    required BarcodeType type,
  }) {
    if (!_digitsOnly.hasMatch(trimmed) || trimmed.length != length) {
      return BarcodeValidationResult.invalid(
        '$label must be exactly $length digits',
        detectedType: type,
      );
    }
    final expected = computeGs1CheckDigit(trimmed.substring(0, length - 1));
    final actual = trimmed.codeUnitAt(length - 1) - 0x30;
    if (actual != expected) {
      return BarcodeValidationResult.invalid(
        'Invalid $label check digit (expected $expected)',
        detectedType: type,
      );
    }
    return BarcodeValidationResult.valid(type);
  }

  /// Formats a compact Code 128 value (`prefix + 6-digit counter`), capped to
  /// [maxGeneratedCode128Length] (12 chars) so it prints cleanly on 58 mm paper.
  static String buildCode128(String prefix, int sequence) {
    if (sequence < 1) {
      throw ArgumentError.value(sequence, 'sequence', 'Must be >= 1');
    }
    final cleanPrefix = BarcodeSettings.sanitizePrefix(prefix);
    final seqStr = sequence.toString().padLeft(6, '0');
    final combined = '$cleanPrefix$seqStr';
    if (combined.length <= maxGeneratedCode128Length) {
      return combined;
    }
    final maxPrefixLen =
        (maxGeneratedCode128Length - seqStr.length).clamp(0, cleanPrefix.length);
    final truncated = '${cleanPrefix.substring(0, maxPrefixLen)}$seqStr';
    return truncated.length > maxGeneratedCode128Length
        ? truncated.substring(truncated.length - maxGeneratedCode128Length)
        : truncated;
  }

  /// Formats an in-house GS1 `20-29` EAN-13 barcode:
  /// `"2" + 11-digit counter + GS1 check digit`.
  /// Never generates codes in manufacturer GS1 ranges.
  static String buildInHouseEan13(int sequence) {
    if (sequence < 1 || sequence > 99999999999) {
      throw RangeError.range(sequence, 1, 99999999999, 'sequence');
    }
    final payload = '2${sequence.toString().padLeft(11, '0')}';
    final checkDigit = computeGs1CheckDigit(payload);
    return '$payload$checkDigit';
  }

  /// Returns `true` when [value] is a valid GS1 in-house (`20-29`) EAN-13 code.
  static bool isInHouseEan13(String value) {
    final trimmed = value.trim();
    if (!isValidGs1Code(trimmed, length: 13)) return false;
    final prefix2 = int.tryParse(trimmed.substring(0, 2));
    return prefix2 != null && prefix2 >= 20 && prefix2 <= 29;
  }

  /// Normalizes the generation target type to an in-house generatable type
  /// (`code128`, `ean13`, or `qr`), preventing manufacturer EAN-8/UPC-A ranges.
  static BarcodeType resolveGeneratableType(BarcodeType requested) {
    if (requested == BarcodeType.ean13 || requested == BarcodeType.qr) {
      return requested;
    }
    return BarcodeType.code128;
  }

  /// Builds a candidate barcode string for [type] and [sequence].
  static String buildGeneratedCode({
    required BarcodeType type,
    required String code128Prefix,
    required int sequence,
  }) {
    final resolved = resolveGeneratableType(type);
    if (resolved == BarcodeType.ean13) {
      return buildInHouseEan13(sequence);
    }
    return buildCode128(code128Prefix, sequence);
  }
}

/// Centralized visibility guard for product barcode & label UI.
class BarcodeVisibilityHelper {
  const BarcodeVisibilityHelper._();

  /// Barcode controls and labels appear ONLY when:
  /// - [settings.enabled] is `true`
  /// - [businessType] is not [BusinessType.services]
  /// - the product itself is not a service (`!isService`)
  /// - the active business category template enables item codes (`categoryHasItemCode`)
  static bool shouldShowBarcodeUi({
    required BarcodeSettings settings,
    required BusinessType businessType,
    required bool isService,
    required bool categoryHasItemCode,
  }) {
    if (!settings.enabled) return false;
    if (businessType == BusinessType.services) return false;
    if (isService) return false;
    return categoryHasItemCode;
  }
}
