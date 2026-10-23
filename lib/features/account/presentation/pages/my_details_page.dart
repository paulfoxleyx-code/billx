import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/unsaved_changes_dialog.dart';
import '../../domain/entities/country_tax_config.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';

class MyDetailsPage extends StatefulWidget {
  final UserProfile profile;

  const MyDetailsPage({super.key, required this.profile});

  @override
  State<MyDetailsPage> createState() => _MyDetailsPageState();
}

class _MyDetailsPageState extends State<MyDetailsPage> {
  late final TextEditingController _businessNameController;
  late final TextEditingController _legalNameController;
  late final TextEditingController _typeController;
  late final TextEditingController _categoryController;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _taxIdController;

  late CountryTaxConfig _selectedCountryConfig;
  late String _taxRegistration;

  bool _isEditing = false;
  bool _isSaving = false;

  late String _initialBusinessName;
  late String _initialLegalName;
  late String _initialType;
  late String _initialCategory;
  late CountryTaxConfig _initialCountryConfig;
  late String _initialCity;
  late String _initialState;
  late String _initialTaxRegistration;
  late String _initialTaxId;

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

    _selectedCountryConfig = CountryTaxConfig.supportedCountries.firstWhere(
      (c) => c.name.toLowerCase() == prefs.country.toLowerCase(),
      orElse: () => CountryTaxConfig.supportedCountries.first,
    );

    _initialBusinessName = widget.profile.storeName;
    _initialLegalName = widget.profile.storeName;
    _initialType = '';
    _initialCategory = '';
    _initialCountryConfig = _selectedCountryConfig;
    _initialCity = prefs.city;
    _initialState = prefs.state;
    _initialTaxRegistration = prefs.taxRegistration.isNotEmpty
        ? prefs.taxRegistration
        : _selectedCountryConfig.defaultTaxRegistration;
    _initialTaxId = widget.profile.gstin.isNotEmpty ? widget.profile.gstin : prefs.taxId;

    _businessNameController = TextEditingController(text: _initialBusinessName);
    _legalNameController = TextEditingController(text: _initialLegalName);
    _typeController = TextEditingController(text: _initialType);
    _categoryController = TextEditingController(text: _initialCategory);
    _cityController = TextEditingController(text: _initialCity);
    _stateController = TextEditingController(text: _initialState);
    _taxRegistration = _initialTaxRegistration;
    _taxIdController = TextEditingController(text: _initialTaxId);

