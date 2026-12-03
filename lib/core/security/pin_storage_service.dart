import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import 'pin_hasher.dart';

/// Platform-agnostic encrypted key-value store abstraction for sensitive
/// credentials (defaulted in production to [FlutterSecureStorage]).
abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

/// Production [SecureKeyValueStore] backed by hardware Keystore / Keychain
/// via `flutter_secure_storage`.
class FlutterSecureStorageStore implements SecureKeyValueStore {
  final FlutterSecureStorage _storage;

  const FlutterSecureStorageStore([
    this._storage = const FlutterSecureStorage(
      aOptions: AndroidOptions(),
    ),
  ]);

  @override
  Future<String?> read(String key) => _storage.read(key: key);

  @override
  Future<void> write(String key, String value) =>
      _storage.write(key: key, value: value);

  @override
  Future<void> delete(String key) => _storage.delete(key: key);
}

/// Deterministic in-memory [SecureKeyValueStore] for fast unit & widget tests.
class InMemorySecureKeyValueStore implements SecureKeyValueStore {
  final Map<String, String> _entries = <String, String>{};

  Map<String, String> get rawEntries => Map.unmodifiable(_entries);

  @override
  Future<String?> read(String key) async => _entries[key];

  @override
  Future<void> write(String key, String value) async {
    _entries[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _entries.remove(key);
  }
}

enum PinVerifyStatus {
  success,
  invalidPin,
  lockedOut,
  noPinConfigured,
}

class PinVerifyResult {
  final PinVerifyStatus status;
  final int remainingAttempts;
  final Duration? lockoutRemaining;

  const PinVerifyResult._({
    required this.status,
    this.remainingAttempts = 0,
    this.lockoutRemaining,
  });

  const PinVerifyResult.success() : this._(status: PinVerifyStatus.success);

  const PinVerifyResult.noPinConfigured()
      : this._(status: PinVerifyStatus.noPinConfigured);

  const PinVerifyResult.invalidPin(int remainingAttempts)
      : this._(
          status: PinVerifyStatus.invalidPin,
          remainingAttempts: remainingAttempts,
        );

  const PinVerifyResult.lockedOut(Duration remaining)
      : this._(
          status: PinVerifyStatus.lockedOut,
          lockoutRemaining: remaining,
        );
}

class PinUpdateResult {
  final bool success;
  final String? errorMessage;
  final Duration? lockoutRemaining;

  const PinUpdateResult._({
    required this.success,
    this.errorMessage,
    this.lockoutRemaining,
  });

  const PinUpdateResult.ok() : this._(success: true);

  const PinUpdateResult.error(
    String message, {
    Duration? lockoutRemaining,
  }) : this._(
          success: false,
          errorMessage: message,
          lockoutRemaining: lockoutRemaining,
        );
}

class SecuritySettings {
  final bool appLockEnabled;
  final bool biometricsEnabled;
  final int autoLockSeconds;

  const SecuritySettings({
    this.appLockEnabled = false,
    this.biometricsEnabled = false,
    this.autoLockSeconds = 120,
  });

  SecuritySettings copyWith({
    bool? appLockEnabled,
    bool? biometricsEnabled,
    int? autoLockSeconds,
  }) {
    return SecuritySettings(
      appLockEnabled: appLockEnabled ?? this.appLockEnabled,
      biometricsEnabled: biometricsEnabled ?? this.biometricsEnabled,
      autoLockSeconds: autoLockSeconds ?? this.autoLockSeconds,
    );
  }
}

/// Manages device app PIN storage (salted PBKDF2-HMAC-SHA256 inside secure
/// storage), repeated-failure lockouts, and persisted security lock flags.
class PinStorageService {
  static const String keyPinHash = 'billx_secure_pin_hash_v1';
  static const String keyFailedAttempts = 'billx_secure_pin_failures_v1';
  static const String keyLockoutCount = 'billx_secure_pin_lockout_count_v1';
  static const String keyLockoutUntilMs = 'billx_secure_pin_lockout_until_v1';
  static const String keyAppLockEnabled = 'billx_secure_app_lock_v1';
  static const String keyBiometricsEnabled = 'billx_secure_biometrics_v1';
  static const String keyAutoLockSeconds = 'billx_secure_autolock_sec_v1';

  static const int maxAttemptsBeforeLockout = 5;
  static const Duration baseLockoutDuration = Duration(seconds: 30);
  static const Duration maxLockoutDuration = Duration(seconds: 300);

  static final RegExp _fourDigitPin = RegExp(r'^\d{4}$');

  final SecureKeyValueStore _store;
  final DateTime Function() _now;
  final int iterations;

  PinStorageService({
    SecureKeyValueStore? store,
    DateTime Function()? clock,
    this.iterations = PinHasher.defaultIterations,
  })  : _store = store ?? const FlutterSecureStorageStore(),
        _now = clock ?? DateTime.now;

  static bool isValidPinFormat(String pin) =>
      _fourDigitPin.hasMatch(pin.trim());

