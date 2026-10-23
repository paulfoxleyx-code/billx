import 'package:flutter_test/flutter_test.dart';
import 'package:billx/features/account/domain/repositories/auth_repository.dart';
import 'package:billx/features/account/domain/usecases/validate_otp_usecase.dart';
import 'package:billx/features/account/domain/usecases/verify_otp_usecase.dart';
import 'package:billx/features/account/presentation/bloc/verify_otp/verify_otp_bloc.dart';
import 'package:billx/features/account/presentation/bloc/verify_otp/verify_otp_event.dart';
import 'package:billx/features/account/presentation/bloc/verify_otp/verify_otp_state.dart';

class MockAuthRepository implements AuthRepository {
  bool shouldSucceed = true;
  String? verifiedPhone;
  String? verifiedOtp;

  @override
  Future<void> sendOtp(String phoneNumber) async {}

  @override
  Future<bool> verifyOtp({required String phoneNumber, required String otp}) async {
    verifiedPhone = phoneNumber;
    verifiedOtp = otp;
    return shouldSucceed;
  }
}

void main() {
  late MockAuthRepository mockRepository;
  late ValidateOtpUseCase validateUseCase;
  late VerifyOtpUseCase verifyUseCase;
  late VerifyOtpBloc bloc;

  setUp(() {
    mockRepository = MockAuthRepository();
    validateUseCase = const ValidateOtpUseCase();
    verifyUseCase = VerifyOtpUseCase(mockRepository);
    bloc = VerifyOtpBloc(
      validateOtpUseCase: validateUseCase,
      verifyOtpUseCase: verifyUseCase,
      phoneNumber: '+91 98765 43210',
    );
  });

  tearDown(() {
    bloc.close();
  });

  group('VerifyOtpBloc (SOLID SRP & BLoC)', () {
    test('initial state has initial status and empty error', () {
      expect(bloc.state.status, equals(VerifyOtpStatus.initial));
      expect(bloc.state.errorMessage, isNull);
    });

    test('VerifyOtpCodeChanged updates code and clears error', () async {
      bloc.add(const VerifyOtpCodeChanged('123456'));

      await expectLater(
        bloc.stream,
        emits(
          predicate<VerifyOtpState>(
            (s) => s.otpCode == '123456' && s.errorMessage == null,
          ),
        ),
      );
    });

    test('VerifyOtpSubmitted with empty OTP emits failure and does not verify', () async {
      bloc.add(const VerifyOtpSubmitted());

      await expectLater(
        bloc.stream,
        emits(
          predicate<VerifyOtpState>(
            (s) =>
                s.status == VerifyOtpStatus.failure &&
                s.errorMessage == 'Enter valid OTP',
          ),
        ),
      );

      expect(mockRepository.verifiedOtp, isNull);
    });

    test('VerifyOtpSubmitted with invalid OTP emits failure and does not verify', () async {
      bloc.add(const VerifyOtpCodeChanged('123'));
      await pumpEventQueue();

      bloc.add(const VerifyOtpSubmitted());

      await expectLater(
        bloc.stream,
        emits(
          predicate<VerifyOtpState>(
            (s) =>
                s.status == VerifyOtpStatus.failure &&
                s.errorMessage == 'Enter valid OTP',
          ),
        ),
      );

      expect(mockRepository.verifiedOtp, isNull);
    });

    test('VerifyOtpSubmitted with valid OTP emits loading then success', () async {
      bloc.add(const VerifyOtpCodeChanged('123456'));
      await pumpEventQueue();

      bloc.add(const VerifyOtpSubmitted());

      await expectLater(
        bloc.stream,
        emitsInOrder([
          predicate<VerifyOtpState>((s) => s.status == VerifyOtpStatus.loading),
          predicate<VerifyOtpState>((s) => s.status == VerifyOtpStatus.success),
        ]),
      );

      expect(mockRepository.verifiedOtp, equals('123456'));
    });
  });
}
