import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import 'setup_complete_page.dart';

/// Configuration for country-specific regional and tax requirements.
class CountryTaxConfig {
  final String id;
  final String name;
  final String flag;
  final String taxSystemName;
  final String stateLabel;
  final String defaultState;
  final String cityLabel;
  final String defaultCity;
  final String taxRegistrationLabel;
  final List<String> taxRegistrationOptions;
  final String defaultTaxRegistration;
  final String taxIdLabel;
  final String defaultTaxId;
  final String taxIdHint;
  final String taxIdDescription;
  final bool hasGst;

  const CountryTaxConfig({
    required this.id,
    required this.name,
    required this.flag,
    required this.taxSystemName,
    required this.stateLabel,
    required this.defaultState,
    required this.cityLabel,
    required this.defaultCity,
    required this.taxRegistrationLabel,
    required this.taxRegistrationOptions,
    required this.defaultTaxRegistration,
    required this.taxIdLabel,
    required this.defaultTaxId,
    required this.taxIdHint,
    required this.taxIdDescription,
    required this.hasGst,
  });
}

/// Dedicated Onboarding Screen (Step 4 of 4): Location & Tax Registration
/// Separated from business details to allow flexible regional setup across
/// different countries (GST, VAT, Sales Tax, or No Tax/Other).
class BusinessTaxLocationPage extends StatefulWidget {
  final String businessName;
  final String ownerName;
  final String businessCategory;
  final String initialCountry;
  final String initialState;
  final String initialCity;
  final String initialTaxRegistration;
  final String initialTaxId;
  final BillingType selectedBillingType;
  final BusinessType selectedBusinessType;
  final bool isCustomCategory;
  final VoidCallback? onSaveAndContinue;

  const BusinessTaxLocationPage({
    super.key,
    this.businessName = 'Ananya Stores',
    this.ownerName = 'Ananya Varghese',
    this.businessCategory = 'Stationery & office supplies',
    this.initialCountry = 'India',
    this.initialState = 'Kerala',
    this.initialCity = 'Irinjalakuda',
    this.initialTaxRegistration = 'Registered',
    this.initialTaxId = '32ABCDE1234F1Z5',
    this.selectedBillingType = BillingType.both,
    this.selectedBusinessType = BusinessType.vendor,
    this.isCustomCategory = false,
    this.onSaveAndContinue,
  });

  @override
  State<BusinessTaxLocationPage> createState() => _BusinessTaxLocationPageState();
}

