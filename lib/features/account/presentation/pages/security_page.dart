import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import 'change_pin_page.dart';

class SecurityPage extends StatefulWidget {
  const SecurityPage({super.key});

  @override
  State<SecurityPage> createState() => _SecurityPageState();
}

class _SecurityPageState extends State<SecurityPage> {
  bool _isSaving = false;
  late bool _initialAppLock;
  late bool _initialUseBiometrics;
  late bool _appLock;
  late bool _useBiometrics;

  @override
  void initState() {
    super.initState();
    _initialAppLock = true;
    _initialUseBiometrics = true;
    _appLock = _initialAppLock;
    _useBiometrics = _initialUseBiometrics;
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    return _appLock != _initialAppLock || _useBiometrics != _initialUseBiometrics;
  }

  void _saveSettings() {
    _isSaving = true;
    _initialAppLock = _appLock;
    _initialUseBiometrics = _useBiometrics;
    setState(() {
      _isSaving = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Security settings saved'), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return PopScope(
      canPop: !_hasChanges,
      onPopInvokedWithResult: (didPop, result) async {
        if (didPop || _isSaving) return;
        final discard = await UnsavedChangesDialog.show(context);
        if (discard && context.mounted) {
          _isSaving = true;
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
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
        bottomNavigationBar: _buildBottomBar(context),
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
          (value) => setState(() => _appLock = value),
        ),
        _toggleRow(
          'Use biometrics',
          'Use the device fingerprint or face unlock',
          _useBiometrics,
          (value) => setState(() => _useBiometrics = value),
        ),
        _actionRow('Change app PIN', 'Set a new 4-digit code'),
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
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(builder: (_) => const ChangePinPage()),
      ),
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
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: AppColors.searchBarBg,
            borderRadius: AppDimensions.borderRadiusLarge,
          ),
          child: Text('After 2 minutes', style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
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

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: AppColors.cardBorder)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
      child: SafeArea(
        top: false,
        child: SizedBox(
          height: 56,
          width: double.infinity,
          child: ElevatedButton(
            onPressed: _hasChanges ? _saveSettings : null,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: Colors.white,
              disabledBackgroundColor: AppColors.cardBorder.withValues(alpha: 0.5),
              disabledForegroundColor: AppColors.textSecondary.withValues(alpha: 0.6),
              elevation: 0,
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Save Settings', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16)),
          ),
        ),
      ),
    );
  }
}
