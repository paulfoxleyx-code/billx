import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/account/domain/entities/auth_phone_number.dart';
import 'package:billx/features/account/domain/usecases/validate_phone_number_usecase.dart';

void main() {
  late ValidatePhoneNumberUseCase useCase;

  setUp(() {
    useCase = const ValidatePhoneNumberUseCase();
  });

  group('ValidatePhoneNumberUseCase (SOLID SRP & Domain Rules)', () {
    test('returns invalid when phone number is completely empty', () {
      final phone = AuthPhoneNumber.empty();
      final result = useCase(phone);

      expect(result.isValid, isFalse);
      expect(result.errorMessage, equals('Please enter a valid phone number'));
    });

    test('returns invalid when phone number is whitespace only', () {
      const phone = AuthPhoneNumber(
        countryCode: '+91',
        countryISOCode: 'IN',
        number: '   ',
      );
      final result = useCase(phone);

      expect(result.isValid, isFalse);
      expect(result.errorMessage, equals('Please enter a valid phone number'));
    });

    test('returns invalid when phone number has no digits (letters only)', () {
      const phone = AuthPhoneNumber(
        countryCode: '+91',
        countryISOCode: 'IN',
        number: 'abcdef',
      );
      final result = useCase(phone);

      expect(result.isValid, isFalse);
      expect(result.errorMessage, equals('Please enter a valid phone number'));
    });

    test('returns invalid when Indian phone number has less than 10 digits', () {
      const phone = AuthPhoneNumber(
        countryCode: '+91',
        countryISOCode: 'IN',
        number: '98765',
      );
      final result = useCase(phone);

      expect(result.isValid, isFalse);
      expect(result.errorMessage, equals('Please enter a valid phone number'));
    });

    test('returns invalid when Indian phone number has more than 10 digits', () {
      const phone = AuthPhoneNumber(
        countryCode: '+91',
        countryISOCode: 'IN',
        number: '9876543210123',
      );
      final result = useCase(phone);

      expect(result.isValid, isFalse);
      expect(result.errorMessage, equals('Please enter a valid phone number'));
    });

    test('returns valid when Indian phone number has exact 10 digits', () {
      const phone = AuthPhoneNumber(
        countryCode: '+91',
        countryISOCode: 'IN',
        number: '9876543210',
      );
      final result = useCase(phone);

      expect(result.isValid, isTrue);
      expect(result.errorMessage, isNull);
    });

    test('returns valid when Indian phone number has 10 digits formatted with spaces', () {
      final phone = AuthPhoneNumber.parse('+91 98765 43210');
      final result = useCase(phone);

      expect(result.isValid, isTrue);
      expect(result.errorMessage, isNull);
    });

    test('validates international numbers (e.g. UAE +971 with 9 digits)', () {
      const phone = AuthPhoneNumber(
        countryCode: '+971',
        countryISOCode: 'AE',
        number: '501234567',
      );
      final result = useCase(phone);

      expect(result.isValid, isTrue);
      expect(result.errorMessage, isNull);
    });

    test('validates US numbers (+1 with 10 digits)', () {
      const phone = AuthPhoneNumber(
        countryCode: '+1',
        countryISOCode: 'US',
        number: '4155552671',
      );
      final result = useCase(phone);

      expect(result.isValid, isTrue);
      expect(result.errorMessage, isNull);
    });
  });
}