class _BusinessTaxLocationPageState extends State<BusinessTaxLocationPage> {
  static const List<CountryTaxConfig> _supportedCountries = [
    CountryTaxConfig(
      id: 'IN',
      name: 'India',
      flag: '🇮🇳',
      taxSystemName: 'GST (Goods & Services Tax)',
      stateLabel: 'State',
      defaultState: 'Kerala',
      cityLabel: 'City',
      defaultCity: 'Irinjalakuda',
      taxRegistrationLabel: 'GST registration',
      taxRegistrationOptions: ['Registered', 'Composition', 'Unregistered'],
      defaultTaxRegistration: 'Registered',
      taxIdLabel: 'GSTIN',
      defaultTaxId: '32ABCDE1234F1Z5',
      taxIdHint: '15-digit GSTIN (e.g. 32ABCDE1234F1Z5)',
      taxIdDescription: 'Goods and Services Tax Identification Number',
      hasGst: true,
    ),
    CountryTaxConfig(
      id: 'AE',
      name: 'United Arab Emirates',
      flag: '🇦🇪',
      taxSystemName: 'VAT (5% Value Added Tax)',
      stateLabel: 'Emirate',
      defaultState: 'Dubai',
      cityLabel: 'City',
      defaultCity: 'Dubai',
      taxRegistrationLabel: 'VAT registration',
      taxRegistrationOptions: ['VAT Registered', 'Exempt / Non-Registered'],
      defaultTaxRegistration: 'VAT Registered',
      taxIdLabel: 'TRN',
      defaultTaxId: '',
      taxIdHint: '15-digit TRN number',
      taxIdDescription: 'Federal Tax Authority Tax Registration Number',
      hasGst: false,
    ),
    CountryTaxConfig(
      id: 'SA',
      name: 'Saudi Arabia',
      flag: '🇸🇦',
      taxSystemName: 'ZATCA VAT (15%)',
      stateLabel: 'Province / Region',
      defaultState: 'Riyadh',
      cityLabel: 'City',
      defaultCity: 'Riyadh',
      taxRegistrationLabel: 'VAT registration',
      taxRegistrationOptions: ['VAT Registered', 'Non-Registered'],
      defaultTaxRegistration: 'VAT Registered',
      taxIdLabel: 'VAT Account Number',
      defaultTaxId: '',
      taxIdHint: '15-digit Tax Identification Number',
      taxIdDescription: 'ZATCA Tax Identification Number',
      hasGst: false,
    ),
    CountryTaxConfig(
      id: 'US',
      name: 'United States',
      flag: '🇺🇸',
      taxSystemName: 'Sales Tax & EIN',
      stateLabel: 'State',
      defaultState: 'California',
      cityLabel: 'City',
      defaultCity: 'San Francisco',
      taxRegistrationLabel: 'Sales Tax registration',
      taxRegistrationOptions: ['Sales Tax Registered', 'Tax Exempt', 'Not Registered'],
      defaultTaxRegistration: 'Sales Tax Registered',
      taxIdLabel: 'EIN / State Tax ID',
      defaultTaxId: '',
      taxIdHint: 'e.g. 12-3456789 or State ID',
      taxIdDescription: 'Federal Employer Identification Number or State Tax ID',
      hasGst: false,
    ),
    CountryTaxConfig(
      id: 'GB',
      name: 'United Kingdom',
      flag: '🇬🇧',
      taxSystemName: 'HMRC VAT (20%)',
      stateLabel: 'County / Region',
      defaultState: 'Greater London',
      cityLabel: 'Town / City',
      defaultCity: 'London',
      taxRegistrationLabel: 'VAT status',
      taxRegistrationOptions: ['Standard VAT', 'Flat Rate Scheme', 'Exempt / Below Threshold'],
      defaultTaxRegistration: 'Standard VAT',
      taxIdLabel: 'VAT Registration Number (VRN)',
      defaultTaxId: '',
      taxIdHint: 'e.g. GB 123 4567 89',
      taxIdDescription: '9-digit UK VAT Registration Number',
      hasGst: false,
    ),
    CountryTaxConfig(
      id: 'CA',
      name: 'Canada',
      flag: '🇨🇦',
      taxSystemName: 'GST / HST',
      stateLabel: 'Province / Territory',
      defaultState: 'Ontario',
      cityLabel: 'City',
      defaultCity: 'Toronto',
      taxRegistrationLabel: 'GST / HST registration',
      taxRegistrationOptions: ['GST / HST Registered', 'Small Supplier (Not Registered)'],
      defaultTaxRegistration: 'GST / HST Registered',
      taxIdLabel: 'Business Number (BN / GST)',
      defaultTaxId: '',
      taxIdHint: 'e.g. 123456789 RT0001',
      taxIdDescription: 'Canada Revenue Agency Business Number',
      hasGst: true,
    ),
    CountryTaxConfig(
      id: 'AU',
      name: 'Australia',
      flag: '🇦🇺',
      taxSystemName: 'Australian GST (10%)',
      stateLabel: 'State / Territory',
      defaultState: 'New South Wales',
      cityLabel: 'City / Suburb',
      defaultCity: 'Sydney',
      taxRegistrationLabel: 'GST registration',
      taxRegistrationOptions: ['GST Registered', 'Not Registered for GST'],
      defaultTaxRegistration: 'GST Registered',
      taxIdLabel: 'ABN (Australian Business Number)',
      defaultTaxId: '',
      taxIdHint: '11-digit ABN number',
      taxIdDescription: '11-digit Australian Business Number',
      hasGst: true,
    ),
    CountryTaxConfig(
      id: 'OTHER',
      name: 'Other Country',
      flag: '🌐',
      taxSystemName: 'Local Tax / Non-GST',
      stateLabel: 'State / Province',
      defaultState: '',
      cityLabel: 'City',
      defaultCity: '',
      taxRegistrationLabel: 'Tax registration',
      taxRegistrationOptions: ['Registered Taxpayer', 'Non-Registered', 'No Tax / Exempt'],
      defaultTaxRegistration: 'Registered Taxpayer',
      taxIdLabel: 'Tax ID / Registration No.',
      defaultTaxId: '',
      taxIdHint: 'National Tax ID or Commercial License',
      taxIdDescription: 'Official business or tax identification number',
      hasGst: false,
    ),
  ];

  late CountryTaxConfig _selectedCountryConfig;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _taxRegistrationController;
  late final TextEditingController _taxIdController;

  @override
  void initState() {
    super.initState();

    // Match initial country or fallback to India
    _selectedCountryConfig = _supportedCountries.firstWhere(
      (c) => c.name.toLowerCase() == widget.initialCountry.toLowerCase(),
      orElse: () => _supportedCountries.first,
    );

    _cityController = TextEditingController(
      text: widget.initialCity.isNotEmpty
          ? widget.initialCity
          : _selectedCountryConfig.defaultCity,
    );
    _stateController = TextEditingController(
      text: widget.initialState.isNotEmpty
          ? widget.initialState
          : _selectedCountryConfig.defaultState,
    );
    _taxRegistrationController = TextEditingController(
      text: widget.initialTaxRegistration.isNotEmpty
          ? widget.initialTaxRegistration
          : _selectedCountryConfig.defaultTaxRegistration,
    );
    _taxIdController = TextEditingController(
      text: widget.initialTaxId.isNotEmpty
          ? widget.initialTaxId
          : _selectedCountryConfig.defaultTaxId,
    );
  }

