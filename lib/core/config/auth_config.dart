import 'package:flutter/foundation.dart';

/// Compile-time authentication mode switches.
///
/// Demo OTP (`123456`) is strictly restricted to debug/dev builds started with
/// `--dart-define=DEMO_AUTH=true`. Release builds without a real backend must
/// never fake SMS OTP verification.
class AuthConfig {
  const AuthConfig._();

  static const bool demoAuthFlag =
      bool.fromEnvironment('DEMO_AUTH', defaultValue: false);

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

  /// Demo OTP (`123456` pre-fill + badge) is active ONLY in debug builds when
  /// `--dart-define=DEMO_AUTH=true`. Never enabled in release builds.
  static bool get isDemoAuthEnabled {
    if (isReleaseBuild) return false;
    return _demoAuthOverride ?? demoAuthFlag;
  }

  /// True in release builds compiled without a backend SMS/auth service:
  /// sign-in skips fake OTP verification instead of pretending OTP succeeded.
  static bool get shouldSkipOtpInOfflineRelease =>
      isReleaseBuild && !hasBackendAuth;

  /// True when interactive OTP submission must be refused/disabled rather than
  /// accepting arbitrary codes.
  static bool get shouldDisableOtpVerification =>
      isReleaseBuild && !hasBackendAuth;
}
