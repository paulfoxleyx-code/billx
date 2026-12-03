import 'package:local_auth/local_auth.dart';

/// Wraps `local_auth` safely for optional biometric unlock on supported devices.
class BiometricAuthService {
  final Future<bool> Function()? canAuthenticateOverride;
  final Future<bool> Function(String reason)? authenticateOverride;

  BiometricAuthService({
    this.canAuthenticateOverride,
    this.authenticateOverride,
  });

  final LocalAuthentication _auth = LocalAuthentication();

  Future<bool> isBiometricAvailable() async {
    if (canAuthenticateOverride != null) {
      return canAuthenticateOverride!();
    }
    try {
      final supported = await _auth.isDeviceSupported();
      final canCheck = await _auth.canCheckBiometrics;
      return supported && canCheck;
    } catch (_) {
      return false;
    }
  }

  Future<bool> authenticate({
    String reason = 'Unlock SM BillX',
  }) async {
    if (authenticateOverride != null) {
      return authenticateOverride!(reason);
    }
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
