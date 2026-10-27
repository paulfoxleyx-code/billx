import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl_phone_field/intl_phone_field.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../account/domain/entities/country_tax_config.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../domain/entities/party_item.dart';
import '../bloc/parties_bloc.dart';
import '../bloc/parties_event.dart';
import '../widgets/add_party_bottom_bar.dart';
import '../widgets/add_party_text_field.dart';

/// Dedicated Add Party page matching Figma design screenshot.
class AddPartyPage extends StatefulWidget {
  const AddPartyPage({super.key});

  @override
  State<AddPartyPage> createState() => _AddPartyPageState();
}

class _AddPartyPageState extends State<AddPartyPage> {
  late final TextEditingController _nameController;
  late final TextEditingController _phoneController;
  late final TextEditingController _addressController;
  late final TextEditingController _gstinController;
  late final TextEditingController _balanceController;

  late CountryTaxConfig _selectedTaxConfig;
  late String _selectedCountryISOCode;
  late String _selectedCountryDialCode;
  bool _didInitCountry = false;

  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _phoneController = TextEditingController();
    _addressController = TextEditingController();
    _gstinController = TextEditingController();
    _balanceController = TextEditingController();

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
    _nameController.dispose();
    _phoneController.dispose();
    _addressController.dispose();
    _gstinController.dispose();
    _balanceController.dispose();
    super.dispose();
  }

  void _onSaveParty() {
    final name = _nameController.text.trim();
    final rawPhone = _phoneController.text.trim();
    final address = _addressController.text.trim();
    final gstin = _gstinController.text.trim();
    final balanceText = _balanceController.text.trim().replaceAll('₹', '').replaceAll(',', '');
    final balance = double.tryParse(balanceText) ?? 0.0;

    if (name.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter party name';
      });
      return;
    }

    if (rawPhone.isEmpty) {
      setState(() {
        _errorMessage = 'Please enter mobile number';
      });
      return;
    }

    // Generate Initials
    final words = name.split(' ').where((w) => w.isNotEmpty).toList();
    final initials = words.length >= 2
        ? '${words[0][0]}${words[1][0]}'.toUpperCase()
        : (name.length >= 2
            ? name.substring(0, 2).toUpperCase()
            : name.toUpperCase());

    final formattedPhone = rawPhone.startsWith('+')
        ? rawPhone
        : '$_selectedCountryDialCode $rawPhone';

    final newParty = PartyItem(
      id: 'party_${DateTime.now().millisecondsSinceEpoch}',
      name: name,
      phoneNumber: formattedPhone,
      initials: initials,
      balance: balance,
      status: balance == 0.0 ? PartyStatus.settled : PartyStatus.owesYou,
      businessAddress: address.isNotEmpty ? address : null,
      gstin: gstin.isNotEmpty ? gstin : null,
    );

    context.read<PartiesBloc>().add(AddPartyEvent(newParty));
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      body: SafeArea(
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
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: Color(0xFFE2E8F0),
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          child: Text(
            'AV',
            style: AppTextStyles.navLabel.copyWith(
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
              fontSize: 14,
            ),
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

        // 1. Party Name
        AddPartyTextField(
          label: 'Party name',
          placeholder: 'e.g. Kavya Traders',
          controller: _nameController,
          onChanged: (_) {
            if (_errorMessage != null) {
              setState(() => _errorMessage = null);
            }
          },
        ),
        const SizedBox(height: 18),

        // 2. Mobile Number with Country Picker
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Mobile number',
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
                  width: 1,
                ),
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
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 15,
                  color: AppColors.textPrimary,
                  fontWeight: FontWeight.w500,
                ),
                keyboardType: TextInputType.phone,
                textInputAction: TextInputAction.next,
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

        // 3. Business Address (optional)
        AddPartyTextField(
          label: 'Business address (optional)',
          placeholder: 'Street, city and PIN code',
          controller: _addressController,
        ),
        const SizedBox(height: 18),

        // 4. Tax Field (dynamic: GSTIN, TRN, VAT, EIN, ABN based on country)
        AddPartyTextField(
          label: _taxFieldLabel,
          placeholder: _taxFieldPlaceholder,
          controller: _gstinController,
        ),
        const SizedBox(height: 18),

        // 5. Opening Balance (optional)
        AddPartyTextField(
          label: 'Opening balance (optional)',
          placeholder: '₹0.00',
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          controller: _balanceController,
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
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 680 : 560,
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
                _buildHeader(context),
                const SizedBox(height: 24),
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
