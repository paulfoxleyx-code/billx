import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/account/domain/usecases/validate_otp_usecase.dart';

void main() {
  late ValidateOtpUseCase useCase;

  setUp(() {
    useCase = const ValidateOtpUseCase();
  });

  group('ValidateOtpUseCase (SOLID SRP)', () {
    test('returns invalid when otp is null', () {
      final result = useCase(null);
      expect(result.isValid, isFalse);
      expect(result.errorMessage, equals('Enter valid OTP'));
    });

    test('returns invalid when otp is empty string', () {
      final result = useCase('');
      expect(result.isValid, isFalse);
      expect(result.errorMessage, equals('Enter valid OTP'));
    });

    test('returns invalid when otp is whitespace only', () {
      final result = useCase('   ');
      expect(result.isValid, isFalse);
      expect(result.errorMessage, equals('Enter valid OTP'));
    });

    test('returns invalid when otp has fewer than 6 digits', () {
      final result = useCase('12345');
      expect(result.isValid, isFalse);
      expect(result.errorMessage, equals('Enter valid OTP'));
    });

    test('returns invalid when otp contains non-digits', () {
      final result = useCase('abc12');
      expect(result.isValid, isFalse);
      expect(result.errorMessage, equals('Enter valid OTP'));
    });

    test('returns valid when otp has exactly 6 digits', () {
      final result = useCase('123456');
      expect(result.isValid, isTrue);
      expect(result.errorMessage, isNull);
    });
  });
}
