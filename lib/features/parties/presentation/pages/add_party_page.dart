import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl_phone_field/intl_phone_field.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../account/domain/entities/country_tax_config.dart';
import '../../../account/domain/entities/user_profile.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../cosmetics/domain/entities/cosmetics_metadata.dart';
import '../../domain/entities/party_item.dart';
import '../bloc/parties_bloc.dart';
import '../bloc/parties_event.dart';
import '../widgets/add_party_bottom_bar.dart';
import '../widgets/add_party_text_field.dart';

/// Dedicated Add Party page matching Figma design aesthetic.
class AddPartyPage extends StatefulWidget {
  const AddPartyPage({super.key});

  @override
  State<AddPartyPage> createState() => _AddPartyPageState();
}

class _AddPartyPageState extends State<AddPartyPage> {
  late final TextEditingController _clientNameController;
  late final TextEditingController _businessNameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _gstinController;
  late final TextEditingController _balanceController;
  late final TextEditingController _cosmeticsBrandsController;
  late final TextEditingController _cosmeticsShadeNotesController;
  String _cosmeticsSkinType = '';

  late final FocusNode _clientNameFocusNode;
  late final FocusNode _businessNameFocusNode;
  late final FocusNode _phoneFocusNode;
  late final FocusNode _addressFocusNode;
  late final FocusNode _gstinFocusNode;
  late final FocusNode _balanceFocusNode;

  late CountryTaxConfig _selectedTaxConfig;
  late String _selectedCountryISOCode;
  late String _selectedCountryDialCode;
  bool _didInitCountry = false;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _clientNameController = TextEditingController();
    _businessNameController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _gstinController = TextEditingController();
    _balanceController = TextEditingController();
    _cosmeticsBrandsController = TextEditingController();
    _cosmeticsShadeNotesController = TextEditingController();

    _clientNameFocusNode = FocusNode();
    _businessNameFocusNode = FocusNode();
    _phoneFocusNode = FocusNode();
    _addressFocusNode = FocusNode();
    _gstinFocusNode = FocusNode();
    _balanceFocusNode = FocusNode();

