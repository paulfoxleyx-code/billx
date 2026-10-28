import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import 'setup_complete_page.dart';

import '../../domain/entities/country_tax_config.dart';
export '../../domain/entities/country_tax_config.dart';
import '../../domain/entities/country_regions_catalog.dart';
export '../../domain/entities/country_regions_catalog.dart';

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
    this.businessName = '',
    this.ownerName = '',
    this.businessCategory = '',
    this.initialCountry = 'India',
    this.initialState = '',
    this.initialCity = '',
    this.initialTaxRegistration = 'Registered',
    this.initialTaxId = '',
    this.selectedBillingType = BillingType.both,
    this.selectedBusinessType = BusinessType.vendor,
    this.isCustomCategory = false,
    this.onSaveAndContinue,
  });

  @override
  State<BusinessTaxLocationPage> createState() => _BusinessTaxLocationPageState();
}

class _BusinessTaxLocationPageState extends State<BusinessTaxLocationPage> {
  static const List<CountryTaxConfig> _supportedCountries = CountryTaxConfig.supportedCountries;

  late CountryTaxConfig _selectedCountryConfig;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _taxRegistrationController;
  late final TextEditingController _taxIdController;

  bool _isManualStateInput = false;
  bool _isManualCityInput = false;

  String? _stateError;
  String? _cityError;
  String? _taxIdError;

