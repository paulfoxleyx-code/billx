import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/account/domain/repositories/auth_repository.dart';
import 'package:billx/features/account/domain/usecases/send_otp_usecase.dart';
import 'package:billx/features/account/domain/usecases/validate_phone_number_usecase.dart';
import 'package:billx/features/account/presentation/bloc/sign_in/sign_in_bloc.dart';
import 'package:billx/features/account/presentation/bloc/sign_in/sign_in_event.dart';
import 'package:billx/features/account/presentation/bloc/sign_in/sign_in_state.dart';

class MockAuthRepository implements AuthRepository {
  String? sentPhoneNumber;
  bool shouldThrow = false;

  @override
  Future<void> sendOtp(String phoneNumber) async {
    if (shouldThrow) {
      throw Exception('Network error sending OTP');
    }
    sentPhoneNumber = phoneNumber;
  }

  @override
  Future<bool> verifyOtp({required String phoneNumber, required String otp}) async {
    return otp == '123456';
  }
}

void main() {
  late MockAuthRepository mockAuthRepository;
  late ValidatePhoneNumberUseCase validateUseCase;
  late SendOtpUseCase sendOtpUseCase;
  late SignInBloc bloc;

  setUp(() {
    mockAuthRepository = MockAuthRepository();
    validateUseCase = const ValidatePhoneNumberUseCase();
    sendOtpUseCase = SendOtpUseCase(mockAuthRepository);
    bloc = SignInBloc(
      validatePhoneNumberUseCase: validateUseCase,
      sendOtpUseCase: sendOtpUseCase,
    );
  });

  tearDown(() {
    bloc.close();
  });

  group('SignInBloc (SOLID SRP & BLoC state management)', () {
    test('initial state has default country code +91 and empty phone', () {
      expect(bloc.state.status, equals(SignInStatus.initial));
      expect(bloc.state.countryCode, equals('+91'));
      expect(bloc.state.countryISOCode, equals('IN'));
      expect(bloc.state.phoneNumber, isEmpty);
      expect(bloc.state.errorMessage, isNull);
    });

    test('SignInPhoneNumberChanged updates state and clears error', () async {
      bloc.add(
        const SignInPhoneNumberChanged(
          phoneNumber: '9876543210',
          countryCode: '+91',
          countryISOCode: 'IN',
        ),
      );

      await expectLater(
        bloc.stream,
        emits(
          predicate<SignInState>(
            (s) =>
                s.phoneNumber == '9876543210' &&
                s.countryCode == '+91' &&
                s.errorMessage == null,
          ),
        ),
      );
    });

    test('SignInCountryChanged updates country code and countryISOCode', () async {
      bloc.add(
        const SignInCountryChanged(
          countryCode: '+971',
          countryISOCode: 'AE',
        ),
      );

      await expectLater(
        bloc.stream,
        emits(
          predicate<SignInState>(
            (s) => s.countryCode == '+971' && s.countryISOCode == 'AE',
          ),
        ),
      );
    });

    test('SignInSubmitted with empty phone emits failure with message and does not send OTP', () async {
      bloc.add(const SignInSubmitted());

      await expectLater(
        bloc.stream,
        emits(
          predicate<SignInState>(
            (s) =>
                s.status == SignInStatus.failure &&
                s.errorMessage == 'Please enter a valid phone number',
          ),
        ),
      );

      expect(mockAuthRepository.sentPhoneNumber, isNull);
    });

    test('SignInSubmitted with invalid phone emits failure and does not send OTP', () async {
      bloc.add(
        const SignInPhoneNumberChanged(
          phoneNumber: '123',
          countryCode: '+91',
          countryISOCode: 'IN',
        ),
      );
      await pumpEventQueue();

      bloc.add(const SignInSubmitted());

      await expectLater(
        bloc.stream,
        emits(
          predicate<SignInState>(
            (s) =>
                s.status == SignInStatus.failure &&
                s.errorMessage == 'Please enter a valid phone number',
          ),
        ),
      );

      expect(mockAuthRepository.sentPhoneNumber, isNull);
    });

    test('SignInSubmitted with valid phone emits loading then success and calls sendOtp', () async {
      bloc.add(
        const SignInPhoneNumberChanged(
          phoneNumber: '9876543210',
          countryCode: '+91',
          countryISOCode: 'IN',
        ),
      );
      await pumpEventQueue();

      bloc.add(const SignInSubmitted());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<SignInState>((s) => s.status == SignInStatus.loading),
          predicate<SignInState>((s) => s.status == SignInStatus.success),
        ]),
      );

      expect(mockAuthRepository.sentPhoneNumber, equals('+919876543210'));
    });
  });
}
