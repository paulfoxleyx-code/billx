import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';

/// My Contact Details Page:
/// Allows the merchant to manage contact numbers, email, WhatsApp communication,
/// physical store location address, and invoice communication print preferences.
class MyContactDetailsPage extends StatefulWidget {
  final UserProfile profile;

  const MyContactDetailsPage({super.key, required this.profile});

  @override
  State<MyContactDetailsPage> createState() => _MyContactDetailsPageState();
}

class _MyContactDetailsPageState extends State<MyContactDetailsPage> {
  late final TextEditingController _phoneController;
  late final TextEditingController _altPhoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _websiteController;
  late final TextEditingController _streetController;
  late final TextEditingController _landmarkController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _pinCodeController;

  bool _usePrimaryForWhatsApp = true;
  bool _printPhoneOnInvoices = true;
  bool _printEmailOnInvoices = true;
  bool _printAddressOnInvoices = true;

  bool _isEditing = false;
  bool _isSaving = false;

  late String _initialPhone;
  late String _initialAltPhone;
  late String _initialEmail;
  late String _initialWebsite;
  late String _initialStreet;
  late String _initialLandmark;
  late String _initialCity;
  late String _initialState;
  late String _initialPinCode;
  late bool _initialUsePrimaryForWhatsApp;
  late bool _initialPrintPhoneOnInvoices;
  late bool _initialPrintEmailOnInvoices;
  late bool _initialPrintAddressOnInvoices;

  @override
  void initState() {
    super.initState();

    OnboardingPreferences prefs = const OnboardingPreferences();
    try {
      final bloc = context.read<AccountBloc>();
      if (bloc.state is AccountLoadedState) {
        prefs = (bloc.state as AccountLoadedState).preferences;
      }
    } catch (_) {}

    _initialPhone = widget.profile.phoneNumber;
    _initialAltPhone = '';
    _initialEmail = widget.profile.email;
    _initialWebsite = widget.profile.domain;

    final addrParts = widget.profile.address.split(',');
    _initialStreet = addrParts.isNotEmpty && addrParts[0].trim().isNotEmpty
        ? addrParts[0].trim()
        : '';
    _initialLandmark = addrParts.length > 3 ? addrParts[1].trim() : '';
    _initialCity = prefs.city.isNotEmpty
        ? prefs.city
        : (addrParts.length > 1 ? addrParts[addrParts.length - 2].trim() : '');
    _initialState = prefs.state.isNotEmpty
        ? prefs.state
        : (addrParts.isNotEmpty ? addrParts.last.trim() : '');
    _initialPinCode = '';

    _initialUsePrimaryForWhatsApp = true;
    _initialPrintPhoneOnInvoices = true;
    _initialPrintEmailOnInvoices = true;
    _initialPrintAddressOnInvoices = true;

    _phoneController = TextEditingController(text: _initialPhone);
    _altPhoneController = TextEditingController(text: _initialAltPhone);
    _emailController = TextEditingController(text: _initialEmail);
    _websiteController = TextEditingController(text: _initialWebsite);
    _streetController = TextEditingController(text: _initialStreet);
    _landmarkController = TextEditingController(text: _initialLandmark);
    _cityController = TextEditingController(text: _initialCity);
    _stateController = TextEditingController(text: _initialState);
    _pinCodeController = TextEditingController(text: _initialPinCode);

    _usePrimaryForWhatsApp = _initialUsePrimaryForWhatsApp;
    _printPhoneOnInvoices = _initialPrintPhoneOnInvoices;
    _printEmailOnInvoices = _initialPrintEmailOnInvoices;
    _printAddressOnInvoices = _initialPrintAddressOnInvoices;

    for (final c in [
      _phoneController,
      _altPhoneController,
      _emailController,
      _websiteController,
      _streetController,
      _landmarkController,
      _cityController,
      _stateController,
      _pinCodeController,
    ]) {
      c.addListener(_onFieldChanged);
    }
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    return _phoneController.text.trim() != _initialPhone ||
        _altPhoneController.text.trim() != _initialAltPhone ||
        _emailController.text.trim() != _initialEmail ||
        _websiteController.text.trim() != _initialWebsite ||
        _streetController.text.trim() != _initialStreet ||
        _landmarkController.text.trim() != _initialLandmark ||
        _cityController.text.trim() != _initialCity ||
        _stateController.text.trim() != _initialState ||
        _pinCodeController.text.trim() != _initialPinCode ||
        _usePrimaryForWhatsApp != _initialUsePrimaryForWhatsApp ||
        _printPhoneOnInvoices != _initialPrintPhoneOnInvoices ||
        _printEmailOnInvoices != _initialPrintEmailOnInvoices ||
        _printAddressOnInvoices != _initialPrintAddressOnInvoices;
  }

