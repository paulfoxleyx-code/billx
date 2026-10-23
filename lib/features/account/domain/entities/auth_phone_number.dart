import 'package:equatable/equatable.dart';

/// Domain entity representing a validated international phone number.
/// Adheres to Domain-Driven Design (DDD) and SOLID principles.
class AuthPhoneNumber extends Equatable {
  final String countryCode; // e.g. "+91"
  final String countryISOCode; // e.g. "IN"
  final String number; // e.g. "9876543210"

  const AuthPhoneNumber({
    required this.countryCode,
    required this.countryISOCode,
    required this.number,
  });

  /// Factory for creating an empty or default Indian phone number
  factory AuthPhoneNumber.empty() {
    return const AuthPhoneNumber(
      countryCode: '+91',
      countryISOCode: 'IN',
      number: '',
    );
  }

  /// Parses a raw phone string (e.g. "+91 98765 43210" or "9876543210")
  factory AuthPhoneNumber.parse(
    String rawPhone, {
    String defaultCountryCode = '+91',
    String defaultISOCode = 'IN',
  }) {
    final clean = rawPhone.trim();
    if (clean.isEmpty) {
      return AuthPhoneNumber(
        countryCode: defaultCountryCode,
        countryISOCode: defaultISOCode,
        number: '',
      );
    }

    if (clean.startsWith('+')) {
      // Find matching dial code prefix or common splits
      final match = RegExp(r'^(\+\d{1,4})\s*(.*)$').firstMatch(clean);
      if (match != null) {
        final code = match.group(1) ?? defaultCountryCode;
        final digits = (match.group(2) ?? '').replaceAll(RegExp(r'\D'), '');
        return AuthPhoneNumber(
          countryCode: code,
          countryISOCode: _isoFromDialCode(code) ?? defaultISOCode,
          number: digits,
        );
      }
    }

    // Otherwise clean all non-digits
    final digitsOnly = clean.replaceAll(RegExp(r'\D'), '');
    return AuthPhoneNumber(
      countryCode: defaultCountryCode,
      countryISOCode: defaultISOCode,
      number: digitsOnly,
    );
  }

  /// Formatted complete phone number e.g. "+91 9876543210" or "+919876543210"
  String get completeNumber {
    final cleanDigits = number.trim().replaceAll(RegExp(r'\s+'), '');
    if (cleanDigits.isEmpty) return '';
    return '$countryCode$cleanDigits';
  }

  /// User-friendly display format with space e.g. "+91 98765 43210"
  String get displayFormatted {
    final cleanDigits = number.trim().replaceAll(RegExp(r'\s+'), '');
    if (cleanDigits.isEmpty) return countryCode;
    return '$countryCode $cleanDigits';
  }

  bool get isEmpty => number.trim().isEmpty;
  bool get isNotEmpty => !isEmpty;

  AuthPhoneNumber copyWith({
    String? countryCode,
    String? countryISOCode,
    String? number,
  }) {
    return AuthPhoneNumber(
      countryCode: countryCode ?? this.countryCode,
      countryISOCode: countryISOCode ?? this.countryISOCode,
      number: number ?? this.number,
    );
  }

  static String? _isoFromDialCode(String dialCode) {
    switch (dialCode) {
      case '+91':
        return 'IN';
      case '+971':
        return 'AE';
      case '+966':
        return 'SA';
      case '+1':
        return 'US';
      case '+44':
        return 'GB';
      case '+61':
        return 'AU';
      case '+65':
        return 'SG';
      default:
        return null;
    }
  }

  @override
  List<Object?> get props => [countryCode, countryISOCode, number];
}
