import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/security/biometric_auth_service.dart';
import '../../../../core/security/pin_storage_service.dart';
import '../../../../core/widgets/common_app_bar.dart';
import 'change_pin_page.dart';

class SecurityPage extends StatefulWidget {
  final PinStorageService? pinStorageService;
  final BiometricAuthService? biometricAuthService;

  const SecurityPage({
    super.key,
    this.pinStorageService,
    this.biometricAuthService,
  });

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  bool _appLock = false;
  bool _useBiometrics = false;
  int _autoLockSeconds = 120;
  bool _hasPin = false;

  PinStorageService get _pinService =>
      widget.pinStorageService ?? InjectionContainer.pinStorageService;
  BiometricAuthService get _bioService =>
      widget.biometricAuthService ?? InjectionContainer.biometricAuthService;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final settings = await _pinService.getSecuritySettings();
    final hasPin = await _pinService.hasPin();
    if (!mounted) return;
    setState(() {
      _appLock = settings.appLockEnabled;
      _useBiometrics = settings.biometricsEnabled;
      _autoLockSeconds = settings.autoLockSeconds;
      _hasPin = hasPin;
    });
  }

  Future<void> _persistSettings() async {
    await _pinService.saveSecuritySettings(
      SecuritySettings(
        appLockEnabled: _appLock,
        biometricsEnabled: _useBiometrics,
        autoLockSeconds: _autoLockSeconds,
      ),
    );
  }

  Future<void> _toggleAppLock(bool value) async {
    setState(() => _appLock = value);
    await _persistSettings();
    if (!mounted) return;
    if (value && !_hasPin) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Set a 4-digit PIN below to protect access on open'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  Future<void> _toggleBiometrics(bool value) async {
    if (value) {
      final available = await _bioService.isBiometricAvailable();
      if (!mounted) return;
      if (!available) {
        setState(() => _useBiometrics = false);
        await _persistSettings();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Biometric authentication is not available on this device'),
            behavior: SnackBarBehavior.floating,
          ),
        );
        return;
      }
    }
    setState(() => _useBiometrics = value);
    await _persistSettings();
  }

  String _autoLockLabel(int seconds) {
    switch (seconds) {
      case 0:
        return 'Immediately';
      case 60:
        return 'After 1 minute';
      case 300:
        return 'After 5 minutes';
      case 120:
      default:
        return 'After 2 minutes';
    }
  }

  Future<void> _pickAutoLockDuration() async {
    const options = <int>[0, 60, 120, 300];
    final selected = await showModalBottomSheet<int>(
      context: context,
      builder: (sheetContext) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: options
              .map(
                (sec) => ListTile(
                  title: Text(_autoLockLabel(sec)),
                  trailing: sec == _autoLockSeconds
                      ? const Icon(Icons.check, color: AppColors.primaryBlue)
                      : null,
                  onTap: () => Navigator.of(sheetContext).pop(sec),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() => _autoLockSeconds = selected);
      await _persistSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Security',
              subtitle: 'Protect access to your business',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildMobile(),
          tablet: (context) => _buildConstrained(isDesktop: false),
          desktop: (context) => _buildConstrained(isDesktop: true),
        ),
      ),
    );
  }

  Widget _buildMobile() {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [_buildHeader(), const SizedBox(height: 24), _buildContent()],
      ),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(horizontal: isDesktop ? 32 : 24, vertical: 24),
          child: _buildContent(),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(Icons.chevron_left, size: 28),
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
          onPressed: () => Navigator.of(context).maybePop(),
          tooltip: 'Back',
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Security', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Protect access to your business', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _toggleRow(
          'App lock',
          'Ask for a PIN when the app opens',
          _appLock,
          _toggleAppLock,
        ),
        _toggleRow(
          'Use biometrics',
          'Use the device fingerprint or face unlock',
          _useBiometrics,
          _toggleBiometrics,
        ),
        _actionRow(
          'Change app PIN',
          _hasPin ? 'Update your 4-digit PIN (configured)' : 'Set a new 4-digit code',
        ),
        const SizedBox(height: 4),
        _autoLockField(),
        const SizedBox(height: 20),
        Text('Signed-in devices', style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17)),
        const SizedBox(height: 18),
        _deviceRow('This device', 'Android · Last active now', isCurrent: true),
        const SizedBox(height: 8),
        _sessionRow('Web session', 'Chrome · Last active 16 Sep', 'Sign out'),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _toggleRow(String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 18),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTextStyles.cardSubtitle),
              ],
            ),
          ),
          Transform.scale(
            scale: 0.85,
            child: Switch(
              value: value,
              onChanged: onChanged,
              activeTrackColor: AppColors.primaryBlue,
              activeThumbColor: AppColors.textWhite,
              inactiveTrackColor: AppColors.cardBorder,
              inactiveThumbColor: AppColors.textWhite,
            ),
          ),
        ],
      ),
    );
  }

  Widget _actionRow(String title, String subtitle) {
    return InkWell(
      onTap: () async {
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => ChangePinPage(
              pinStorageService: widget.pinStorageService,
            ),
          ),
        );
        await _loadSettings();
      },
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: const BoxDecoration(
          border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
                  const SizedBox(height: 4),
                  Text(subtitle, style: AppTextStyles.cardSubtitle),
                ],
              ),
            ),
            const Icon(Icons.chevron_right, color: AppColors.textPrimary),
          ],
        ),
      ),
    );
  }

  Widget _autoLockField() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Auto-lock', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        InkWell(
          onTap: _pickAutoLockDuration,
          borderRadius: AppDimensions.borderRadiusLarge,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: AppColors.searchBarBg,
              borderRadius: AppDimensions.borderRadiusLarge,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    _autoLockLabel(_autoLockSeconds),
                    style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500),
                  ),
                ),
                const Icon(Icons.keyboard_arrow_down, color: AppColors.textSecondary),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _deviceRow(String title, String subtitle, {required bool isCurrent}) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text(subtitle, style: AppTextStyles.cardSubtitle),
            ],
          ),
        ),
        if (isCurrent)
          Text('Current', style: AppTextStyles.cardSubtitle.copyWith(color: AppColors.textSecondary)),
      ],
    );
  }

  Widget _sessionRow(String title, String subtitle, String actionText) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w700)),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTextStyles.cardSubtitle),
              ],
            ),
          ),
          InkWell(
            onTap: () => ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('Signed out of web session'), behavior: SnackBarBehavior.floating),
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(actionText, style: AppTextStyles.sectionActionLink),
            ),
          ),
        ],
      ),
    );
  }
}