  void _resetToInitial() {
    _phoneController.text = _initialPhone;
    _altPhoneController.text = _initialAltPhone;
    _emailController.text = _initialEmail;
    _websiteController.text = _initialWebsite;
    _streetController.text = _initialStreet;
    _landmarkController.text = _initialLandmark;
    _cityController.text = _initialCity;
    _stateController.text = _initialState;
    _pinCodeController.text = _initialPinCode;
    _usePrimaryForWhatsApp = _initialUsePrimaryForWhatsApp;
    _printPhoneOnInvoices = _initialPrintPhoneOnInvoices;
    _printEmailOnInvoices = _initialPrintEmailOnInvoices;
    _printAddressOnInvoices = _initialPrintAddressOnInvoices;
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _altPhoneController.dispose();
    _emailController.dispose();
    _websiteController.dispose();
    _streetController.dispose();
    _landmarkController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _pinCodeController.dispose();
    super.dispose();
  }

  void _save() {
    final phone = _phoneController.text.trim();
    final email = _emailController.text.trim();
    if (phone.isEmpty) return;

    _isSaving = true;
    _initialPhone = phone;
    _initialAltPhone = _altPhoneController.text.trim();
    _initialEmail = email;
    _initialWebsite = _websiteController.text.trim();
    _initialStreet = _streetController.text.trim();
    _initialLandmark = _landmarkController.text.trim();
    _initialCity = _cityController.text.trim();
    _initialState = _stateController.text.trim();
    _initialPinCode = _pinCodeController.text.trim();
    _initialUsePrimaryForWhatsApp = _usePrimaryForWhatsApp;
    _initialPrintPhoneOnInvoices = _printPhoneOnInvoices;
    _initialPrintEmailOnInvoices = _printEmailOnInvoices;
    _initialPrintAddressOnInvoices = _printAddressOnInvoices;

    final fullAddress = '$_initialStreet, $_initialLandmark, $_initialCity, $_initialState - $_initialPinCode';

    try {
      final accountBloc = context.read<AccountBloc>();
      final state = accountBloc.state;
      if (state is AccountLoadedState) {
        final updatedPrefs = state.preferences.copyWith(
          city: _initialCity,
          state: _initialState,
        );
        accountBloc.add(SavePreferencesEvent(updatedPrefs));
      }

      final updatedProfile = widget.profile.copyWith(
        phoneNumber: _initialPhone,
        email: _initialEmail,
        address: fullAddress,
        domain: _initialWebsite,
      );
      accountBloc.add(UpdateProfileEvent(updatedProfile));
    } catch (_) {}

    setState(() {
      _isEditing = false;
      _isSaving = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Contact details updated successfully'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _handleCancel() async {
    if (_hasChanges) {
      final discard = await UnsavedChangesDialog.show(context);
      if (!discard) return;
    }
    setState(() {
      _resetToInitial();
      _isEditing = false;
    });
  }

  @override
  Widget build(BuildContext context) {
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
        appBar: const CommonAppBar(
          title: 'My Contact Details',
          subtitle: 'Phone, email & store location for invoices',
          showBackButton: true,
          backgroundColor: AppColors.background,
        ),
        body: SafeArea(
          top: false,
          child: ResponsiveLayout(
            mobile: (context) => _buildMobile(context),
            tablet: (context) => _buildTabletDesktopView(context, isDesktop: false),
            desktop: (context) => _buildTabletDesktopView(context, isDesktop: true),
          ),
        ),
        bottomNavigationBar: _buildBottomBar(),
      ),
    );
  }