    for (final c in [
      _businessNameController,
      _legalNameController,
      _typeController,
      _categoryController,
      _cityController,
      _stateController,
      _taxIdController,
    ]) {
      c.addListener(_onFieldChanged);
    }
  }

  void _onFieldChanged() {
    if (mounted) setState(() {});
  }

  bool get _hasChanges {
    if (_isSaving) return false;
    return _businessNameController.text.trim() != _initialBusinessName ||
        _legalNameController.text.trim() != _initialLegalName ||
        _typeController.text.trim() != _initialType ||
        _categoryController.text.trim() != _initialCategory ||
        _selectedCountryConfig.id != _initialCountryConfig.id ||
        _cityController.text.trim() != _initialCity ||
        _stateController.text.trim() != _initialState ||
        _taxRegistration != _initialTaxRegistration ||
        _taxIdController.text.trim() != _initialTaxId;
  }

  void _resetToInitial() {
    _businessNameController.text = _initialBusinessName;
    _legalNameController.text = _initialLegalName;
    _typeController.text = _initialType;
    _categoryController.text = _initialCategory;
    _selectedCountryConfig = _initialCountryConfig;
    _cityController.text = _initialCity;
    _stateController.text = _initialState;
    _taxRegistration = _initialTaxRegistration;
    _taxIdController.text = _initialTaxId;
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _legalNameController.dispose();
    _typeController.dispose();
    _categoryController.dispose();
    _cityController.dispose();
    _stateController.dispose();
    _taxIdController.dispose();
    super.dispose();
  }

  void _onCountryChanged(CountryTaxConfig newCountry) {
    if (!_isEditing) return;
    setState(() {
      _selectedCountryConfig = newCountry;
      if (_cityController.text.isEmpty || _cityController.text == _initialCountryConfig.defaultCity) {
        _cityController.text = newCountry.defaultCity;
      }
      if (_stateController.text.isEmpty || _stateController.text == _initialCountryConfig.defaultState) {
        _stateController.text = newCountry.defaultState;
      }
      if (!newCountry.taxRegistrationOptions.contains(_taxRegistration)) {
        _taxRegistration = newCountry.defaultTaxRegistration;
      }
      if (_taxIdController.text == _initialCountryConfig.defaultTaxId) {
        _taxIdController.text = newCountry.defaultTaxId;
      }
    });
  }

  void _save() {
    final businessName = _businessNameController.text.trim();
    final legalName = _legalNameController.text.trim();
    if (businessName.isEmpty || legalName.isEmpty) return;

    _isSaving = true;
    _initialBusinessName = businessName;
    _initialLegalName = legalName;
    _initialType = _typeController.text.trim();
    _initialCategory = _categoryController.text.trim();
    _initialCountryConfig = _selectedCountryConfig;
    _initialCity = _cityController.text.trim();
    _initialState = _stateController.text.trim();
    _initialTaxRegistration = _taxRegistration;
    _initialTaxId = _taxIdController.text.trim();

    try {
      final accountBloc = context.read<AccountBloc>();
      final state = accountBloc.state;
      OnboardingPreferences currentPrefs = const OnboardingPreferences();
      if (state is AccountLoadedState) {
        currentPrefs = state.preferences;
      }

      final updatedPrefs = currentPrefs.copyWith(
        country: _initialCountryConfig.name,
        state: _initialState,
        city: _initialCity,
        taxRegistration: _initialTaxRegistration,
        taxId: _initialTaxId,
      );
      accountBloc.add(SavePreferencesEvent(updatedPrefs));

      final updatedProfile = widget.profile.copyWith(
        storeName: businessName,
        address: '$_initialCity, $_initialState, ${_initialCountryConfig.name}',
        gstin: _initialTaxId,
      );
      accountBloc.add(UpdateProfileEvent(updatedProfile));
    } catch (_) {}

    setState(() {
      _isEditing = false;
      _isSaving = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Details saved successfully'),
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
          title: 'My Details',
          subtitle: 'Business & tax information',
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
          _buildBusinessIdentitySection(),
          const SizedBox(height: 20),
          _buildShopLocationSection(),
          const SizedBox(height: 20),
          _buildTaxDetailsSection(),
          const SizedBox(height: 28),
        ],
      ),
    );
  }

  Widget _buildTabletDesktopView(
    BuildContext context, {
    required bool isDesktop,
  }) {
    return Center(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxWidth: isDesktop ? 1040 : 820,
        ),
        child: SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.symmetric(
            horizontal: isDesktop ? 32 : 24,
            vertical: 24,
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Left Column: Business Identity Information
              Expanded(
                flex: isDesktop ? 5 : 5,
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppDimensions.borderRadiusLarge,
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: _buildBusinessIdentitySection(),
                    ),
                    const SizedBox(height: 20),
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(
                        color: AppColors.background,
                        borderRadius: AppDimensions.borderRadiusLarge,
                        border: Border.all(color: AppColors.cardBorder),
                      ),
                      child: _buildShopLocationSection(),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 24),

              // Right Column: Tax Details & Invoicing Compliance
              Expanded(
                flex: isDesktop ? 5 : 5,
                child: Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    borderRadius: AppDimensions.borderRadiusLarge,
                    border: Border.all(color: AppColors.cardBorder),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildTaxDetailsSection(),
                      const SizedBox(height: 20),
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: AppColors.primaryBlueLight,
                          borderRadius: AppDimensions.borderRadiusLarge,
                        ),
                        child: Text(
                          'Your business name, location, and ${_selectedCountryConfig.taxIdLabel} are automatically printed on customer invoices and receipts.',
                          style: AppTextStyles.cardSubtitle,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBusinessIdentitySection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business identity',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 18),
        _field('Business name', _businessNameController, hint: 'Enter business name'),
        const SizedBox(height: 16),
        _field('Legal business name', _legalNameController, hint: 'Enter legal business name'),
        const SizedBox(height: 16),
        _field('Business type', _typeController, hint: 'e.g. Sole proprietorship, Partnership'),
        const SizedBox(height: 16),
        _field('Business category', _categoryController, hint: 'e.g. Retail, Grocery, Stationery'),
      ],
    );
  }

  Widget _buildShopLocationSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Shop location',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 18),
        Text('Country', style: AppTextStyles.cardTitle),
        const SizedBox(height: 7),
        _buildCountrySelector(),
        const SizedBox(height: 14),
        _buildTaxFrameworkBanner(),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _field('City', _cityController, hint: 'Enter city'),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: _field(
                _selectedCountryConfig.stateLabel,
                _stateController,
                hint: 'Enter ${_selectedCountryConfig.stateLabel.toLowerCase()}',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildCountrySelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: _isEditing ? AppColors.searchBarBg : AppColors.cardBorder.withValues(alpha: 0.15),
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<CountryTaxConfig>(
          value: _selectedCountryConfig,
          isExpanded: true,
          disabledHint: Row(
            children: [
              Text(_selectedCountryConfig.flag, style: const TextStyle(fontSize: 18)),
              const SizedBox(width: 10),
              Text(
                _selectedCountryConfig.name,
                style: const TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1E293B),
                ),
              ),
              const Spacer(),
              _countryBadge(_selectedCountryConfig),
            ],
          ),
          icon: Icon(
            Icons.arrow_drop_down,
            color: _isEditing ? const Color(0xFF0F3E99) : AppColors.textSecondary,
          ),
          onChanged: _isEditing
              ? (CountryTaxConfig? newCountry) {
                  if (newCountry != null) {
                    _onCountryChanged(newCountry);
                  }
                }
              : null,
          items: CountryTaxConfig.supportedCountries.map((CountryTaxConfig country) {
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
                  _countryBadge(country),
                ],
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _countryBadge(CountryTaxConfig country) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: country.hasGst ? const Color(0xFFDCFCE7) : const Color(0xFFE2EBF8),
        borderRadius: BorderRadius.circular(4),
      ),
      child: Text(
        country.hasGst ? 'GST' : 'VAT / Tax',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.bold,
          color: country.hasGst ? const Color(0xFF15803D) : const Color(0xFF0F3E99),
        ),
      ),
    );
  }

  Widget _buildTaxFrameworkBanner() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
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
    );
  }

  Widget _buildTaxDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Tax details',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 18),
        Text(
          _selectedCountryConfig.taxRegistrationLabel,
          style: AppTextStyles.cardTitle,
        ),
        const SizedBox(height: 8),
        _buildTaxRegistrationSelector(),
        const SizedBox(height: 16),
        _field(
          _selectedCountryConfig.taxIdLabel,
          _taxIdController,
          hint: _selectedCountryConfig.taxIdHint,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => _save(),
        ),
        if (_selectedCountryConfig.taxIdDescription.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(
            _selectedCountryConfig.taxIdDescription,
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

  Widget _buildTaxRegistrationSelector() {
    final options = _selectedCountryConfig.taxRegistrationOptions;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: options.map((opt) {
        final isSelected = _taxRegistration == opt;

        return ChoiceChip(
          avatar: isSelected
              ? const Icon(Icons.check, size: 16, color: Color(0xFF0F3E99))
              : null,
          label: Text(opt),
          selected: isSelected,
          onSelected: _isEditing
              ? (_) {
                  setState(() {
                    _taxRegistration = opt;
                  });
                }
              : null,
          selectedColor: const Color(0xFFE2EBF8),
          backgroundColor: _isEditing ? AppColors.background : AppColors.cardBorder.withValues(alpha: 0.1),
          labelStyle: TextStyle(
            fontSize: 13,
            fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
            color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF334155),
          ),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(8),
            side: BorderSide(
              color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFFCBD5E1),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        );
      }).toList(),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    String? hint,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.cardTitle),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          readOnly: !_isEditing,
          textInputAction: textInputAction ?? TextInputAction.next,
          onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
            filled: true,
            fillColor: _isEditing ? AppColors.searchBarBg : AppColors.cardBorder.withValues(alpha: 0.15),
            border: OutlineInputBorder(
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
      ],
    );
  }

  Widget _buildBottomBar() {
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
          child: !_isEditing
              ? ElevatedButton.icon(
                  onPressed: () => setState(() => _isEditing = true),
                  icon: const Icon(Icons.edit, size: 18),
                  label: Text('Edit Details', style: AppTextStyles.actionButtonText.copyWith(fontSize: 16)),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryBlueLight,
                    foregroundColor: AppColors.primaryBlueDark,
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
                          backgroundColor: AppColors.actionAmber,
                          foregroundColor: AppColors.textPrimary,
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
                          style: AppTextStyles.actionButtonText.copyWith(fontSize: 16),
                        ),
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}