    _selectedTaxConfig = CountryTaxConfig.supportedCountries.first;
    _selectedCountryISOCode = 'IN';
    _selectedCountryDialCode = '+91';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_didInitCountry) {
      _didInitCountry = true;
      try {
        final accState = context.read<AccountBloc>().state;
        if (accState is AccountLoadedState && accState.preferences.country.isNotEmpty) {
          final resolved = CountryTaxConfig.fromCountryName(accState.preferences.country);
          _selectedTaxConfig = resolved;
          _selectedCountryISOCode = (resolved.id == 'OTHER' || resolved.id.isEmpty) ? 'IN' : resolved.id;
          _selectedCountryDialCode = _getDialCodeForIso(_selectedCountryISOCode);
        }
      } catch (_) {}
    }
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
        return 'Enter GSTIN';
      case 'AE':
        return 'Enter TRN';
      case 'SA':
        return 'Enter VAT Account Number';
      case 'US':
        return 'Enter EIN or State Tax ID';
      case 'GB':
        return 'Enter VAT Number';
      case 'CA':
        return 'Enter Business Number (BN / GST)';
      case 'AU':
        return 'Enter 11-digit ABN';
      default:
        return 'Enter ${_selectedTaxConfig.taxIdLabel}';
    }
  }

  @override
  void dispose() {
    _clientNameController.dispose();
    _businessNameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _gstinController.dispose();
    _balanceController.dispose();
    _cosmeticsBrandsController.dispose();
    _cosmeticsShadeNotesController.dispose();

    _clientNameFocusNode.dispose();
    _businessNameFocusNode.dispose();
    _phoneFocusNode.dispose();
    _addressFocusNode.dispose();
    _gstinFocusNode.dispose();
    _balanceFocusNode.dispose();
    super.dispose();
  }

  Future<void> _onSaveParty() async {
    final clientName = _clientNameController.text.trim();
    final businessName = _businessNameController.text.trim();
    final rawPhone = _phoneController.text.trim();
    final address = _addressController.text.trim();
    final gstin = _gstinController.text.trim();
    final balanceText = _balanceController.text.trim().replaceAll('₹', '').replaceAll(',', '');
    final balance = double.tryParse(balanceText) ?? 0.0;

    if (clientName.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter client name';
      });
      _clientNameFocusNode.requestFocus();
      return;
    }

    if (rawPhone.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter mobile number';
      });
      _phoneFocusNode.requestFocus();
      return;
    }

    // Generate Initials from Client Name
    final initials = UserProfile.computeInitials(clientName);

    final formattedPhone = rawPhone.startsWith('+')
        ? rawPhone
        : '$_selectedCountryDialCode $rawPhone';

    final newParty = PartyItem(
      id: 'party_${DateTime.now().millisecondsSinceEpoch}',
      name: clientName,
      businessName: businessName.isNotEmpty ? businessName : null,
      phoneNumber: formattedPhone,
      initials: initials,
      balance: balance,
      status: balance == 0.0 ? PartyStatus.settled : PartyStatus.owesYou,
      businessAddress: address.isNotEmpty ? address : null,
      taxId: gstin.isNotEmpty ? gstin : null,
      taxIdType: gstin.isNotEmpty ? _selectedTaxConfig.taxIdLabel : null,
      countryCode: _selectedCountryISOCode,
    );

    if (CosmeticsFeatureGate.isActiveForContext(context, listen: false)) {
      final profile = CosmeticsPartyProfile(
        partyId: newParty.id,
        skinType: _cosmeticsSkinType.trim(),
        preferredBrands: _cosmeticsBrandsController.text.trim(),
        shadeNotes: _cosmeticsShadeNotesController.text.trim(),
      );
      if (profile.hasDetails) {
        await InjectionContainer.cosmeticsMetadataStore.savePartyProfile(
          profile,
        );
      }
    }

    if (!mounted) return;
    context.read<PartiesBloc>().add(AddPartyEvent(newParty));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape): () => Navigator.of(context).maybePop(),
        const SingleActivator(LogicalKeyboardKey.enter, control: true): _onSaveParty,
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): _onSaveParty,
        const SingleActivator(LogicalKeyboardKey.numpadEnter, control: true): _onSaveParty,
        const SingleActivator(LogicalKeyboardKey.numpadEnter, meta: true): _onSaveParty,
      },
      child: Scaffold(
        backgroundColor: AppColors.scaffoldBackground,
        appBar: !context.isMobile
            ? const CommonAppBar(
                title: 'Add Party',
                subtitle: 'Save a client for faster billing',
                showBackButton: true,
                backgroundColor: AppColors.scaffoldBackground,
              )
            : null,
        body: SafeArea(
          top: context.isMobile,
          child: ResponsiveLayout(
            mobile: (ctx) => _buildMobileView(ctx),
            tablet: (ctx) => _buildTabletDesktopView(ctx, isDesktop: false),
            desktop: (ctx) => _buildTabletDesktopView(ctx, isDesktop: true),
          ),
        ),
        bottomNavigationBar: AddPartyBottomBar(
          onCancel: () => Navigator.of(context).maybePop(),
          onSave: _onSaveParty,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          icon: const Icon(
            Icons.chevron_left,
            size: 28,
            color: AppColors.textPrimary,
          ),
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
              Text(
                'Add Party',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  color: AppColors.textPrimary,
                  letterSpacing: -0.5,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Save a client for faster billing',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 14,
                  color: AppColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFormFields() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (_errorMessage != null) ...[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: const Color(0xFFFEE2E2),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFFF87171)),
            ),
            child: Row(
              children: [
                const Icon(Icons.error_outline, size: 18, color: Colors.red),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _errorMessage!,
                    style: const TextStyle(
                      color: Colors.red,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
        ],

        // 1. Client Name (Required)
        AddPartyTextField(
          label: 'Client name *',
          placeholder: 'e.g. Client Name',
          controller: _clientNameController,
          focusNode: _clientNameFocusNode,
          autofocus: true,
          hasError: _errorMessage != null && _errorMessage!.toLowerCase().contains('client name'),
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _businessNameFocusNode.requestFocus(),
          onChanged: (_) {
            if (_errorMessage != null) {
              setState(() => _errorMessage = null);
            }
          },
        ),
        const SizedBox(height: 18),

        // 2. Business Name (Optional)
        AddPartyTextField(
          label: 'Business name (optional)',
          placeholder: 'e.g. Business Name',
          controller: _businessNameController,
          focusNode: _businessNameFocusNode,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _phoneFocusNode.requestFocus(),
        ),
        const SizedBox(height: 18),

        // 3. Mobile Number with Country Picker (Required)
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mobile number *',
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              decoration: BoxDecoration(
                color: const Color(0xFFF1F5F9),
                borderRadius: AppDimensions.borderRadiusLarge,
                border: Border.all(
                  color: (_errorMessage != null &&
                          _errorMessage!.toLowerCase().contains('mobile'))
                      ? const Color(0xFFDC2626)
                      : const Color(0xFFE2E8F0),
                  width: (_errorMessage != null &&
                          _errorMessage!.toLowerCase().contains('mobile'))
                      ? 1.5
                      : 1,
                ),
              ),
              child: IntlPhoneField(
                controller: _phoneController,
                focusNode: _phoneFocusNode,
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
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 15,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => _addressFocusNode.requestFocus(),
                onChanged: (_) {
                  if (_errorMessage != null) {
                    setState(() => _errorMessage = null);
                  }
                },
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
                  hintStyle: const TextStyle(
                    color: Color(0xFF94A3B8),
                    fontSize: 15,
                  ),
                  border: InputBorder.none,
                  isDense: true,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 18),

        // 4. Business Address (optional)
        AddPartyTextField(
          label: 'Business address (optional)',
          placeholder: 'Street, city and PIN code',
          controller: _addressController,
          focusNode: _addressFocusNode,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _gstinFocusNode.requestFocus(),
        ),
        const SizedBox(height: 18),

        // 5. Tax Field (dynamic: GSTIN, TRN, VAT, EIN, ABN based on country)
        AddPartyTextField(
          label: _taxFieldLabel,
          placeholder: _taxFieldPlaceholder,
          controller: _gstinController,
          focusNode: _gstinFocusNode,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _balanceFocusNode.requestFocus(),
        ),
        const SizedBox(height: 18),

        // 6. Opening Balance (optional)
        AddPartyTextField(
          label: 'Opening balance (optional)',
          placeholder: '₹0.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          controller: _balanceController,
          focusNode: _balanceFocusNode,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onSaveParty(),
        ),
        const SizedBox(height: 8),

        // Helper Note
        Text(
          'Use ₹0 for clients with no pending balance.',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 13,
            color: AppColors.textSecondary,
            fontWeight: FontWeight.w400,
          ),
        ),
        if (CosmeticsFeatureGate.isActiveForContext(context, listen: true)) ...[
          const SizedBox(height: 20),
          Container(
            key: const ValueKey('party_cosmetics_profile_section'),
            width: double.infinity,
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
                AddPartyTextField(
                  label: 'Preferred beauty brands (optional)',
                  placeholder: 'e.g. Minimalist, Lakmé, Plum',
                  controller: _cosmeticsBrandsController,
                ),
                const SizedBox(height: 12),
                AddPartyTextField(
                  label: 'Foundation / Lip shade & allergy notes',
                  placeholder: 'e.g. Warm Ivory 220, Fragrance-free',
                  controller: _cosmeticsShadeNotesController,
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingMobile,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 6),
          _buildHeader(context),
          const SizedBox(height: 28),
          _buildFormFields(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildTabletDesktopView(BuildContext context, {required bool isDesktop}) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 860 : 720,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Container(
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: AppColors.background,
              borderRadius: AppDimensions.borderRadiusLarge,
              border: Border.all(color: AppColors.cardBorder),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildFormFields(),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
