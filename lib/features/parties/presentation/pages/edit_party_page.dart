import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import '../../../account/domain/entities/country_tax_config.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../domain/entities/party_item.dart';
import '../bloc/parties_bloc.dart';
import '../bloc/parties_event.dart';

class EditPartyPage extends StatefulWidget {
  final PartyItem party;

  const EditPartyPage({
    super.key,
    required this.party,
  });

  @override
  State<EditPartyPage> createState() => _EditPartyPageState();
}

class _EditPartyPageState extends State<EditPartyPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _emailController;
  late final TextEditingController _addressController;
  late final TextEditingController _pinController;
  late final TextEditingController _gstinController;
  late final TextEditingController _termsController;
  late final TextEditingController _cosmeticsBrandsController;
  late final TextEditingController _cosmeticsShadeNotesController;
  String _cosmeticsSkinType = '';
  String _initialCosmeticsSkinType = '';
  String _initialCosmeticsBrands = '';
  String _initialCosmeticsShadeNotes = '';
  List<CosmeticsPurchaseShadeRecord> _existingShadeHistory = const [];

  late CountryTaxConfig _selectedTaxConfig;
  late String _selectedCountryISOCode;
  late String _selectedCountryDialCode;
  late String _initialCountryISOCode;

  bool _isSaving = false;
  late String _initialName;
  late String _initialPhone;
  late String _initialEmail;
  late String _initialAddress;
  late String _initialPin;
  late String _initialGstin;
  late String _initialTerms;

  @override
  void initState() {
    super.initState();
    final party = widget.party;
    final initialTaxConfig = CountryTaxConfig.fromIsoOrPhone(null, party.phoneNumber);
    _selectedTaxConfig = initialTaxConfig;
    _selectedCountryISOCode = (initialTaxConfig.id == 'OTHER' || initialTaxConfig.id.isEmpty) ? 'IN' : initialTaxConfig.id;
    _selectedCountryDialCode = _getDialCodeForIso(_selectedCountryISOCode);
    _initialCountryISOCode = _selectedCountryISOCode;

    _initialName = party.name;
    _initialPhone = party.phoneNumber;
    _initialEmail = party.email ?? '';
    _initialAddress = party.businessAddress ?? '';
    _initialPin = party.pinCode ?? '';
    _initialGstin = party.taxId ?? '';
    _initialTerms = party.paymentTerms ?? '';

    // Strip dial code prefix from display text for IntlPhoneField
    String phoneText = _initialPhone.trim();
    if (phoneText.startsWith(_selectedCountryDialCode)) {
      phoneText = phoneText.substring(_selectedCountryDialCode.length).trim();
    } else if (phoneText.startsWith('+91')) {
      phoneText = phoneText.substring(3).trim();
    }

    _nameController = TextEditingController(text: _initialName);
    _phoneController = TextEditingController(text: phoneText);
    _emailController = TextEditingController(text: _initialEmail);
    _addressController = TextEditingController(text: _initialAddress);
    _pinController = TextEditingController(text: _initialPin);
    _gstinController = TextEditingController(text: _initialGstin);
    _termsController = TextEditingController(text: _initialTerms);
    _cosmeticsBrandsController = TextEditingController();
    _cosmeticsShadeNotesController = TextEditingController();

    for (final c in [
      _nameController,
      _phoneController,
      _emailController,
      _addressController,
      _pinController,
      _gstinController,
      _termsController,
      _cosmeticsBrandsController,
      _cosmeticsShadeNotesController,
    ]) {
      c.addListener(_onFieldChanged);
    }
    _loadCosmeticsProfile();
  }

  Future<void> _loadCosmeticsProfile() async {
    try {
      final profile = await InjectionContainer.cosmeticsMetadataStore
          .getPartyProfile(widget.party.id);
      if (!mounted || profile == null) return;
      setState(() {
        _initialCosmeticsSkinType = profile.skinType.trim();
        _initialCosmeticsBrands = profile.preferredBrands.trim();
        _initialCosmeticsShadeNotes = profile.shadeNotes.trim();
        _existingShadeHistory = profile.shadeHistory;

        _cosmeticsSkinType = _initialCosmeticsSkinType;
        _cosmeticsBrandsController.text = _initialCosmeticsBrands;
        _cosmeticsShadeNotesController.text = _initialCosmeticsShadeNotes;
      });
    } catch (_) {}
  }

  static String _getDialCodeForIso(String iso) {
    switch (iso.toUpperCase()) {
      case 'IN':
        return '+91';
      case 'AE':
        return '+971';
      case 'SA':
        return '+966';
      case 'US':
        return '+1';
      case 'GB':
        return '+44';
      case 'CA':
        return '+1';
      case 'AU':
        return '+61';
      default:
        return '+91';
    }
  }

  String get _taxFieldLabel => '${_selectedTaxConfig.taxIdLabel} (optional)';

  String get _taxFieldPlaceholder {
    switch (_selectedTaxConfig.id) {
      case 'IN':
        return 'Enter 15-digit GSTIN';
      case 'AE':
        return 'Enter TRN (15-digit TRN)';
      case 'SA':
        return 'Enter VAT Account Number';
      case 'US':
        return 'Enter EIN or State Tax ID';
      case 'GB':
        return 'Enter VAT Number (e.g. GB 123 4567 89)';
      case 'CA':
        return 'Enter Business Number (BN / GST)';
      case 'AU':
        return 'Enter 11-digit ABN';
      default:
        return 'Enter ${_selectedTaxConfig.taxIdLabel}';
    }
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    final currentRawPhone = _phoneController.text.trim();
    final formattedCurrentPhone = currentRawPhone.startsWith('+')
        ? currentRawPhone
        : '$_selectedCountryDialCode $currentRawPhone';

    final cosmeticsChanged =
        _cosmeticsSkinType.trim() != _initialCosmeticsSkinType ||
        _cosmeticsBrandsController.text.trim() != _initialCosmeticsBrands ||
        _cosmeticsShadeNotesController.text.trim() !=
            _initialCosmeticsShadeNotes;

    return _nameController.text.trim() != _initialName ||
        formattedCurrentPhone != _initialPhone ||
        _selectedCountryISOCode != _initialCountryISOCode ||
        _emailController.text.trim() != _initialEmail ||
        _addressController.text.trim() != _initialAddress ||
        _pinController.text.trim() != _initialPin ||
        _gstinController.text.trim() != _initialGstin ||
        _termsController.text.trim() != _initialTerms ||
        cosmeticsChanged;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _emailController.dispose();
    _addressController.dispose();
    _pinController.dispose();
    _gstinController.dispose();
    _termsController.dispose();
    _cosmeticsBrandsController.dispose();
    _cosmeticsShadeNotesController.dispose();
    super.dispose();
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
        appBar: !context.isMobile
            ? const CommonAppBar(
                title: 'Edit Party',
                subtitle: 'Update party details',
                showBackButton: true,
                backgroundColor: AppColors.background,
              )
            : null,
        body: SafeArea(
          top: context.isMobile,
          child: ResponsiveLayout(
            mobile: (context) => _buildContent(isDesktop: false),
            tablet: (context) => _buildConstrained(isDesktop: false),
            desktop: (context) => _buildConstrained(isDesktop: true),
          ),
        ),
        bottomNavigationBar: _buildBottomBar(context),
      ),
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
          _fieldLabel('Party name'),
          _field(_nameController, hint: 'Enter party / client name'),
          _fieldLabel('Mobile number'),
          Padding(
            padding: const EdgeInsets.only(bottom: 18),
            child: Container(
              decoration: BoxDecoration(
                color: AppColors.searchBarBg,
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
              child: IntlPhoneField(
                controller: _phoneController,
                initialCountryCode: _selectedCountryISOCode,
                disableLengthCheck: true,
                showDropdownIcon: true,
                dropdownIconPosition: IconPosition.trailing,
                dropdownIcon: const Icon(
                  Icons.arrow_drop_down,
                  color: Color(0xFF64748B),
                  size: 20,
                ),
                flagsButtonPadding: const EdgeInsets.only(left: 12, right: 4),
                dropdownTextStyle: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 15,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
                style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
                keyboardType: TextInputType.phone,
                onCountryChanged: (country) {
                  setState(() {
                    _selectedCountryISOCode = country.code;
                    _selectedCountryDialCode = '+${country.dialCode}';
                    _selectedTaxConfig = CountryTaxConfig.fromIsoOrPhone(
                      country.code,
                      '+${country.dialCode}',
                    );
                  });
                },
                decoration: InputDecoration(
                  hintText: _selectedCountryISOCode == 'IN'
                      ? 'Enter 10-digit number'
                      : 'Enter mobile number',
                  hintStyle: AppTextStyles.cardSubtitle.copyWith(
                    fontSize: 15,
                    color: const Color(0xFF94A3B8),
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
                ),
              ),
            ),
          ),
          _fieldLabel('Email'),
          _field(_emailController, hint: 'e.g. client@example.com'),
          _fieldLabel('Billing address'),
          _field(_addressController, hint: 'Enter billing address'),
          _fieldLabel('PIN code'),
          _field(_pinController, hint: 'Enter 6-digit PIN'),
          _fieldLabel(_taxFieldLabel),
          _field(_gstinController, hint: _taxFieldPlaceholder),
          _fieldLabel('Payment terms'),
          _field(
            _termsController,
            hint: 'e.g. Net 15, Net 30, Due on receipt',
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _saveParty(),
          ),
          if (CosmeticsFeatureGate.isActiveForContext(context, listen: true))
            Container(
              key: const ValueKey('party_cosmetics_profile_section'),
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 18),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: const Color(0xFFFDF2F8),
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(color: const Color(0xFFFBCFE8)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Beauty & Shade Profile (Cosmetics)',
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w700,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      'All Skin',
                      'Oily / Acne',
                      'Dry',
                      'Combination',
                      'Sensitive',
                    ].map((skin) {
                      final selected = _cosmeticsSkinType == skin;
                      return ChoiceChip(
                        label: Text(skin),
                        selected: selected,
                        selectedColor: const Color(0xFFBE185D).withValues(
                          alpha: 0.14,
                        ),
                        onSelected: (_) => setState(
                          () => _cosmeticsSkinType = selected ? '' : skin,
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 12),
                  _fieldLabel('Preferred beauty brands'),
                  _field(
                    _cosmeticsBrandsController,
                    hint: 'e.g. Minimalist, Lakmé, Plum',
                  ),
                  _fieldLabel('Shade & allergy notes'),
                  _field(
                    _cosmeticsShadeNotesController,
                    hint: 'e.g. Maybelline 220, Avoid strong fragrance',
                  ),
                ],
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
              Text('Edit Party', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text('Update client information', style: AppTextStyles.greetingSubtitle),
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

  Widget _field(
    TextEditingController controller, {
    String? hint,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        textInputAction: textInputAction ?? TextInputAction.next,
        onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 15,
            color: const Color(0xFF94A3B8),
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

  Future<void> _saveParty() async {
    final name = _nameController.text.trim();
    final words = name.split(' ').where((word) => word.isNotEmpty).toList();
    final initials = words.length > 1
        ? '${words[0][0]}${words[1][0]}'.toUpperCase()
        : name.substring(0, name.length >= 2 ? 2 : name.length).toUpperCase();
    final rawPhone = _phoneController.text.trim();
    final formattedPhone = rawPhone.startsWith('+')
        ? rawPhone
        : '$_selectedCountryDialCode $rawPhone';

    _isSaving = true;
    _initialName = name;
    _initialPhone = formattedPhone;
    _initialEmail = _emailController.text.trim();
    _initialAddress = _addressController.text.trim();
    _initialPin = _pinController.text.trim();
    _initialGstin = _gstinController.text.trim();
    _initialTerms = _termsController.text.trim();

    if (CosmeticsFeatureGate.isActiveForContext(context, listen: false)) {
      await InjectionContainer.cosmeticsMetadataStore.savePartyProfile(
        CosmeticsPartyProfile(
          partyId: widget.party.id,
          skinType: _cosmeticsSkinType.trim(),
          preferredBrands: _cosmeticsBrandsController.text.trim(),
          shadeNotes: _cosmeticsShadeNotesController.text.trim(),
          shadeHistory: _existingShadeHistory,
        ),
      );
    }

    if (!mounted) return;
    final trimmedTaxId = _gstinController.text.trim();
    context.read<PartiesBloc>().add(UpdatePartyEvent(PartyItem(
      id: widget.party.id,
      name: name,
      businessName: widget.party.businessName,
      phoneNumber: formattedPhone,
      initials: initials,
      balance: widget.party.balance,
      status: widget.party.status,
      businessAddress: _addressController.text.trim(),
      taxId: trimmedTaxId.isNotEmpty ? trimmedTaxId : null,
      taxIdType: trimmedTaxId.isNotEmpty ? _selectedTaxConfig.taxIdLabel : null,
      countryCode: _selectedCountryISOCode,
      stateCode: widget.party.stateCode,
      email: _emailController.text.trim(),
      pinCode: _pinController.text.trim(),
      paymentTerms: _termsController.text.trim(),
    )));
    Navigator.of(context).pop();
  }

  Widget _buildBottomBar(BuildContext context) {
    return ResponsiveBottomBar(
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: _hasChanges ? _saveParty : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            disabledBackgroundColor: AppColors.cardBorder.withValues(alpha: 0.5),
            disabledForegroundColor: AppColors.textSecondary.withValues(alpha: 0.6),
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
          ),
          child: Text('Save Party', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white, fontSize: 16)),
        ),
      ),
    );
  }
}