  @override
  void dispose() {
    _cityController.dispose();
    _stateController.dispose();
    _taxRegistrationController.dispose();
    _taxIdController.dispose();
    super.dispose();
  }

  void _onCountryChanged(CountryTaxConfig newCountry) {
    setState(() {
      _selectedCountryConfig = newCountry;
      _taxRegistrationController.text = newCountry.defaultTaxRegistration;
      if (newCountry.id == 'IN') {
        _stateController.text = 'Kerala';
        _cityController.text = 'Irinjalakuda';
        _taxIdController.text = '32ABCDE1234F1Z5';
      } else {
        _stateController.text = newCountry.defaultState;
        _cityController.text = newCountry.defaultCity;
        _taxIdController.text = newCountry.defaultTaxId;
      }
    });
  }

  bool get _isTaxExemptOrUnregistered {
    final reg = _taxRegistrationController.text.toLowerCase();
    return reg.contains('unregistered') ||
        reg.contains('exempt') ||
        reg.contains('not registered') ||
        reg.contains('no tax');
  }

  void _onSaveAndComplete() {
    final currentCountry = _selectedCountryConfig.name;
    final currentState = _stateController.text.trim();
    final currentCity = _cityController.text.trim();
    final currentTaxReg = _taxRegistrationController.text.trim();
    final currentTaxId = _taxIdController.text.trim();

    // Save preferences and profile via AccountBloc
    try {
      final accountBloc = context.read<AccountBloc>();
      final state = accountBloc.state;
      OnboardingPreferences currentPrefs = const OnboardingPreferences();
      if (state is AccountLoadedState) {
        currentPrefs = state.preferences;
      }

      final updatedPrefs = currentPrefs.copyWith(
        billingType: widget.selectedBillingType,
        businessType: widget.selectedBusinessType,
        businessCategory: widget.businessCategory,
        isCustomCategory: widget.isCustomCategory,
        isOnboardingCompleted: true,
        country: currentCountry,
        state: currentState,
        city: currentCity,
        taxRegistration: currentTaxReg,
        taxId: currentTaxId,
      );

      accountBloc.add(SavePreferencesEvent(updatedPrefs));

      if (state is AccountLoadedState) {
        final updatedProfile = state.profile.copyWith(
          storeName: widget.businessName,
          name: widget.ownerName,
          address: '$currentCity, $currentState, $currentCountry',
          gstin: currentTaxId,
        );
        accountBloc.add(UpdateProfileEvent(updatedProfile));
      }
    } catch (_) {
      // In standalone tests where AccountBloc may not be in tree
    }

    if (widget.onSaveAndContinue != null) {
      widget.onSaveAndContinue!();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SetupCompletePage(
            ownerName: widget.ownerName.split(' ').first,
            businessName: widget.businessName,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: ResponsiveLayout(
          mobile: (context) => _buildMobileView(context),
          tablet: (context) => _buildTabletView(context),
          desktop: (context) => _buildDesktopView(context),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildMobileView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: _buildMainColumn(context),
    );
  }

  Widget _buildTabletView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingTablet,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 580,
        child: Container(
          padding: const EdgeInsets.all(28),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildDesktopView(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: AppDimensions.screenPaddingDesktop,
      child: ResponsiveScaler.centeredContainer(
        context: context,
        maxWidth: 680,
        child: Container(
          padding: const EdgeInsets.all(32),
          decoration: BoxDecoration(
            color: AppColors.background,
            borderRadius: AppDimensions.borderRadiusLarge,
            border: Border.all(color: AppColors.cardBorder),
          ),
          child: _buildMainColumn(context),
        ),
      ),
    );
  }

  Widget _buildMainColumn(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildHeader(context),
        const SizedBox(height: 20),
        _buildContextSummaryCard(),
        const SizedBox(height: 24),
        _buildLocationTaxSection(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildHeader(BuildContext context) {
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
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2EBF8),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'STEP 4 OF 4 • LOCATION & TAX',
                  style: TextStyle(
                    color: Color(0xFF0F3E99),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                    letterSpacing: 0.5,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Location & Tax Setup',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Configure your country, regional jurisdiction, and tax identification.',
                style: AppTextStyles.greetingSubtitle.copyWith(
                  fontSize: 13.5,
                  color: const Color(0xFF64748B),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildContextSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF0F3E99).withValues(alpha: 0.18),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: const Color(0xFF0F3E99).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.storefront,
              color: Color(0xFF0F3E99),
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.businessName,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F3E99),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${widget.ownerName} • ${widget.businessCategory}',
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFF475569),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLocationTaxSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Country Selector
        Text(
          'Country',
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        _buildCountrySelector(),
        const SizedBox(height: 16),

        // System Tax Badge
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFFE2EBF8),
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: const Color(0xFF0F3E99).withValues(alpha: 0.2),
            ),
          ),
          child: Row(
            children: [
              const Icon(
                Icons.policy_outlined,
                size: 16,
                color: Color(0xFF0F3E99),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Applied Tax Framework: ${_selectedCountryConfig.taxSystemName}',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F3E99),
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),

        // City & State fields
        Row(
          children: [
            Expanded(
              child: _buildFieldItem(
                label: 'City',
                controller: _cityController,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildFieldItem(
                label: _selectedCountryConfig.stateLabel,
                controller: _stateController,
                textInputAction: TextInputAction.next,
                onSubmitted: (_) => FocusScope.of(context).nextFocus(),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),

        // Tax Registration Status
        Text(
          _selectedCountryConfig.taxRegistrationLabel,
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        _buildTaxRegistrationSelector(),
        const SizedBox(height: 16),

        // Tax Number / ID (GSTIN / TRN / VAT / EIN / Tax ID)
        _buildFieldItem(
          label: _selectedCountryConfig.taxIdLabel,
          controller: _taxIdController,
          hint: _selectedCountryConfig.taxIdHint,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onSaveAndComplete(),
        ),
        const SizedBox(height: 6),
        Text(
          _isTaxExemptOrUnregistered
              ? 'Note: Tax identification is optional for non-registered businesses.'
              : _selectedCountryConfig.taxIdDescription,
          style: TextStyle(
            fontSize: 11.5,
            color: _isTaxExemptOrUnregistered
                ? const Color(0xFF15803D)
                : const Color(0xFF64748B),
            fontWeight: _isTaxExemptOrUnregistered
                ? FontWeight.w600
                : FontWeight.w400,
          ),
        ),
      ],
    );
  }

  Widget _buildCountrySelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: const Color(0xFFF1F5F9),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<CountryTaxConfig>(
          value: _selectedCountryConfig,
          isExpanded: true,
          icon: const Icon(Icons.arrow_drop_down, color: Color(0xFF0F3E99)),
          onChanged: (CountryTaxConfig? newCountry) {
            if (newCountry != null) {
              _onCountryChanged(newCountry);
            }
          },
          items: _supportedCountries.map((CountryTaxConfig country) {
            return DropdownMenuItem<CountryTaxConfig>(
              value: country,
              child: Row(
                children: [
                  Text(country.flag, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 10),
                  Text(
                    country.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1E293B),
                    ),
                  ),
                  const Spacer(),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 6,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: country.hasGst
                          ? const Color(0xFFDCFCE7)
                          : const Color(0xFFE2EBF8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: Text(
                      country.hasGst ? 'GST' : 'VAT / Tax',
                      style: TextStyle(
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                        color: country.hasGst
                            ? const Color(0xFF15803D)
                            : const Color(0xFF0F3E99),
                      ),
                    ),
                  ),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildTaxRegistrationSelector() {
    final options = _selectedCountryConfig.taxRegistrationOptions;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final isSelected = _taxRegistrationController.text == opt;

        return ChoiceChip(
          label: Text(opt),
          selected: isSelected,
          onSelected: (_) {
            setState(() {
              _taxRegistrationController.text = opt;
            });
          },
          selectedColor: const Color(0xFFE2EBF8),
          backgroundColor: Colors.white,
          labelStyle: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected
                ? const Color(0xFF0F3E99)
                : const Color(0xFF334155),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: isSelected
                  ? const Color(0xFF0F3E99)
                  : const Color(0xFFCBD5E1),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        );
      }).toList(),
    );
  }

  Widget _buildFieldItem({
    required String label,
    required TextEditingController controller,
    String? hint,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: TextField(
            controller: controller,
            textInputAction: textInputAction ?? TextInputAction.next,
            onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: const Color(0xFF1E293B),
            ),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.background,
        border: Border(top: BorderSide(color: Color(0xFFE2E8F0), width: 1)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
      child: SafeArea(
        top: false,
        child: ResponsiveScaler.centeredContainer(
          context: context,
          maxWidth: context.isDesktop ? 720 : 600,
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _onSaveAndComplete,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFE2EBF8),
                foregroundColor: const Color(0xFF0F3E99),
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Save & Continue',
                    style: TextStyle(
                      color: Color(0xFF0F3E99),
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 0.2,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 18, color: Color(0xFF0F3E99)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
