import 'package:flutter/material.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';

class ChangePinPage extends StatefulWidget {
  const ChangePinPage({super.key});

  @override
  State<ChangePinPage> createState() => _ChangePinPageState();
}

class _ChangePinPageState extends State<ChangePinPage> {
  late final TextEditingController _currentController;
  late final TextEditingController _newController;
  late final TextEditingController _confirmController;

  @override
  void initState() {
    super.initState();
    _currentController = TextEditingController();
    _newController = TextEditingController();
    _confirmController = TextEditingController();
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
          _pinField(_currentController, hint: 'Enter current 4-digit PIN'),
          _fieldLabel('New 4-digit PIN'),
          _pinField(_newController, hint: 'Enter new 4-digit PIN'),
          _fieldLabel('Confirm new PIN'),
          _pinField(
            _confirmController,
            hint: 'Re-enter new 4-digit PIN',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => Navigator.of(context).pop(),
          ),
          const SizedBox(height: 2),
          _buildNotice(),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton(
              onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('PIN recovery instructions sent'), behavior: SnackBarBehavior.floating),
              ),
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
    return Container(
      decoration: const BoxDecoration(color: AppColors.background, border: Border(top: BorderSide(color: AppColors.cardBorder))),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: ElevatedButton(
            onPressed: () => Navigator.of(context).pop(),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.actionAmber,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 15),
              shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
            ),
            child: Text('Save PIN', style: AppTextStyles.actionButtonText),
          ),
        ),
      ),
    );
  }
}
