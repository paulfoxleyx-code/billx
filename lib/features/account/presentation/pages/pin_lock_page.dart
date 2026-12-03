import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/security/biometric_auth_service.dart';
import '../../../../core/security/pin_storage_service.dart';

/// App lock screen shown when device PIN lock is enabled and a PIN has been
/// configured, supporting PBKDF2 PIN verification, exponential lockout on
/// repeated failures, and optional biometric unlock via `local_auth`.
class PinLockPage extends StatefulWidget {
  final VoidCallback onUnlocked;
  final PinStorageService? pinStorageService;
  final BiometricAuthService? biometricAuthService;
  final bool? biometricsEnabledOverride;

  const PinLockPage({
    super.key,
    required this.onUnlocked,
    this.pinStorageService,
    this.biometricAuthService,
    this.biometricsEnabledOverride,
  });

  @override
  State<PinLockPage> createState() => _PinLockPageState();
}

class _PinLockPageState extends State<PinLockPage> {
  final TextEditingController _pinController = TextEditingController();
  bool _verifying = false;
  bool _biometricsAvailable = false;
  String? _errorMessage;

  PinStorageService get _pinService =>
      widget.pinStorageService ?? InjectionContainer.pinStorageService;
  BiometricAuthService get _bioService =>
      widget.biometricAuthService ?? InjectionContainer.biometricAuthService;

  @override
  void initState() {
    super.initState();
    _loadState();
  }

  @override
  void dispose() {
    _pinController.dispose();
    super.dispose();
  }

  Future<void> _loadState() async {
    final settings = await _pinService.getSecuritySettings();
    final enabled =
        widget.biometricsEnabledOverride ?? settings.biometricsEnabled;
    final available = enabled ? await _bioService.isBiometricAvailable() : false;
    final lockout = await _pinService.getRemainingLockout();
    if (!mounted) return;
    setState(() {
      _biometricsAvailable = available;
      if (lockout != null) {
        final secs = lockout.inSeconds.clamp(1, 300);
        _errorMessage = 'Too many incorrect attempts. Try again in ${secs}s.';
      }
    });
  }

  Future<void> _submitPin() async {
    if (_verifying) return;
    final pin = _pinController.text.trim();
    if (!PinStorageService.isValidPinFormat(pin)) {
      setState(() => _errorMessage = 'Enter your 4-digit PIN');
      return;
    }

    setState(() {
      _verifying = true;
      _errorMessage = null;
    });

    final result = await _pinService.verifyPin(pin);
    if (!mounted) return;

    switch (result.status) {
      case PinVerifyStatus.success:
      case PinVerifyStatus.noPinConfigured:
        widget.onUnlocked();
        return;
      case PinVerifyStatus.invalidPin:
        _pinController.clear();
        setState(() {
          _verifying = false;
          _errorMessage =
              'Incorrect PIN. ${result.remainingAttempts} attempt(s) left.';
        });
        return;
      case PinVerifyStatus.lockedOut:
        _pinController.clear();
        final secs = (result.lockoutRemaining?.inSeconds ?? 30).clamp(1, 300);
        setState(() {
          _verifying = false;
          _errorMessage = 'Too many incorrect attempts. Try again in ${secs}s.';
        });
        return;
    }
  }

  Future<void> _unlockWithBiometrics() async {
    final ok = await _bioService.authenticate(reason: 'Unlock SM BillX');
    if (!mounted) return;
    if (ok) {
      widget.onUnlocked();
    } else {
      setState(() {
        _errorMessage = 'Biometric check was cancelled or did not match';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 64,
                    height: 64,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: const Icon(
                      Icons.lock_outline,
                      size: 32,
                      color: AppColors.primaryBlue,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    'Unlock BillX',
                    style: AppTextStyles.storeTitle.copyWith(fontSize: 24),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Enter your 4-digit app PIN to continue',
                    style: AppTextStyles.cardSubtitle,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 24),
                  TextField(
                    key: const ValueKey('pin_lock_input'),
                    controller: _pinController,
                    obscureText: true,
                    maxLength: 4,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _submitPin(),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: 'Enter 4-digit PIN',
                      filled: true,
                      fillColor: AppColors.searchBarBg,
                      border: OutlineInputBorder(
                        borderRadius: AppDimensions.borderRadiusLarge,
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 15,
                      ),
                    ),
                  ),
                  if (_errorMessage != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      key: const ValueKey('pin_lock_error'),
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFEF2F2),
                        borderRadius: AppDimensions.borderRadiusLarge,
                        border: Border.all(color: const Color(0xFFFCA5A5)),
                      ),
                      child: Text(
                        _errorMessage!,
                        style: AppTextStyles.cardSubtitle.copyWith(
                          color: const Color(0xFFB91C1C),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: ElevatedButton(
                      key: const ValueKey('pin_lock_submit_button'),
                      onPressed: _verifying ? null : _submitPin,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppDimensions.borderRadiusLarge,
                        ),
                      ),
                      child: Text(_verifying ? 'Verifying...' : 'Unlock'),
                    ),
                  ),
                  if (_biometricsAvailable) ...[
                    const SizedBox(height: 12),
                    SizedBox(
                      width: double.infinity,
                      height: 48,
                      child: OutlinedButton.icon(
                        key: const ValueKey('pin_lock_biometric_button'),
                        onPressed: _unlockWithBiometrics,
                        icon: const Icon(Icons.fingerprint),
                        label: const Text('Unlock with biometrics'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primaryBlue,
                          side: const BorderSide(
                            color: AppColors.primaryBlue,
                            width: 1.5,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: AppDimensions.borderRadiusLarge,
                          ),
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
