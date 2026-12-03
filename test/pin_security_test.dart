import 'dart:convert';

import 'package:billx/core/di/injection_container.dart';
import 'package:billx/core/security/biometric_auth_service.dart';
import 'package:billx/core/security/pin_hasher.dart';
import 'package:billx/core/security/pin_storage_service.dart';
import 'package:billx/features/account/data/datasources/account_mock_datasource.dart';
import 'package:billx/features/account/data/datasources/preferences_local_datasource.dart';
import 'package:billx/features/account/domain/entities/onboarding_preferences.dart';
import 'package:billx/features/account/presentation/pages/change_pin_page.dart';
import 'package:billx/features/account/presentation/pages/pin_lock_page.dart';
import 'package:billx/features/account/presentation/pages/security_page.dart';
import 'package:billx/features/account/presentation/utils/onboarding_navigator.dart';
import 'package:billx/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

String _hex(List<int> bytes) =>
    bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();

void main() {
  group('PinHasher PBKDF2-HMAC-SHA256', () {
    test('matches known PBKDF2-HMAC-SHA256 test vectors', () {
      final dk1 = PinHasher.pbkdf2HmacSha256(
        password: utf8.encode('password'),
        salt: utf8.encode('salt'),
        iterations: 1,
        keyLength: 32,
      );
      expect(
        _hex(dk1),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );

      final dk2 = PinHasher.pbkdf2HmacSha256(
        password: utf8.encode('password'),
        salt: utf8.encode('salt'),
        iterations: 2,
        keyLength: 32,
      );
      expect(
        _hex(dk2),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
    });

    test('uses unique random salt per hash and verifies in constant time', () {
      final hashA = PinHasher.hashPin('2580');
      final hashB = PinHasher.hashPin('2580');

      expect(hashA, isNot(equals(hashB)));
      expect(hashA, startsWith('pbkdf2_sha256\$50000\$'));
      expect(hashA.contains('2580'), isFalse);
      expect(PinHasher.verifyPin('2580', hashA), isTrue);
      expect(PinHasher.verifyPin('2580', hashB), isTrue);
      expect(PinHasher.verifyPin('2581', hashA), isFalse);
      expect(PinHasher.verifyPin('2580', 'invalid_format'), isFalse);
    });
  });

  group('PinStorageService & Lockout', () {
    late InMemorySecureKeyValueStore store;
    late DateTime now;
    late PinStorageService service;

    setUp(() {
      store = InMemorySecureKeyValueStore();
      now = DateTime.utc(2026, 6, 1, 12, 0, 0);
      service = PinStorageService(
        store: store,
        clock: () => now,
        iterations: 500,
      );
    });

    test('stores salted hash without any plaintext PIN and verifies', () async {
      final res = await service.setPin(newPin: '4321');
      expect(res.success, isTrue);
      expect(await service.hasPin(), isTrue);

      for (final value in store.rawEntries.values) {
        expect(value.contains('4321'), isFalse);
      }

      final settings = await service.getSecuritySettings();
      expect(settings.appLockEnabled, isTrue);

      final wrong = await service.verifyPin('9999');
      expect(wrong.status, PinVerifyStatus.invalidPin);
      expect(wrong.remainingAttempts, 4);

      final ok = await service.verifyPin('4321');
      expect(ok.status, PinVerifyStatus.success);
    });

    test('rejects malformed PIN and enforces current PIN when updating', () async {
      final badFormat = await service.setPin(newPin: '12a4');
      expect(badFormat.success, isFalse);
      expect(await service.hasPin(), isFalse);

      await service.setPin(newPin: '1122');

      final wrongCurrent =
          await service.setPin(newPin: '3344', currentPin: '0000');
      expect(wrongCurrent.success, isFalse);
      expect(wrongCurrent.errorMessage, contains('4 attempt(s) left'));

      final updated =
          await service.setPin(newPin: '3344', currentPin: '1122');
      expect(updated.success, isTrue);

      expect((await service.verifyPin('1122')).status, PinVerifyStatus.invalidPin);
      expect((await service.verifyPin('3344')).status, PinVerifyStatus.success);
    });

    test('locks out after 5 wrong attempts, blocks valid PIN during cooldown, and escalates', () async {
      await service.setPin(newPin: '7890');

      for (var i = 1; i <= 4; i++) {
        final attempt = await service.verifyPin('0000');
        expect(attempt.status, PinVerifyStatus.invalidPin);
        expect(attempt.remainingAttempts, 5 - i);
      }

      final fifth = await service.verifyPin('0000');
      expect(fifth.status, PinVerifyStatus.lockedOut);
      expect(fifth.lockoutRemaining, const Duration(seconds: 30));

      // Correct PIN must be refused while lockout window is active.
      final blockedCorrect = await service.verifyPin('7890');
      expect(blockedCorrect.status, PinVerifyStatus.lockedOut);

      // Advance past first 30s lockout -> allowed again, and second lockout escalates to 60s.
      now = now.add(const Duration(seconds: 31));
      expect(await service.getRemainingLockout(), isNull);

      for (var i = 0; i < 4; i++) {
        expect((await service.verifyPin('0000')).status, PinVerifyStatus.invalidPin);
      }
      final secondLockout = await service.verifyPin('0000');
      expect(secondLockout.status, PinVerifyStatus.lockedOut);
      expect(secondLockout.lockoutRemaining, const Duration(seconds: 60));

      // Wait out escalation and succeed with valid PIN -> resets lockout counter.
      now = now.add(const Duration(seconds: 61));
      expect((await service.verifyPin('7890')).status, PinVerifyStatus.success);
    });

    test('clears all PIN credentials and settings on clearAll', () async {
      await service.setPin(newPin: '5678');
      await service.saveSecuritySettings(
        const SecuritySettings(
          appLockEnabled: true,
          biometricsEnabled: true,
          autoLockSeconds: 300,
        ),
      );
      await service.clearAll();

      expect(await service.hasPin(), isFalse);
      final settings = await service.getSecuritySettings();
      expect(settings.appLockEnabled, isFalse);
      expect(settings.biometricsEnabled, isFalse);
      expect(settings.autoLockSeconds, 120);
    });
  });

  group('BiometricAuthService & Account Switch Clearing', () {
    test('wraps availability and authentication checks via overrides', () async {
      final bioAvailable = BiometricAuthService(
        canAuthenticateOverride: () async => true,
        authenticateOverride: (_) async => true,
      );
      expect(await bioAvailable.isBiometricAvailable(), isTrue);
      expect(await bioAvailable.authenticate(), isTrue);

      final bioUnavailable = BiometricAuthService(
        canAuthenticateOverride: () async => false,
        authenticateOverride: (_) async => false,
      );
      expect(await bioUnavailable.isBiometricAvailable(), isFalse);
      expect(await bioUnavailable.authenticate(), isFalse);
    });

    testWidgets('switching mobile accounts clears stored device PIN', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final prefDs = PreferencesLocalDataSourceImpl(prefs);
      await prefDs.setLastAuthenticatedPhone('+91 98765 43210');

      final store = InMemorySecureKeyValueStore();
      final pinService = PinStorageService(store: store, iterations: 500);
      await pinService.setPin(newPin: '2468');
      expect(await pinService.hasPin(), isTrue);

      InjectionContainer.init(
        preferencesDataSource: prefDs,
        pinStorageServiceParam: pinService,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => Scaffold(
              body: ElevatedButton(
                onPressed: () {
                  OnboardingNavigator.completeAuthenticatedSignIn(
                    context: context,
                    verifiedPhoneNumber: '+91 91234 56789',
                  );
                },
                child: const Text('Switch'),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Switch'));
      await tester.pumpAndSettle();

      expect(await pinService.hasPin(), isFalse);
    });
  });

  group('ChangePinPage, SecurityPage, PinLockPage & Startup Integration', () {
    testWidgets('ChangePinPage validates input, hashes new PIN, enforces current PIN lockout, and shows honest Forgot PIN dialog', (tester) async {
      final store = InMemorySecureKeyValueStore();
      final pinService = PinStorageService(store: store, iterations: 200);
      bool? popResult;

      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                popResult = await Navigator.of(context).push<bool>(
                  MaterialPageRoute(
                    builder: (_) => ChangePinPage(pinStorageService: pinService),
                  ),
                );
              },
              child: const Text('Open ChangePin'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open ChangePin'));
      await tester.pumpAndSettle();

      // Mismatching new vs confirm -> inline error, stays on page
      await tester.enterText(find.byType(TextField).at(1), '1234');
      await tester.enterText(find.byType(TextField).at(2), '4321');
      await tester.tap(find.text('Save PIN'));
      await tester.pumpAndSettle();
      expect(
        find.text('New PIN and confirmation do not match'),
        findsOneWidget,
      );

      // Valid new PIN -> hashes and pops(true)
      await tester.enterText(find.byType(TextField).at(2), '1234');
      await tester.tap(find.text('Save PIN'));
      await tester.pumpAndSettle();
      expect(popResult, isTrue);
      expect(await pinService.hasPin(), isTrue);

      // Re-open with existing PIN -> test Forgot PIN dialog honesty & wrong-current lockout
      await tester.tap(find.text('Open ChangePin'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Forgot PIN?'));
      await tester.pumpAndSettle(const Duration(seconds: 5));
      await tester.tap(find.text('Forgot PIN?'));
      await tester.pumpAndSettle();
      expect(find.text('Reset forgotten PIN'), findsOneWidget);
      expect(find.text('PIN recovery instructions sent'), findsNothing);
      await tester.tap(find.text('OK'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField).at(1), '5678');
      await tester.enterText(find.byType(TextField).at(2), '5678');
      for (var i = 0; i < 5; i++) {
        await tester.enterText(find.byType(TextField).at(0), '9999');
        await tester.tap(find.text('Save PIN'));
        await tester.pumpAndSettle();
      }
      expect(
        find.textContaining('Too many incorrect attempts.'),
        findsOneWidget,
      );
    });

    testWidgets('SecurityPage persists toggles, biometric check, and auto-lock selection', (tester) async {
      final store = InMemorySecureKeyValueStore();
      final pinService = PinStorageService(store: store, iterations: 200);
      final bioService = BiometricAuthService(
        canAuthenticateOverride: () async => true,
        authenticateOverride: (_) async => true,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SecurityPage(
            pinStorageService: pinService,
            biometricAuthService: bioService,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byType(Switch).first);
      await tester.pumpAndSettle();
      await tester.tap(find.byType(Switch).last);
      await tester.pumpAndSettle();

      await tester.tap(find.text('After 2 minutes'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('After 1 minute'));
      await tester.pumpAndSettle();

      final saved = await pinService.getSecuritySettings();
      expect(saved.appLockEnabled, isTrue);
      expect(saved.biometricsEnabled, isTrue);
      expect(saved.autoLockSeconds, 60);
    });

    testWidgets('PinLockPage locks after failures and unlocks via PIN or biometrics', (tester) async {
      final store = InMemorySecureKeyValueStore();
      var now = DateTime.utc(2026, 6, 1, 12, 0, 0);
      final pinService = PinStorageService(
        store: store,
        clock: () => now,
        iterations: 200,
      );
      await pinService.setPin(newPin: '2580');
      await pinService.saveSecuritySettings(
        const SecuritySettings(
          appLockEnabled: true,
          biometricsEnabled: true,
        ),
      );
      final bioService = BiometricAuthService(
        canAuthenticateOverride: () async => true,
        authenticateOverride: (_) async => true,
      );

      var unlockedCount = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PinLockPage(
            pinStorageService: pinService,
            biometricAuthService: bioService,
            onUnlocked: () => unlockedCount++,
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Trigger lockout with 5 wrong PINs
      for (var i = 0; i < 5; i++) {
        await tester.enterText(find.byKey(const ValueKey('pin_lock_input')), '0000');
        await tester.tap(find.byKey(const ValueKey('pin_lock_submit_button')));
        await tester.pumpAndSettle();
      }
      expect(unlockedCount, 0);
      expect(find.textContaining('Too many incorrect attempts.'), findsOneWidget);

      // Advance clock past lockout and unlock with biometrics button
      now = now.add(const Duration(seconds: 31));
      await tester.tap(find.byKey(const ValueKey('pin_lock_biometric_button')));
      await tester.pumpAndSettle();
      expect(unlockedCount, 1);
    });

    testWidgets('AppStartupGate enforces PinLockPage on cold start when appLockEnabled and PIN set', (tester) async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      final prefDs = PreferencesLocalDataSourceImpl(prefs);
      await prefDs.setAuthenticated(true);
      await prefDs.savePreferences(
        const OnboardingPreferences(
          isOnboardingCompleted: true,
        ),
      );
      await prefDs.setOnboardingStep(OnboardingStep.completed);

      final store = InMemorySecureKeyValueStore();
      final pinService = PinStorageService(store: store, iterations: 200);
      await pinService.setPin(newPin: '1357');

      final mockAccountDs = AccountMockDataSource(isAuthenticated: true);
      InjectionContainer.init(
        isAuthenticated: true,
        preferencesDataSource: prefDs,
        accountDataSourceParam: mockAccountDs,
        pinStorageServiceParam: pinService,
      );

      await tester.pumpWidget(BillXApp(key: UniqueKey()));
      await tester.pumpAndSettle();

      // Locked behind PinLockPage before reaching MainNavigationShell.
      expect(find.text('Unlock BillX'), findsOneWidget);

      await tester.enterText(find.byKey(const ValueKey('pin_lock_input')), '1357');
      await tester.tap(find.byKey(const ValueKey('pin_lock_submit_button')));
      await tester.pumpAndSettle();

      expect(find.text('Unlock BillX'), findsNothing);
    });
  });
}