  @override
  void initState() {
    super.initState();

    String countryNameToUse = widget.initialCountry;
    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        final savedCountry = accountState.preferences.country;
        if (savedCountry.isNotEmpty &&
            (widget.initialCountry.isEmpty || widget.initialCountry == 'India')) {
          countryNameToUse = savedCountry;
        }
      }
    } catch (_) {}

    _selectedCountryConfig = CountryTaxConfig.fromCountryName(countryNameToUse);

    final initialSt = widget.initialState.isNotEmpty
        ? widget.initialState
        : _selectedCountryConfig.defaultState;
    final initialCt = widget.initialCity.isNotEmpty
        ? widget.initialCity
        : _selectedCountryConfig.defaultCity;

    _stateController = TextEditingController(text: initialSt);
    _cityController = TextEditingController(text: initialCt);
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
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        final savedCountry = accountState.preferences.country;
        if (savedCountry.isNotEmpty &&
            _selectedCountryConfig.name.toLowerCase() != savedCountry.toLowerCase()) {
          final matched = CountryTaxConfig.fromCountryName(savedCountry);
          if (matched.name != _selectedCountryConfig.name) {
            _onCountryChanged(matched);
          }
        }
      }
    } catch (_) {}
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
      _taxIdController.text = newCountry.defaultTaxId;
      _stateError = null;
      _cityError = null;
      _taxIdError = null;

      final states = CountryRegionsCatalog.getStatesForCountry(newCountry.name);
      if (states.isNotEmpty) {
        _stateController.text = newCountry.defaultState.isNotEmpty
            ? newCountry.defaultState
            : states.first.name;
        final cities = CountryRegionsCatalog.getCitiesForState(newCountry.name, _stateController.text);
        _cityController.text = newCountry.defaultCity.isNotEmpty
            ? newCountry.defaultCity
            : (cities.isNotEmpty ? cities.first : '');
      } else {
        _stateController.text = newCountry.defaultState;
        _cityController.text = newCountry.defaultCity;
      }
      _isManualStateInput = false;
      _isManualCityInput = false;
    });
  }

  void _showStatePicker(BuildContext context) {
    final states = CountryRegionsCatalog.getStatesForCountry(_selectedCountryConfig.name);
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _RegionPickerBottomSheet(
        title: 'Select ${_selectedCountryConfig.stateLabel}',
        searchHint: 'Search ${_selectedCountryConfig.stateLabel.toLowerCase()}...',
        items: states
            .map((s) => _PickerItem(
                  label: s.name,
                  badge: s.gstCode != null ? 'GST: ${s.gstCode}' : null,
                ))
            .toList(),
        selectedItem: _stateController.text,
        onSelected: (selectedLabel) {
          setState(() {
            _stateController.text = selectedLabel;
            _stateError = null;
            final cities = CountryRegionsCatalog.getCitiesForState(
              _selectedCountryConfig.name,
              selectedLabel,
            );
            if (cities.isNotEmpty && !cities.contains(_cityController.text)) {
              _cityController.clear();
            }
            final gstCode = CountryRegionsCatalog.getGstCodeForState(selectedLabel);
            if (gstCode != null && _selectedCountryConfig.hasGst) {
              if (_taxIdController.text.isEmpty ||
                  (RegExp(r'^\d{2}').hasMatch(_taxIdController.text) &&
                      _taxIdController.text.length <= 2)) {
                _taxIdController.text = gstCode;
                _taxIdController.selection = TextSelection.fromPosition(
                  TextPosition(offset: gstCode.length),
                );
              }
            }
          });
        },
        onEnterManual: () {
          setState(() {
            _isManualStateInput = true;
          });
        },
      ),
    );
  }

  void _showCityPicker(BuildContext context) {
    final cities = CountryRegionsCatalog.getCitiesForState(
      _selectedCountryConfig.name,
      _stateController.text,
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => _RegionPickerBottomSheet(
        title: 'Select ${_selectedCountryConfig.cityLabel}',
        searchHint: 'Search ${_selectedCountryConfig.cityLabel.toLowerCase()}...',
        items: cities.map((c) => _PickerItem(label: c)).toList(),
        selectedItem: _cityController.text,
        onSelected: (selectedCity) {
          setState(() {
            _cityController.text = selectedCity;
            _cityError = null;
          });
        },
        onEnterManual: () {
          setState(() {
            _isManualCityInput = true;
          });
        },
      ),
    );
  }

  bool get _isTaxExemptOrUnregistered {
    final reg = _taxRegistrationController.text.toLowerCase();
    return reg.contains('unregistered') ||
        reg.contains('exempt') ||
        reg.contains('not registered') ||
        reg.contains('no tax');
  }

  void _onSaveAndComplete() {
    final currentCountry = _selectedCountryConfig.name.trim();
    final currentState = _stateController.text.trim();
    final currentCity = _cityController.text.trim();
    final currentTaxReg = _taxRegistrationController.text.trim();
    final currentTaxId = _taxIdController.text.trim();

    String? stateErr;
    String? cityErr;
    String? taxIdErr;

    if (currentState.isEmpty) {
      stateErr = 'Please select or enter ${_selectedCountryConfig.stateLabel.toLowerCase()}';
    }

    if (currentCity.isEmpty) {
      cityErr = 'Please select or enter ${_selectedCountryConfig.cityLabel.toLowerCase()}';
    }

    if (!_isTaxExemptOrUnregistered && currentTaxId.isEmpty) {
      taxIdErr = 'Please enter ${_selectedCountryConfig.taxIdLabel} for registered business';
    }

    if (stateErr != null || cityErr != null || taxIdErr != null) {
      setState(() {
        _stateError = stateErr;
        _cityError = cityErr;
        _taxIdError = taxIdErr;
      });
      return;
    }

    setState(() {
      _stateError = null;
      _cityError = null;
      _taxIdError = null;
    });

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
        final ownerName = widget.ownerName.trim();
        final updatedProfile = state.profile.copyWith(
          storeName: widget.businessName,
          name: ownerName,
          initials: UserProfile.computeInitials(ownerName),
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
        // Regional Jurisdiction: State (First) & City (Second)
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              child: _buildStateSelector(context),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _buildCitySelector(context),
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
          enabled: !_isTaxExemptOrUnregistered,
          errorText: _taxIdError,
          onChanged: (_) {
            if (_taxIdError != null) {
              setState(() {
                _taxIdError = null;
              });
            }
          },
          hint: _selectedCountryConfig.hasGst &&
                  CountryRegionsCatalog.getGstCodeForState(_stateController.text) != null
              ? '15-digit GSTIN (e.g. ${CountryRegionsCatalog.getGstCodeForState(_stateController.text)}ABCDE1234F1Z5)'
              : _selectedCountryConfig.taxIdHint,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _onSaveAndComplete(),
        ),
        const SizedBox(height: 6),
        Text(
          _isTaxExemptOrUnregistered
              ? 'Deactivated: Tax registration number is not required for unregistered businesses.'
              : _selectedCountryConfig.taxIdDescription,
          style: TextStyle(
            fontSize: 11.5,
            color: _isTaxExemptOrUnregistered
                ? const Color(0xFF64748B)
                : const Color(0xFF64748B),
            fontWeight: _isTaxExemptOrUnregistered
                ? FontWeight.w500
                : FontWeight.w400,
            fontStyle: _isTaxExemptOrUnregistered ? FontStyle.italic : FontStyle.normal,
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
                  Expanded(
                    child: Text(
                      country.name,
                      style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1E293B),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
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
              if (_isTaxExemptOrUnregistered) {
                _taxIdController.clear();
                _taxIdError = null;
              } else {
                final gstCode = CountryRegionsCatalog.getGstCodeForState(_stateController.text);
                if (gstCode != null && _selectedCountryConfig.hasGst && _taxIdController.text.isEmpty) {
                  _taxIdController.text = gstCode;
                }
              }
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

  Widget _buildStateSelector(BuildContext context) {
    final label = _selectedCountryConfig.stateLabel;
    final stateVal = _stateController.text.trim();
    final gstCode = _selectedCountryConfig.hasGst
        ? CountryRegionsCatalog.getGstCodeForState(stateVal)
        : null;

    if (_isManualStateInput) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    _isManualStateInput = false;
                  });
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.list, size: 14, color: Color(0xFF0F3E99)),
                    SizedBox(width: 2),
                    Text(
                      'List',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F3E99),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildFieldItem(
            label: label,
            showLabel: false,
            controller: _stateController,
            errorText: _stateError,
            onChanged: (_) {
              if (_stateError != null) {
                setState(() => _stateError = null);
              }
            },
            hint: 'Enter $label',
            textInputAction: TextInputAction.next,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (gstCode != null) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2EBF8),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  'GST: $gstCode',
                  style: const TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F3E99),
                  ),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _showStatePicker(context),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _stateError != null ? const Color(0xFFDC2626) : Colors.transparent,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    stateVal.isNotEmpty ? stateVal : 'Select $label',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: stateVal.isNotEmpty ? FontWeight.w600 : FontWeight.w400,
                      color: stateVal.isNotEmpty
                          ? const Color(0xFF1E293B)
                          : const Color(0xFF94A3B8),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  onTap: () {
                    setState(() {
                      _isManualStateInput = true;
                    });
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      Icons.edit_note,
                      color: Color(0xFF64748B),
                      size: 18,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down,
                  color: Color(0xFF0F3E99),
                  size: 18,
                ),
              ],
            ),
          ),
        ),
        if (_stateError != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.error_outline, size: 12, color: Color(0xFFDC2626)),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  _stateError!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildCitySelector(BuildContext context) {
    final label = _selectedCountryConfig.cityLabel;
    final cityVal = _cityController.text.trim();

    if (_isManualCityInput) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              InkWell(
                onTap: () {
                  setState(() {
                    _isManualCityInput = false;
                  });
                },
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.list, size: 14, color: Color(0xFF0F3E99)),
                    SizedBox(width: 2),
                    Text(
                      'List',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF0F3E99),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          _buildFieldItem(
            label: label,
            showLabel: false,
            controller: _cityController,
            errorText: _cityError,
            onChanged: (_) {
              if (_cityError != null) {
                setState(() => _cityError = null);
              }
            },
            hint: 'Enter $label',
            textInputAction: TextInputAction.next,
          ),
        ],
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                label,
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: AppColors.textPrimary,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        InkWell(
          onTap: () => _showCityPicker(context),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            decoration: BoxDecoration(
              color: const Color(0xFFF1F5F9),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _cityError != null ? const Color(0xFFDC2626) : Colors.transparent,
                width: 1.2,
              ),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    cityVal.isNotEmpty ? cityVal : 'Select $label',
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: cityVal.isNotEmpty ? FontWeight.w600 : FontWeight.w400,
                      color: cityVal.isNotEmpty
                          ? const Color(0xFF1E293B)
                          : const Color(0xFF94A3B8),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                InkWell(
                  onTap: () {
                    setState(() {
                      _isManualCityInput = true;
                    });
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 2),
                    child: Icon(
                      Icons.edit_note,
                      color: Color(0xFF64748B),
                      size: 18,
                    ),
                  ),
                ),
                const Icon(
                  Icons.keyboard_arrow_down,
                  color: Color(0xFF0F3E99),
                  size: 18,
                ),
              ],
            ),
          ),
        ),
        if (_cityError != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.error_outline, size: 12, color: Color(0xFFDC2626)),
              const SizedBox(width: 3),
              Expanded(
                child: Text(
                  _cityError!,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }

  Widget _buildFieldItem({
    required String label,
    required TextEditingController controller,
    String? hint,
    bool showLabel = true,
    bool enabled = true,
    String? errorText,
    ValueChanged<String>? onChanged,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    final isFieldDisabled = !enabled;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showLabel && label.isNotEmpty) ...[
          Text(
            label,
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: isFieldDisabled ? const Color(0xFF94A3B8) : AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 6),
        ],
        Container(
          decoration: BoxDecoration(
            color: isFieldDisabled ? const Color(0xFFE2E8F0) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: errorText != null
                  ? const Color(0xFFDC2626)
                  : (isFieldDisabled ? const Color(0xFFCBD5E1) : Colors.transparent),
              width: 1.2,
            ),
          ),
          child: TextField(
            controller: controller,
            enabled: enabled,
            onChanged: onChanged,
            textInputAction: textInputAction ?? TextInputAction.next,
            onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
            style: AppTextStyles.cardTitle.copyWith(
              fontSize: 14,
              fontWeight: FontWeight.w500,
              color: isFieldDisabled ? const Color(0xFF94A3B8) : const Color(0xFF1E293B),
            ),
            decoration: InputDecoration(
              hintText: isFieldDisabled
                  ? 'Not applicable for unregistered business'
                  : hint,
              hintStyle: const TextStyle(fontSize: 13, color: Color(0xFF94A3B8)),
              suffixIcon: isFieldDisabled
                  ? const Icon(Icons.lock_outline, size: 18, color: Color(0xFF94A3B8))
                  : null,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 12,
              ),
              border: InputBorder.none,
              isDense: true,
            ),
          ),
        ),
        if (errorText != null) ...[
          const SizedBox(height: 4),
          Row(
            children: [
              const Icon(Icons.error_outline, size: 13, color: Color(0xFFDC2626)),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  errorText,
                  style: const TextStyle(
                    fontSize: 11,
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ],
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
                backgroundColor: const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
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
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                      fontSize: 15,
                      letterSpacing: 0.2,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(Icons.arrow_forward, size: 18, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PickerItem {
  final String label;
  final String? badge;

  const _PickerItem({required this.label, this.badge});
}

class _RegionPickerBottomSheet extends StatefulWidget {
  final String title;
  final String searchHint;
  final List<_PickerItem> items;
  final String? selectedItem;
  final ValueChanged<String> onSelected;
  final VoidCallback onEnterManual;

  const _RegionPickerBottomSheet({
    required this.title,
    required this.searchHint,
    required this.items,
    this.selectedItem,
    required this.onSelected,
    required this.onEnterManual,
  });

  @override
  State<_RegionPickerBottomSheet> createState() => _RegionPickerBottomSheetState();
}

class _RegionPickerBottomSheetState extends State<_RegionPickerBottomSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<_PickerItem> get _filteredItems {
    if (_query.isEmpty) return widget.items;
    final lower = _query.toLowerCase();
    return widget.items
        .where((item) =>
            item.label.toLowerCase().contains(lower) ||
            (item.badge != null && item.badge!.toLowerCase().contains(lower)))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;
    final filtered = _filteredItems;

    return Material(
      color: Colors.white,
      borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      clipBehavior: Clip.antiAlias,
      elevation: 16,
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.78,
        ),
        margin: EdgeInsets.only(bottom: bottomInset),
        child: SafeArea(
          top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 12),
            // Drag indicator
            Container(
              width: 44,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 14),

            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      widget.title,
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F172A),
                        letterSpacing: -0.2,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, color: Color(0xFF64748B), size: 22),
                    splashRadius: 20,
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),

            // Search Bar
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: TextField(
                  controller: _searchController,
                  autofocus: false,
                  onChanged: (val) {
                    setState(() {
                      _query = val.trim();
                    });
                  },
                  decoration: InputDecoration(
                    hintText: widget.searchHint,
                    hintStyle: const TextStyle(
                      color: Color(0xFF94A3B8),
                      fontSize: 14,
                    ),
                    prefixIcon: const Icon(
                      Icons.search,
                      color: Color(0xFF64748B),
                      size: 20,
                    ),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.cancel, size: 18, color: Color(0xFF94A3B8)),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {
                                _query = '';
                              });
                            },
                          )
                        : null,
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                  ),
                ),
              ),
            ),

            const Divider(height: 1, color: Color(0xFFE2E8F0)),

            // List of items
            Flexible(
              child: filtered.isEmpty
                  ? Padding(
                      padding: const EdgeInsets.all(28.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.location_off_outlined,
                            size: 40,
                            color: Color(0xFF94A3B8),
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No matching option found for "$_query"',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: Color(0xFF64748B),
                            ),
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0F3E99),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(10),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                            ),
                            icon: const Icon(Icons.edit_note, color: Colors.white, size: 18),
                            label: const Text(
                              'Type it manually',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            onPressed: () {
                              Navigator.pop(context);
                              widget.onEnterManual();
                            },
                          ),
                        ],
                      ),
                    )
                  : ListView.separated(
                      shrinkWrap: true,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      itemCount: filtered.length + 1,
                      separatorBuilder: (_, _) => const Divider(
                        height: 1,
                        color: Color(0xFFF1F5F9),
                        indent: 12,
                        endIndent: 12,
                      ),
                      itemBuilder: (ctx, index) {
                        // Extra item at bottom to enter manually if not in list
                        if (index == filtered.length) {
                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8),
                            child: ListTile(
                              leading: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFE2EBF8),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Icon(
                                  Icons.edit_outlined,
                                  color: Color(0xFF0F3E99),
                                  size: 18,
                                ),
                              ),
                              title: const Text(
                                'Other (Type manually)',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: Color(0xFF0F3E99),
                                ),
                              ),
                              subtitle: const Text(
                                'Can\'t find your location? Enter custom text',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: Color(0xFF64748B),
                                ),
                              ),
                              onTap: () {
                                Navigator.pop(context);
                                widget.onEnterManual();
                              },
                            ),
                          );
                        }

                        final item = filtered[index];
                        final isSelected = widget.selectedItem != null &&
                            widget.selectedItem!.trim().toLowerCase() ==
                                item.label.trim().toLowerCase();

                        return ListTile(
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                          tileColor: isSelected ? const Color(0xFFEEF4FF) : null,
                          title: Row(
                            children: [
                              Expanded(
                                child: Text(
                                  item.label,
                                  style: TextStyle(
                                    fontSize: 14.5,
                                    fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                                    color: isSelected
                                        ? const Color(0xFF0F3E99)
                                        : const Color(0xFF1E293B),
                                  ),
                                ),
                              ),
                              if (item.badge != null) ...[
                                const SizedBox(width: 8),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 6,
                                    vertical: 2,
                                  ),
                                  decoration: BoxDecoration(
                                    color: isSelected
                                        ? const Color(0xFF0F3E99)
                                        : const Color(0xFFE2EBF8),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                  child: Text(
                                    item.badge!,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontWeight: FontWeight.w700,
                                      color: isSelected
                                          ? Colors.white
                                          : const Color(0xFF0F3E99),
                                    ),
                                  ),
                                ),
                              ],
                            ],
                          ),
                          trailing: isSelected
                              ? const Icon(
                                  Icons.check_circle,
                                  color: Color(0xFF0F3E99),
                                  size: 20,
                                )
                              : null,
                          onTap: () {
                            Navigator.pop(context);
                            widget.onSelected(item.label);
                          },
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    ),
  );
}
}


