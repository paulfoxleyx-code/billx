import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/security/pin_storage_service.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';

class ChangePinPage extends StatefulWidget {
  final PinStorageService? pinStorageService;

  const ChangePinPage({super.key, this.pinStorageService});

  @override
  State<ChangePinPage> createState() => _ChangePinPageState();
}

class _ChangePinPageState extends State<ChangePinPage> {
  late final TextEditingController _currentController;
  late final TextEditingController _newController;
  late final TextEditingController _confirmController;
  bool _hasExistingPin = false;
  bool _isSaving = false;
  String? _errorMessage;

  PinStorageService get _pinService =>
      widget.pinStorageService ?? InjectionContainer.pinStorageService;

  @override
  void initState() {
    super.initState();
    _currentController = TextEditingController();
    _newController = TextEditingController();
    _confirmController = TextEditingController();
    _loadPinStatus();
  }

  Future<void> _loadPinStatus() async {
    final hasPin = await _pinService.hasPin();
    final lockout = await _pinService.getRemainingLockout();
    if (!mounted) return;
    setState(() {
      _hasExistingPin = hasPin;
      if (lockout != null) {
        final secs = lockout.inSeconds.clamp(1, 300);
        _errorMessage = 'Too many incorrect attempts. Try again in ${secs}s.';
      }
    });
  }

  Future<void> _savePin() async {
    if (_isSaving) return;
    final newPin = _newController.text.trim();
    final confirmPin = _confirmController.text.trim();

    if (!PinStorageService.isValidPinFormat(newPin)) {
      setState(() => _errorMessage = 'New PIN must be exactly 4 digits');
      return;
    }
    if (newPin != confirmPin) {
      setState(() => _errorMessage = 'New PIN and confirmation do not match');
      return;
    }
    if (_hasExistingPin && _currentController.text.trim().isEmpty) {
      setState(() => _errorMessage = 'Enter your current 4-digit PIN');
      return;
    }

    setState(() {
      _isSaving = true;
      _errorMessage = null;
    });

    final result = await _pinService.setPin(
      newPin: newPin,
      currentPin: _currentController.text,
    );
    if (!mounted) return;

    if (!result.success) {
      setState(() {
        _isSaving = false;
        _errorMessage = result.errorMessage ?? 'Unable to update PIN';
      });
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('App PIN saved securely'),
        behavior: SnackBarBehavior.floating,
      ),
    );
    Navigator.of(context).pop(true);
  }

  Future<void> _showForgotPinDialog() async {
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset forgotten PIN'),
        content: const Text(
          'Your app PIN is protected with a one-way salted hash on this device '
          'and cannot be recovered by SMS. To reset it, sign out from Account '
          'and sign back in with your mobile number.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _currentController.dispose();
    _newController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? const CommonAppBar(
              title: 'Change PIN',
              subtitle: 'Secure access on this device',
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(isDesktop: false),
          tablet: (context) => _buildConstrained(isDesktop: false),
          desktop: (context) => _buildConstrained(isDesktop: true),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildConstrained({required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
        child: _buildContent(isDesktop: isDesktop, showHeader: false),
      ),
    );
  }

  Widget _buildContent({required bool isDesktop, bool showHeader = true}) {
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(isDesktop ? 32 : 20, 18, isDesktop ? 32 : 20, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (showHeader) ...[
            _buildHeader(),
            const SizedBox(height: 28),
          ],
          _fieldLabel('Current PIN'),
          _pinField(
            _currentController,
            hint: _hasExistingPin
                ? 'Enter current 4-digit PIN'
                : 'No PIN set yet (optional)',
          ),
          _fieldLabel('New 4-digit PIN'),
          _pinField(_newController, hint: 'Enter new 4-digit PIN'),
          _fieldLabel('Confirm new PIN'),
          _pinField(
            _confirmController,
            hint: 'Re-enter new 4-digit PIN',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _savePin(),
          ),
          if (_errorMessage != null) ...[
            Container(
              key: const ValueKey('change_pin_error'),
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 14),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
          const SizedBox(height: 2),
          _buildNotice(),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: _showForgotPinDialog,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryBlue,
                side: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
              ),
              child: Text('Forgot PIN?', style: AppTextStyles.actionButtonText.copyWith(color: AppColors.primaryBlue)),
            ),
          ),
        ],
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
              Text('Change PIN', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Secure access on this device', style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
    );
  }

  Widget _pinField(
    TextEditingController controller, {
    String? hint,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        obscureText: true,
        maxLength: 4,
        keyboardType: TextInputType.number,
        textInputAction: textInputAction ?? TextInputAction.next,
        onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
        decoration: InputDecoration(
          counterText: '',
          hintText: hint ?? 'Enter 4-digit PIN',
          hintStyle: AppTextStyles.cardSubtitle.copyWith(
            color: const Color(0xFF94A3B8),
            fontSize: 15,
          ),
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        ),
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text('Choose a PIN you do not use for your bank account.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _isSaving ? null : _savePin,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
          ),
          child: Text('Save PIN', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white, fontSize: 16)),
        ),
      ),
    );
  }
}