  Future<bool> hasPin() async {
    try {
      final hash = await _store.read(keyPinHash);
      return hash != null && hash.isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  /// Returns active remaining lockout duration, or `null` if not locked out.
  Future<Duration?> getRemainingLockout() async {
    try {
      final rawUntil = await _store.read(keyLockoutUntilMs);
      if (rawUntil == null || rawUntil.isEmpty) return null;
      final untilMs = int.tryParse(rawUntil);
      if (untilMs == null) return null;
      final nowMs = _now().millisecondsSinceEpoch;
      final diffMs = untilMs - nowMs;
      if (diffMs <= 0) {
        await _store.delete(keyLockoutUntilMs);
        await _store.delete(keyFailedAttempts);
        return null;
      }
      return Duration(milliseconds: diffMs);
    } catch (_) {
      return null;
    }
  }

  /// Verifies [candidatePin] against the stored salted PBKDF2 hash while
  /// enforcing exponential lockout after repeated failures.
  Future<PinVerifyResult> verifyPin(String candidatePin) async {
    final storedHash = await _store.read(keyPinHash);
    if (storedHash == null || storedHash.isEmpty) {
      return const PinVerifyResult.noPinConfigured();
    }

    final remainingLockout = await getRemainingLockout();
    if (remainingLockout != null) {
      return PinVerifyResult.lockedOut(remainingLockout);
    }

    final trimmed = candidatePin.trim();
    if (PinHasher.verifyPin(trimmed, storedHash)) {
      await _store.delete(keyFailedAttempts);
      await _store.delete(keyLockoutUntilMs);
      await _store.delete(keyLockoutCount);
      return const PinVerifyResult.success();
    }

    final failures =
        (int.tryParse(await _store.read(keyFailedAttempts) ?? '') ?? 0) + 1;
    if (failures >= maxAttemptsBeforeLockout) {
      final priorLockouts =
          (int.tryParse(await _store.read(keyLockoutCount) ?? '') ?? 0);
      final multiplier = 1 << priorLockouts.clamp(0, 4);
      final rawDuration = baseLockoutDuration * multiplier;
      final lockoutDuration = rawDuration > maxLockoutDuration
          ? maxLockoutDuration
          : rawDuration;
      final untilMs =
          _now().millisecondsSinceEpoch + lockoutDuration.inMilliseconds;

      await _store.write(keyFailedAttempts, '$failures');
      await _store.write(keyLockoutCount, '${priorLockouts + 1}');
      await _store.write(keyLockoutUntilMs, '$untilMs');
      return PinVerifyResult.lockedOut(lockoutDuration);
    }

    await _store.write(keyFailedAttempts, '$failures');
    return PinVerifyResult.invalidPin(maxAttemptsBeforeLockout - failures);
  }

  /// Sets or changes the 4-digit PIN using a cryptographic random salt and
  /// PBKDF2-HMAC-SHA256 digest. If a PIN already exists, validates [currentPin]
  /// first under lockout protection.
  Future<PinUpdateResult> setPin({
    required String newPin,
    String? currentPin,
  }) async {
    final cleanNew = newPin.trim();
    if (!isValidPinFormat(cleanNew)) {
      return const PinUpdateResult.error('PIN must be exactly 4 digits');
    }

    final alreadyHasPin = await hasPin();
    if (alreadyHasPin) {
      final check = await verifyPin(currentPin ?? '');
      switch (check.status) {
        case PinVerifyStatus.success:
          break;
        case PinVerifyStatus.lockedOut:
          final secs = (check.lockoutRemaining?.inSeconds ?? 30).clamp(1, 300);
          return PinUpdateResult.error(
            'Too many incorrect attempts. Try again in ${secs}s.',
            lockoutRemaining: check.lockoutRemaining,
          );
        case PinVerifyStatus.invalidPin:
          return PinUpdateResult.error(
            'Incorrect current PIN (${check.remainingAttempts} attempt(s) left)',
          );
        case PinVerifyStatus.noPinConfigured:
          break;
      }
    }

    final hashed = PinHasher.hashPin(cleanNew, iterations: iterations);
    await _store.write(keyPinHash, hashed);
    await _store.write(keyAppLockEnabled, 'true');
    await _store.delete(keyFailedAttempts);
    await _store.delete(keyLockoutUntilMs);
    await _store.delete(keyLockoutCount);
    return const PinUpdateResult.ok();
  }

  Future<SecuritySettings> getSecuritySettings() async {
    try {
      final lockRaw = await _store.read(keyAppLockEnabled);
      final bioRaw = await _store.read(keyBiometricsEnabled);
      final autoRaw = await _store.read(keyAutoLockSeconds);
      return SecuritySettings(
        appLockEnabled: lockRaw == 'true',
        biometricsEnabled: bioRaw == 'true',
        autoLockSeconds: int.tryParse(autoRaw ?? '') ?? 120,
      );
    } catch (_) {
      return const SecuritySettings();
    }
  }

  Future<void> saveSecuritySettings(SecuritySettings settings) async {
    try {
      await _store.write(
        keyAppLockEnabled,
        settings.appLockEnabled ? 'true' : 'false',
      );
      await _store.write(
        keyBiometricsEnabled,
        settings.biometricsEnabled ? 'true' : 'false',
      );
      await _store.write(
        keyAutoLockSeconds,
        '${settings.autoLockSeconds}',
      );
    } catch (_) {}
  }

  Future<void> clearAll() async {
    try {
      await _store.delete(keyPinHash);
      await _store.delete(keyFailedAttempts);
      await _store.delete(keyLockoutCount);
      await _store.delete(keyLockoutUntilMs);
      await _store.delete(keyAppLockEnabled);
      await _store.delete(keyBiometricsEnabled);
      await _store.delete(keyAutoLockSeconds);
    } catch (_) {}
  }
}