  Widget _buildMobile(BuildContext context) {
    return SingleChildScrollView(
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 12),
          _buildInfoBanner(),
          const SizedBox(height: 20),
          _buildPhoneMessagingSection(),
          const SizedBox(height: 20),
          _buildDigitalContactSection(),
          const SizedBox(height: 20),
          _buildPhysicalAddressSection(),
          const SizedBox(height: 20),
          _buildPrintPreferencesSection(),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildTabletDesktopView(
    BuildContext context, {
    required bool isDesktop,
  }) {
    return TabletConstrainedBody.cards(
      isDesktop: isDesktop,
      child: Column(
        children: [
          _buildInfoBanner(),
          const SizedBox(height: 24),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Phone & Digital
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    _cardWrapper(_buildPhoneMessagingSection()),
                    const SizedBox(height: 20),
                    _cardWrapper(_buildDigitalContactSection()),
                  ],
                ),
              ),
              const SizedBox(width: 24),

              // Right Column: Address & Print Preferences
              Expanded(
                flex: 5,
                child: Column(
                  children: [
                    _cardWrapper(_buildPhysicalAddressSection()),
                    const SizedBox(height: 20),
                    _cardWrapper(_buildPrintPreferencesSection()),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _cardWrapper(Widget child) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: child,
    );
  }

  Widget _buildInfoBanner() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5FF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFF0F3E99).withValues(alpha: 0.18)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0F3E99).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.print_outlined, color: Color(0xFF0F3E99), size: 18),
          ),
          const SizedBox(width: 12),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Invoice & Receipt Communication',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F3E99),
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  'Your contact number, email, and store address are automatically printed on customer tax invoices, thermal slips, and WhatsApp bill messages.',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF475569),
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneMessagingSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Phone & Messaging',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 18),
        _field(
          label: 'Primary mobile number',
          controller: _phoneController,
          prefixIcon: Icons.phone_android_outlined,
          hint: '+91 9XXXXXXXXX',
          keyboardType: TextInputType.phone,
          helperText: 'Used for customer billing enquiries and OTP verification',
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFF0FDF4),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: const Color(0xFF16A34A).withValues(alpha: 0.2)),
          ),
          child: Row(
            children: [
              const Icon(Icons.chat_bubble_outline, size: 16, color: Color(0xFF16A34A)),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'WhatsApp billing enabled on primary mobile',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF15803D),
                  ),
                ),
              ),
              if (_isEditing)
                Switch(
                  value: _usePrimaryForWhatsApp,
                  onChanged: (val) => setState(() => _usePrimaryForWhatsApp = val),
                  activeThumbColor: const Color(0xFF16A34A),
                )
              else
                const Icon(Icons.check_circle, size: 18, color: Color(0xFF16A34A)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _field(
          label: 'Alternate / Landline (Optional)',
          controller: _altPhoneController,
          prefixIcon: Icons.phone_outlined,
          hint: 'e.g. 0480 2821234',
          keyboardType: TextInputType.phone,
          helperText: 'Optional store front telephone',
        ),
      ],
    );
  }

  Widget _buildDigitalContactSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Digital & Online Contact',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 18),
        _field(
          label: 'Official business email',
          controller: _emailController,
          prefixIcon: Icons.email_outlined,
          hint: 'e.g. orders@yourstore.in',
          keyboardType: TextInputType.emailAddress,
          helperText: 'Prints on formal A4 invoices and e-way bill exports',
        ),
        const SizedBox(height: 16),
        _field(
          label: 'Website / Store link (Optional)',
          controller: _websiteController,
          prefixIcon: Icons.language_outlined,
          hint: 'www.yourstore.com',
          keyboardType: TextInputType.url,
          helperText: 'Optional website printed in footer',
        ),
      ],
    );
  }

  Widget _buildPhysicalAddressSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Store Address & Location',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 18),
        _field(
          label: 'Shop / Building / Door No.',
          controller: _streetController,
          prefixIcon: Icons.storefront_outlined,
          hint: 'e.g. Shop No. 4, Grand Plaza',
        ),
        const SizedBox(height: 16),
        _field(
          label: 'Street / Area / Landmark',
          controller: _landmarkController,
          prefixIcon: Icons.location_on_outlined,
          hint: 'e.g. Near Town Hall, Main Road',
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _field(
                label: 'City / Town',
                controller: _cityController,
                hint: 'Enter city',
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _field(
                label: 'State',
                controller: _stateController,
                hint: 'Enter state',
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _field(
          label: 'PIN / Postal Code',
          controller: _pinCodeController,
          prefixIcon: Icons.pin_drop_outlined,
          hint: 'Enter 6-digit PIN',
          keyboardType: TextInputType.number,
        ),
      ],
    );
  }

  Widget _buildPrintPreferencesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Invoice Printing Preferences',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 14),
        _preferenceTile(
          icon: Icons.phone_outlined,
          title: 'Print phone number on bills',
          subtitle: 'Shows mobile number on all printed and PDF invoices',
          value: _printPhoneOnInvoices,
          onChanged: _isEditing ? (val) => setState(() => _printPhoneOnInvoices = val) : null,
        ),
        const SizedBox(height: 10),
        _preferenceTile(
          icon: Icons.mail_outline,
          title: 'Print email on invoices',
          subtitle: 'Include official business email in invoice header',
          value: _printEmailOnInvoices,
          onChanged: _isEditing ? (val) => setState(() => _printEmailOnInvoices = val) : null,
        ),
        const SizedBox(height: 10),
        _preferenceTile(
          icon: Icons.place_outlined,
          title: 'Print full store address',
          subtitle: 'Print physical shop location on receipts and invoices',
          value: _printAddressOnInvoices,
          onChanged: _isEditing ? (val) => setState(() => _printAddressOnInvoices = val) : null,
        ),
      ],
    );
  }

  Widget _preferenceTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: _isEditing ? AppColors.searchBarBg : AppColors.cardBorder.withValues(alpha: 0.15),
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: const Color(0xFF0F3E99)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: const TextStyle(fontSize: 11.5, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeThumbColor: const Color(0xFF0F3E99),
          ),
        ],
      ),
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    String? hint,
    String? helperText,
    IconData? prefixIcon,
    TextInputType? keyboardType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.cardTitle),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          readOnly: !_isEditing,
          canRequestFocus: _isEditing,
          mouseCursor: _isEditing ? null : SystemMouseCursors.basic,
          keyboardType: keyboardType,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
            prefixIcon: prefixIcon != null
                ? Icon(
                    prefixIcon,
                    size: 19,
                    color: _isEditing ? const Color(0xFF0F3E99) : const Color(0xFF94A3B8),
                  )
                : null,
            filled: true,
            fillColor: _isEditing ? AppColors.searchBarBg : AppColors.cardBorder.withValues(alpha: 0.15),
            border: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            focusedBorder: _isEditing
                ? OutlineInputBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                    borderSide: const BorderSide(
                      color: AppColors.primaryBlue,
                      width: 1.5,
                    ),
                  )
                : OutlineInputBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                    borderSide: BorderSide.none,
                  ),
            disabledBorder: OutlineInputBorder(
              borderRadius: AppDimensions.borderRadiusLarge,
              borderSide: BorderSide.none,
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 15,
            ),
          ),
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 15,
            color: _isEditing ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        if (helperText != null && helperText.isNotEmpty) ...[
          const SizedBox(height: 5),
          Text(
            helperText,
            style: const TextStyle(
              fontSize: 11.5,
              color: Color(0xFF64748B),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomBar() {
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: !_isEditing
            ? ElevatedButton.icon(
                onPressed: () => setState(() => _isEditing = true),
                icon: const Icon(Icons.edit, size: 18, color: Colors.white),
                label: Text(
                  'Edit Contact Details',
                  style: AppTextStyles.actionButtonText.copyWith(
                    fontSize: 16,
                    color: Colors.white,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primaryBlue,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: AppDimensions.borderRadiusLarge,
                  ),
                ),
              )
            : Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: OutlinedButton(
                      onPressed: _handleCancel,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.cardBorder, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppDimensions.borderRadiusLarge,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        'Cancel',
                        style: AppTextStyles.actionButtonText.copyWith(
                          fontSize: 15,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton(
                      onPressed: _hasChanges ? _save : null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.cardBorder.withValues(alpha: 0.5),
                        disabledForegroundColor: AppColors.textSecondary.withValues(alpha: 0.6),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppDimensions.borderRadiusLarge,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        'Save Changes',
                        style: AppTextStyles.actionButtonText.copyWith(fontSize: 16, color: Colors.white),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}
