import 'package:flutter/foundation.dart';

/// Compile-time authentication mode switches.
///
/// Dummy/demo OTP (`123456`) is enabled by default in all builds when no
/// backend auth service is wired, unless disabled via `--dart-define=DEMO_AUTH=false`
/// or `--dart-define=HAS_BACKEND_AUTH=true`.
class AuthConfig {
  const AuthConfig._();

  static const bool demoAuthFlag =
      bool.fromEnvironment('DEMO_AUTH', defaultValue: true);

  static const bool hasBackendAuthFlag =
      bool.fromEnvironment('HAS_BACKEND_AUTH', defaultValue: false);

  static bool? _isReleaseOverride;
  static bool? _demoAuthOverride;
  static bool? _hasBackendAuthOverride;

  /// Test-only overrides so unit and widget tests can verify release, dev
  /// with `--dart-define=DEMO_AUTH=true`, and backend modes cleanly.
  @visibleForTesting
  static void setTestOverrides({
    bool? isReleaseOverride,
    bool? demoAuth,
    bool? hasBackendAuth,
  }) {
    _isReleaseOverride = isReleaseOverride;
    _demoAuthOverride = demoAuth;
    _hasBackendAuthOverride = hasBackendAuth;
  }

  @visibleForTesting
  static void resetTestOverrides() {
    _isReleaseOverride = null;
    _demoAuthOverride = null;
    _hasBackendAuthOverride = null;
  }

  static bool get isReleaseBuild => _isReleaseOverride ?? !kDebugMode;

  static bool get hasBackendAuth =>
      _hasBackendAuthOverride ?? hasBackendAuthFlag;

  /// Dummy OTP (`123456`) is active when no backend auth is wired
  /// (unless `--dart-define=DEMO_AUTH=false`).
  /// Automatically suppressed when `HAS_BACKEND_AUTH=true`.
  static bool get isDemoAuthEnabled {
    if (hasBackendAuth) return false;
    return _demoAuthOverride ?? demoAuthFlag;
  }

  /// Sign-in always proceeds through OTP verification (`VerifyOtpPage`)
  /// using dummy OTP until a backend SMS/auth service is configured.
  static bool get shouldSkipOtpInOfflineRelease => false;

  /// True when interactive OTP submission must be refused/disabled because
  /// neither a backend auth service nor dummy OTP is enabled.
  static bool get shouldDisableOtpVerification =>
      !hasBackendAuth && !isDemoAuthEnabled;
}
