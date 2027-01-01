import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import '../../domain/entities/country_regions_catalog.dart';
import '../../domain/entities/country_tax_config.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../widgets/region_picker_bottom_sheet.dart';

typedef BusinessDetailsPage = MyDetailsPage;

enum UnsavedChangesAction { discard, save }

class MyDetailsPage extends StatefulWidget {
  final UserProfile profile;
  final OnboardingPreferences? preferences;

  const MyDetailsPage({super.key, required this.profile, this.preferences});

  @override
  State<MyDetailsPage> createState() => _MyDetailsPageState();
}

class _MyDetailsPageState extends State<MyDetailsPage> {
  late final TextEditingController _businessNameController;
  late final TextEditingController _domainController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  late List<TextEditingController> _additionalPhoneControllers;
  late final TextEditingController _cityController;
  late final TextEditingController _stateController;
  late final TextEditingController _taxIdController;
  late final TextEditingController _streetController;
  late final TextEditingController _pinCodeController;

  // FocusNodes for keyboard flow
  late final FocusNode _businessNameFocusNode;
  late final FocusNode _domainFocusNode;
  late final FocusNode _emailFocusNode;
  late final FocusNode _phoneFocusNode;
  late List<FocusNode> _additionalPhoneFocusNodes;
  late final FocusNode _cityFocusNode;
  late final FocusNode _stateFocusNode;
  late final FocusNode _taxIdFocusNode;
  late final FocusNode _streetFocusNode;
  late final FocusNode _pinCodeFocusNode;

  late List<String> _initialAdditionalPhones;

  bool _printAddressOnInvoices = true;
  bool _printPhoneOnInvoices = true;
  bool _printEmailOnInvoices = true;

  late CountryTaxConfig _selectedCountryConfig;
  late String _taxRegistration;

  late BusinessType _selectedBusinessType;
  late String _selectedCategory;

  bool _isEditing = false;
  bool _isSaving = false;
  bool _isManualStateInput = false;
  bool _isManualCityInput = false;

  late String _initialBusinessName;
  late String _initialDomain;
  late String _initialEmail;
  late String _initialPhone;
  late BusinessType _initialBusinessType;
  late String _initialCategory;
  late CountryTaxConfig _initialCountryConfig;
  late String _initialCity;
  late String _initialState;
  late String _initialTaxRegistration;
  late String _initialTaxId;
  late String _initialStreet;
  late String _initialPinCode;
  late bool _initialPrintAddressOnInvoices;
  late bool _initialPrintPhoneOnInvoices;
  late bool _initialPrintEmailOnInvoices;

  // Curated categories matching "What type of business do you run?" section
  static const List<String> _vendorCategories = [
    'Grocery & Supermarket',
    'Mobile, Electronics & Computers',
    'Clothing, Apparel & Footwear',
    'Hardware, Electrical & Sanitary',
    'Pharmacy & Medical Store',
    'Cosmetics & Beauty Store',
    'Cafe, Coffee & Snacks',
    'Restaurant, Bakery & Cafe',
    'Wholesale Distributor & FMCG',
    'Books & Stationery Store',
    'Other',
  ];

  static const List<String> _serviceCategories = [
    'Repair & Maintenance (Auto/Home)',
    'IT, Creative, Freelance & Web',
    'Accounting, Legal & Consulting',
    'Salon, Spa & Personal Care',
    'Education, Tuition & Coaching',
    'Healthcare, Clinic & Diagnostics',
    'Logistics, Transport & Delivery',
    'Cleaning & Facility Services',
    'Other',
  ];

  @override
  void initState() {
    super.initState();

    OnboardingPreferences prefs =
        widget.preferences ?? const OnboardingPreferences();
    if (widget.preferences == null) {
      try {
        final bloc = context.read<AccountBloc>();
        if (bloc.state is AccountLoadedState) {
          prefs = (bloc.state as AccountLoadedState).preferences;
        }
      } catch (_) {}
    }

    _selectedCountryConfig = CountryTaxConfig.supportedCountries.firstWhere(
      (c) => c.name.toLowerCase() == prefs.country.toLowerCase(),
      orElse: () => CountryTaxConfig.supportedCountries.first,
    );

    _selectedBusinessType = prefs.businessType;
    _selectedCategory = prefs.businessCategory.isNotEmpty
        ? prefs.businessCategory
        : (_selectedBusinessType == BusinessType.services
              ? _serviceCategories.first
              : _vendorCategories.first);

    _initialBusinessName = widget.profile.storeName;
    _initialDomain = widget.profile.domain;
    _initialEmail = widget.profile.email;
    _initialPhone = widget.profile.phoneNumber;
    _initialAdditionalPhones = List<String>.from(
      widget.profile.additionalPhoneNumbers,
    );
    _initialBusinessType = _selectedBusinessType;
    _initialCategory = _selectedCategory;
    _initialCountryConfig = _selectedCountryConfig;
    _initialCity = prefs.city;
    _initialState = prefs.state;
    _initialTaxRegistration = prefs.taxRegistration.isNotEmpty
        ? prefs.taxRegistration
        : _selectedCountryConfig.defaultTaxRegistration;
    _initialTaxId = widget.profile.gstin.isNotEmpty
        ? widget.profile.gstin
        : prefs.taxId;

    _businessNameController = TextEditingController(text: _initialBusinessName);
    _domainController = TextEditingController(text: _initialDomain);
    _emailController = TextEditingController(text: _initialEmail);
    _phoneController = TextEditingController(text: _initialPhone);
    _additionalPhoneControllers = _initialAdditionalPhones
        .map((p) => TextEditingController(text: p))
        .toList();
    _additionalPhoneFocusNodes = _initialAdditionalPhones
        .map((_) => FocusNode())
        .toList();
    _cityController = TextEditingController(text: _initialCity);
    _stateController = TextEditingController(text: _initialState);
    _taxRegistration = _initialTaxRegistration;
    _taxIdController = TextEditingController(text: _initialTaxId);

    final addrParts = widget.profile.address.split(',');
    _initialStreet = addrParts.isNotEmpty && addrParts[0].trim().isNotEmpty
        ? addrParts[0].trim()
        : '';
    final pinMatch = RegExp(r'\b\d{5,6}\b').firstMatch(widget.profile.address);
    _initialPinCode = pinMatch != null ? pinMatch.group(0)! : '';
    _initialPrintAddressOnInvoices = prefs.printAddressOnInvoice;
    _initialPrintPhoneOnInvoices = prefs.printPhoneOnInvoice;
    _initialPrintEmailOnInvoices = prefs.printEmailOnInvoice;

    _streetController = TextEditingController(text: _initialStreet);
    _pinCodeController = TextEditingController(text: _initialPinCode);
    _printAddressOnInvoices = _initialPrintAddressOnInvoices;
    _printPhoneOnInvoices = _initialPrintPhoneOnInvoices;
    _printEmailOnInvoices = _initialPrintEmailOnInvoices;

    _streetFocusNode = FocusNode();
    _pinCodeFocusNode = FocusNode();

    _businessNameFocusNode = FocusNode();
    _domainFocusNode = FocusNode();
    _emailFocusNode = FocusNode();
    _phoneFocusNode = FocusNode();
    _cityFocusNode = FocusNode();
    _stateFocusNode = FocusNode();
    _taxIdFocusNode = FocusNode();

    for (final c in [
      _businessNameController,
      _domainController,
      _emailController,
      _phoneController,
      ..._additionalPhoneControllers,
      _cityController,
      _stateController,
      _taxIdController,
      _streetController,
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
    final currentAdditionalPhones = _additionalPhoneControllers
        .map((c) => c.text.trim())
        .toList();
    final additionalChanged =
        currentAdditionalPhones.length != _initialAdditionalPhones.length ||
        !_listEquals(currentAdditionalPhones, _initialAdditionalPhones);

    return _businessNameController.text.trim() != _initialBusinessName ||
        _domainController.text.trim() != _initialDomain ||
        _emailController.text.trim() != _initialEmail ||
        _phoneController.text.trim() != _initialPhone ||
        additionalChanged ||
        _selectedBusinessType != _initialBusinessType ||
        _selectedCategory != _initialCategory ||
        _selectedCountryConfig.id != _initialCountryConfig.id ||
        _cityController.text.trim() != _initialCity ||
        _stateController.text.trim() != _initialState ||
        _taxRegistration != _initialTaxRegistration ||
        _taxIdController.text.trim() != _initialTaxId ||
        _streetController.text.trim() != _initialStreet ||
        _pinCodeController.text.trim() != _initialPinCode ||
        _printAddressOnInvoices != _initialPrintAddressOnInvoices ||
        _printPhoneOnInvoices != _initialPrintPhoneOnInvoices ||
        _printEmailOnInvoices != _initialPrintEmailOnInvoices;
  }

  bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  void _resetToInitial() {
    _businessNameController.text = _initialBusinessName;
    _domainController.text = _initialDomain;
    _emailController.text = _initialEmail;
    _phoneController.text = _initialPhone;
    for (final c in _additionalPhoneControllers) {
      c.dispose();
    }
    for (final f in _additionalPhoneFocusNodes) {
      f.dispose();
    }
    _additionalPhoneControllers = _initialAdditionalPhones
        .map((p) => TextEditingController(text: p))
        .toList();
    _additionalPhoneFocusNodes = _initialAdditionalPhones
        .map((_) => FocusNode())
        .toList();
    for (final c in _additionalPhoneControllers) {
      c.addListener(_onFieldChanged);
    }
    _selectedBusinessType = _initialBusinessType;
    _selectedCategory = _initialCategory;
    _selectedCountryConfig = _initialCountryConfig;
    _cityController.text = _initialCity;
    _stateController.text = _initialState;
    _taxRegistration = _initialTaxRegistration;
    _taxIdController.text = _initialTaxId;
    _streetController.text = _initialStreet;
    _pinCodeController.text = _initialPinCode;
    _printAddressOnInvoices = _initialPrintAddressOnInvoices;
    _printPhoneOnInvoices = _initialPrintPhoneOnInvoices;
    _printEmailOnInvoices = _initialPrintEmailOnInvoices;
    _isManualStateInput = false;
    _isManualCityInput = false;
  }

  @override
  void dispose() {
    _businessNameController.dispose();
    _domainController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    for (final c in _additionalPhoneControllers) {
      c.dispose();
    }
    for (final f in _additionalPhoneFocusNodes) {
      f.dispose();
    }
    _cityController.dispose();
    _stateController.dispose();
    _taxIdController.dispose();
    _streetController.dispose();
    _pinCodeController.dispose();

    _businessNameFocusNode.dispose();
    _domainFocusNode.dispose();
    _emailFocusNode.dispose();
    _phoneFocusNode.dispose();
    _cityFocusNode.dispose();
    _stateFocusNode.dispose();
    _taxIdFocusNode.dispose();
    _streetFocusNode.dispose();
    _pinCodeFocusNode.dispose();

    super.dispose();
  }

  void _onCountryChanged(CountryTaxConfig newCountry) {
    if (!_isEditing) return;
    setState(() {
      _selectedCountryConfig = newCountry;

      final states = CountryRegionsCatalog.getStatesForCountry(newCountry.name);
      if (states.isNotEmpty) {
        _stateController.text = newCountry.defaultState.isNotEmpty
            ? newCountry.defaultState
            : states.first.name;
        final cities = CountryRegionsCatalog.getCitiesForState(
          newCountry.name,
          _stateController.text,
        );
        _cityController.text = newCountry.defaultCity.isNotEmpty
            ? newCountry.defaultCity
            : (cities.isNotEmpty ? cities.first : '');
      } else {
        _stateController.text = newCountry.defaultState;
        _cityController.text = newCountry.defaultCity;
      }

      if (!newCountry.taxRegistrationOptions.contains(_taxRegistration)) {
        _taxRegistration = newCountry.defaultTaxRegistration;
      }
      _taxIdController.text = newCountry.defaultTaxId;

      _isManualStateInput = false;
      _isManualCityInput = false;
    });
  }

  void _showBusinessTypePicker() {
    if (!_isEditing) return;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            return SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: AppColors.cardBorder,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Select business model',
                      style: AppTextStyles.sectionHeaderTitle.copyWith(
                        fontSize: 18,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Choose what type of business you run',
                      style: AppTextStyles.cardSubtitle,
                    ),
                    const SizedBox(height: 18),
                    // Option 1: Vendor / Retail / Wholesale
                    _buildBusinessTypeOptionTile(
                      type: BusinessType.vendor,
                      title: 'Vendor / Retail / Wholesale',
                      badge: 'Products & Inventory',
                      description: 'Shops selling physical inventory, items, retail or wholesale goods',
                      icon: Icons.storefront_outlined,
                      isSelected: _selectedBusinessType == BusinessType.vendor,
                      onTap: () {
                        setState(() {
                          _selectedBusinessType = BusinessType.vendor;
                          if (!_vendorCategories.contains(_selectedCategory)) {
                            _selectedCategory = _vendorCategories.first;
                          }
                        });
                        Navigator.of(ctx).pop();
                      },
                    ),
                    const SizedBox(height: 12),
                    // Option 2: Services
                    _buildBusinessTypeOptionTile(
                      type: BusinessType.services,
                      title: 'Services',
                      badge: 'Billed Services',
                      description: 'Professionals, repair, agencies, salons, or service providers',
                      icon: Icons.handyman_outlined,
                      isSelected:
                          _selectedBusinessType == BusinessType.services,
                      onTap: () {
                        setState(() {
                          _selectedBusinessType = BusinessType.services;
                          if (!_serviceCategories.contains(_selectedCategory)) {
                            _selectedCategory = _serviceCategories.first;
                          }
                        });
                        Navigator.of(ctx).pop();
                      },
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  void _showCategoryPicker() {
    if (!_isEditing) return;

    final categories = _selectedBusinessType == BusinessType.services
        ? _serviceCategories
        : _vendorCategories;

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.background,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.75,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 40,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.cardBorder,
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    'Select business category',
                    style: AppTextStyles.sectionHeaderTitle.copyWith(
                      fontSize: 18,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Choose the primary category for your ${_selectedBusinessType.displayName.toLowerCase()}',
                    style: AppTextStyles.cardSubtitle,
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: SingleChildScrollView(
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 10,
                        children: categories.map((cat) {
                          final isSelected = cat == _selectedCategory;
                          return InkWell(
                            onTap: () {
                              setState(() => _selectedCategory = cat);
                              Navigator.of(ctx).pop();
                            },
                            borderRadius: BorderRadius.circular(10),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 150),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              decoration: BoxDecoration(
                                color: isSelected
                                    ? AppColors.primaryBlueLight
                                    : AppColors.searchBarBg,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: isSelected
                                      ? AppColors.primaryBlue
                                      : AppColors.cardBorder,
                                  width: isSelected ? 1.5 : 1,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  if (isSelected) ...[
                                    const Icon(
                                      Icons.check_rounded,
                                      size: 16,
                                      color: AppColors.primaryBlue,
                                    ),
                                    const SizedBox(width: 6),
                                  ],
                                  Text(
                                    cat,
                                    style: AppTextStyles.cardSubtitle.copyWith(
                                      fontSize: 13.5,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w500,
                                      color: isSelected
                                          ? AppColors.primaryBlueDark
                                          : AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _save() {
    final businessName = _businessNameController.text.trim();
    if (businessName.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Business name cannot be empty'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    _isSaving = true;
    _initialBusinessName = businessName;
    _initialDomain = _domainController.text.trim();
    _initialEmail = _emailController.text.trim();
    _initialPhone = _phoneController.text.trim();
    final savedAdditionalPhones = _additionalPhoneControllers
        .map((c) => c.text.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    _initialAdditionalPhones = List<String>.from(savedAdditionalPhones);
    _initialBusinessType = _selectedBusinessType;
    _initialCategory = _selectedCategory;
    _initialCountryConfig = _selectedCountryConfig;
    _initialCity = _cityController.text.trim();
    _initialState = _stateController.text.trim();
    _initialTaxRegistration = _taxRegistration;
    _initialTaxId = _taxIdController.text.trim();
    _initialStreet = _streetController.text.trim();
    _initialPinCode = _pinCodeController.text.trim();
    _initialPrintAddressOnInvoices = _printAddressOnInvoices;
    _initialPrintPhoneOnInvoices = _printPhoneOnInvoices;
    _initialPrintEmailOnInvoices = _printEmailOnInvoices;

    try {
      final accountBloc = context.read<AccountBloc>();
      final state = accountBloc.state;
      OnboardingPreferences currentPrefs = const OnboardingPreferences();
      if (state is AccountLoadedState) {
        currentPrefs = state.preferences;
      }

      final updatedPrefs = currentPrefs.copyWith(
        businessType: _initialBusinessType,
        businessCategory: _initialCategory,
        country: _initialCountryConfig.name,
        state: _initialState,
        city: _initialCity,
        taxRegistration: _initialTaxRegistration,
        taxId: _initialTaxId,
        printAddressOnInvoice: _initialPrintAddressOnInvoices,
        printPhoneOnInvoice: _initialPrintPhoneOnInvoices,
        printEmailOnInvoice: _initialPrintEmailOnInvoices,
      );
      accountBloc.add(SavePreferencesEvent(updatedPrefs));

      final updatedProfile = widget.profile.copyWith(
        storeName: businessName,
        address: '$_initialCity, $_initialState, ${_initialCountryConfig.name}',
        gstin: _initialTaxId,
        domain: _initialDomain,
        email: _initialEmail,
        phoneNumber: _initialPhone,
        additionalPhoneNumbers: savedAdditionalPhones,
      );
      accountBloc.add(UpdateProfileEvent(updatedProfile));
    } catch (_) {}

    setState(() {
      _isEditing = false;
      _isSaving = false;
      _isManualStateInput = false;
      _isManualCityInput = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Details saved successfully'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<UnsavedChangesAction?> _showDiscardOrSaveDialog() {
    return showDialog<UnsavedChangesAction>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.background,
        shape: RoundedRectangleBorder(
          borderRadius: AppDimensions.borderRadiusLarge,
        ),
        titlePadding: const EdgeInsets.fromLTRB(24, 24, 24, 8),
        contentPadding: const EdgeInsets.fromLTRB(24, 0, 24, 20),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Text(
          'Discard or Save Changes?',
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'You have unsaved changes. Do you want to save your edits or discard them?',
          style: AppTextStyles.cardSubtitle.copyWith(
            fontSize: 14,
            height: 1.45,
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          OutlinedButton(
            onPressed: () =>
                Navigator.of(ctx).pop(UnsavedChangesAction.discard),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.statusOverdueText,
              side: const BorderSide(color: AppColors.statusOverdueText),
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusMedium,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            ),
            child: Text(
              'Discard',
              style: AppTextStyles.actionButtonText.copyWith(
                fontSize: 14,
                color: AppColors.statusOverdueText,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop(UnsavedChangesAction.save),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryBlue,
              foregroundColor: Colors.white,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: AppDimensions.borderRadiusMedium,
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            child: Text(
              'Save',
              style: AppTextStyles.actionButtonText.copyWith(
                fontSize: 14,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _handleCancel() async {
    if (!_hasChanges) {
      setState(() {
        _isEditing = false;
      });
      return;
    }

    final action = await _showDiscardOrSaveDialog();
    if (action == null) return;

    if (action == UnsavedChangesAction.save) {
      _save();
    } else if (action == UnsavedChangesAction.discard) {
      setState(() {
        _resetToInitial();
        _isEditing = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: {
        const SingleActivator(LogicalKeyboardKey.escape): () {
          if (_isEditing) {
            _handleCancel();
          } else {
            Navigator.of(context).maybePop();
          }
        },
        const SingleActivator(LogicalKeyboardKey.enter, control: true): () {
          if (_isEditing) {
            _save();
          }
        },
        const SingleActivator(LogicalKeyboardKey.enter, meta: true): () {
          if (_isEditing) {
            _save();
          }
        },
        const SingleActivator(
          LogicalKeyboardKey.numpadEnter,
          control: true,
        ): () {
          if (_isEditing) {
            _save();
          }
        },
        const SingleActivator(LogicalKeyboardKey.numpadEnter, meta: true): () {
          if (_isEditing) {
            _save();
          }
        },
      },
      child: Focus(
        autofocus: true,
        child: PopScope(
          canPop: !_hasChanges,
          onPopInvokedWithResult: (didPop, result) async {
            if (didPop || _isSaving) return;
            final action = await _showDiscardOrSaveDialog();
            if (!context.mounted || action == null) return;

            if (action == UnsavedChangesAction.save) {
              _save();
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            } else if (action == UnsavedChangesAction.discard) {
              _isSaving = true;
              _resetToInitial();
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            }
          },
          child: Scaffold(
            backgroundColor: AppColors.background,
            appBar: const CommonAppBar(
              title: 'Business Details',
              subtitle: 'Business, tax & store contact information',
              showBackButton: true,
              backgroundColor: AppColors.background,
            ),
            body: SafeArea(
              top: false,
              child: ResponsiveLayout(
                mobile: (context) => _buildMobile(context),
                tablet: (context) =>
                    _buildConstrained(context, isDesktop: false),
                desktop: (context) =>
                    _buildConstrained(context, isDesktop: true),
              ),
            ),
            bottomNavigationBar: _buildBottomBar(),
          ),
        ),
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
          _buildBusinessSection(),
          const SizedBox(height: 24),
          _buildShopLocationSection(),
          const SizedBox(height: 24),
          _buildTaxDetailsSection(),
          const SizedBox(height: 24),
          _buildInvoicePreferencesSection(),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildConstrained(BuildContext context, {required bool isDesktop}) {
    if (isDesktop) {
      return TabletConstrainedBody(
        maxWidth: 1000,
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        scrollable: false,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 5,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildBusinessSection(),
                    const SizedBox(height: 24),
                    _buildShopLocationSection(),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 32),
            Expanded(
              flex: 5,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildTaxDetailsSection(),
                    const SizedBox(height: 24),
                    _buildInvoicePreferencesSection(),
                    const SizedBox(height: 24),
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
      );
    }

    return TabletConstrainedBody(
      maxWidth: 720,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
      scrollable: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildBusinessSection(),
          const SizedBox(height: 24),
          _buildShopLocationSection(),
          const SizedBox(height: 24),
          _buildTaxDetailsSection(),
          const SizedBox(height: 24),
          _buildInvoicePreferencesSection(),
          const SizedBox(height: 24),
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
    );
  }

  Widget _buildBusinessSection() {
    final typeName = _selectedBusinessType.displayName;
    final isVendor = _selectedBusinessType == BusinessType.vendor;
    final typeBadge = isVendor ? 'Products & Inventory' : 'Billed Services';
    final typeIcon = isVendor
        ? Icons.storefront_outlined
        : Icons.handyman_outlined;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _field(
          'Business name',
          _businessNameController,
          focusNode: _businessNameFocusNode,
          hint: 'Enter business name',
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _domainFocusNode.requestFocus(),
        ),
        const SizedBox(height: 16),
        _field(
          'Domain',
          _domainController,
          focusNode: _domainFocusNode,
          hint: 'e.g. www.yourstore.com',
          keyboardType: TextInputType.url,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _emailFocusNode.requestFocus(),
        ),
        const SizedBox(height: 16),
        _field(
          'Company mail',
          _emailController,
          focusNode: _emailFocusNode,
          hint: 'e.g. contact@yourstore.com',
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _phoneFocusNode.requestFocus(),
        ),
        const SizedBox(height: 16),
        _field(
          'Mobile number',
          _phoneController,
          focusNode: _phoneFocusNode,
          hint: 'e.g. +91 9XXXXXXXXX',
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.next,
          onSubmitted: (_) {
            if (_additionalPhoneFocusNodes.isNotEmpty) {
              _additionalPhoneFocusNodes.first.requestFocus();
            } else if (_isManualStateInput) {
              _stateFocusNode.requestFocus();
            } else if (_isManualCityInput) {
              _cityFocusNode.requestFocus();
            } else {
              _streetFocusNode.requestFocus();
            }
          },
        ),
        for (int i = 0; i < _additionalPhoneControllers.length; i++) ...[
          const SizedBox(height: 12),
          _field(
            'Additional phone ${i + 1}',
            _additionalPhoneControllers[i],
            focusNode: _additionalPhoneFocusNodes[i],
            hint: 'e.g. +91 9XXXXXXXXX',
            keyboardType: TextInputType.phone,
            textInputAction: TextInputAction.next,
            onSubmitted: (_) {
              if (i < _additionalPhoneFocusNodes.length - 1) {
                _additionalPhoneFocusNodes[i + 1].requestFocus();
              } else if (_isManualStateInput) {
                _stateFocusNode.requestFocus();
              } else if (_isManualCityInput) {
                _cityFocusNode.requestFocus();
              } else {
                _streetFocusNode.requestFocus();
              }
            },
            suffixIcon: _isEditing
                ? IconButton(
                    icon: const Icon(
                      Icons.remove_circle_outline,
                      color: AppColors.statusOverdueText,
                      size: 20,
                    ),
                    tooltip: 'Remove phone number',
                    onPressed: () {
                      setState(() {
                        final ctrl = _additionalPhoneControllers.removeAt(i);
                        final node = _additionalPhoneFocusNodes.removeAt(i);
                        ctrl.dispose();
                        node.dispose();
                      });
                    },
                  )
                : null,
          ),
        ],
        const SizedBox(height: 8),
        InkWell(
          onTap: _isEditing
              ? () {
                  final ctrl = TextEditingController();
                  ctrl.addListener(_onFieldChanged);
                  final node = FocusNode();
                  setState(() {
                    _additionalPhoneControllers.add(ctrl);
                    _additionalPhoneFocusNodes.add(node);
                  });
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    node.requestFocus();
                  });
                }
              : null,
          borderRadius: BorderRadius.circular(8),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 2),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.add_circle_outline,
                  size: 18,
                  color: _isEditing
                      ? AppColors.primaryBlue
                      : AppColors.textSecondary.withValues(alpha: 0.4),
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Add additional phone number',
                    style: AppTextStyles.cardSubtitle.copyWith(
                      color: _isEditing
                          ? AppColors.primaryBlue
                          : AppColors.textSecondary.withValues(alpha: 0.4),
                      fontWeight: FontWeight.w600,
                      fontSize: 13.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Business Type (Display / Selector Card)
        Text('Business type', style: AppTextStyles.cardTitle),
        const SizedBox(height: 7),
        _buildSelectableCard(
          title: typeName,
          subtitle: typeBadge,
          icon: typeIcon,
          onTap: _isEditing ? _showBusinessTypePicker : null,
          isEditing: _isEditing,
        ),
        const SizedBox(height: 16),

        // Business Category (Display / Selector Card)
        Text('Business category', style: AppTextStyles.cardTitle),
        const SizedBox(height: 7),
        _buildSelectableCard(
          title: _selectedCategory,
          subtitle: 'Category chosen in business setup',
          icon: Icons.category_outlined,
          onTap: _isEditing ? _showCategoryPicker : null,
          isEditing: _isEditing,
        ),
      ],
    );
  }

  Widget _buildSelectableCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required VoidCallback? onTap,
    required bool isEditing,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusLarge,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: isEditing
              ? AppColors.searchBarBg
              : AppColors.cardBorder.withValues(alpha: 0.15),
          borderRadius: AppDimensions.borderRadiusLarge,
          border: isEditing
              ? Border.all(
                  color: AppColors.primaryBlue.withValues(alpha: 0.3),
                  width: 1.2,
                )
              : Border.all(
                  color: AppColors.cardBorder.withValues(alpha: 0.4),
                  width: 1,
                ),
        ),
        child: Row(
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: AppColors.primaryBlueLight,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: AppColors.primaryBlue, size: 20),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.cardSubtitle.copyWith(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
            if (isEditing) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.primaryBlueLight,
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Change',
                      style: AppTextStyles.badgeText.copyWith(
                        fontSize: 11,
                        color: AppColors.primaryBlueDark,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 2),
                    const Icon(
                      Icons.arrow_drop_down,
                      size: 16,
                      color: AppColors.primaryBlueDark,
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildBusinessTypeOptionTile({
    required BusinessType type,
    required String title,
    required String badge,
    required String description,
    required IconData icon,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: AppDimensions.borderRadiusLarge,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? AppColors.primaryBlueLight
              : AppColors.searchBarBg,
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(
            color: isSelected ? AppColors.primaryBlue : AppColors.cardBorder,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.primaryBlue
                    : AppColors.cardBorder.withValues(alpha: 0.3),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : AppColors.textSecondary,
                size: 20,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: AppTextStyles.cardTitle.copyWith(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppColors.primaryBlueDark
                                : AppColors.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 6,
                          vertical: 2,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.primaryBlue.withValues(alpha: 0.12)
                              : AppColors.cardBorder.withValues(alpha: 0.3),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Text(
                          badge,
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? AppColors.primaryBlueDark
                                : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    description,
                    style: AppTextStyles.cardSubtitle.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected ? Icons.radio_button_checked : Icons.radio_button_off,
              color: isSelected ? AppColors.primaryBlue : AppColors.cardBorder,
              size: 20,
            ),
          ],
        ),
      ),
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
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildStateSelector(context)),
            const SizedBox(width: 12),
            Expanded(child: _buildCitySelector(context)),
          ],
        ),
        const SizedBox(height: 16),
        _field(
          'Street address',
          _streetController,
          focusNode: _streetFocusNode,
          hint: 'e.g. Shop #4, Market Road',
          textInputAction: TextInputAction.next,
          onSubmitted: (_) => _pinCodeFocusNode.requestFocus(),
        ),
        const SizedBox(height: 16),
        _field(
          'PIN / Postal code',
          _pinCodeController,
          focusNode: _pinCodeFocusNode,
          hint: 'e.g. 680121',
          textInputAction: TextInputAction.next,
          keyboardType: TextInputType.number,
          onSubmitted: (_) => _taxIdFocusNode.requestFocus(),
        ),
      ],
    );
  }

  void _showStatePicker(BuildContext context) {
    if (!_isEditing) return;
    final states = CountryRegionsCatalog.getStatesForCountry(
      _selectedCountryConfig.name,
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RegionPickerBottomSheet(
        title: 'Select ${_selectedCountryConfig.stateLabel}',
        searchHint:
            'Search ${_selectedCountryConfig.stateLabel.toLowerCase()}...',
        items: states
            .map(
              (s) => PickerItem(
                label: s.name,
                badge: s.gstCode != null ? 'GST: ${s.gstCode}' : null,
              ),
            )
            .toList(),
        selectedItem: _stateController.text,
        onSelected: (selectedLabel) {
          setState(() {
            _stateController.text = selectedLabel;
            final cities = CountryRegionsCatalog.getCitiesForState(
              _selectedCountryConfig.name,
              selectedLabel,
            );
            if (cities.isNotEmpty && !cities.contains(_cityController.text)) {
              _cityController.text = cities.first;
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
    if (!_isEditing) return;
    final cities = CountryRegionsCatalog.getCitiesForState(
      _selectedCountryConfig.name,
      _stateController.text,
    );
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RegionPickerBottomSheet(
        title: 'Select ${_selectedCountryConfig.cityLabel}',
        searchHint:
            'Search ${_selectedCountryConfig.cityLabel.toLowerCase()}...',
        items: cities.map((c) => PickerItem(label: c)).toList(),
        selectedItem: _cityController.text,
        onSelected: (selectedCity) {
          setState(() {
            _cityController.text = selectedCity;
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
                  style: AppTextStyles.cardTitle,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_isEditing)
                InkWell(
                  onTap: () => setState(() => _isManualStateInput = false),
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
          const SizedBox(height: 7),
          _field(
            '',
            _stateController,
            focusNode: _stateFocusNode,
            hint: 'Enter $label',
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _taxIdFocusNode.requestFocus(),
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
                style: AppTextStyles.cardTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (gstCode != null) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 1),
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
        const SizedBox(height: 7),
        InkWell(
          onTap: _isEditing ? () => _showStatePicker(context) : null,
          borderRadius: AppDimensions.borderRadiusLarge,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: _isEditing
                  ? AppColors.searchBarBg
                  : AppColors.cardBorder.withValues(alpha: 0.15),
              borderRadius: AppDimensions.borderRadiusLarge,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    stateVal.isNotEmpty ? stateVal : 'Select $label',
                    style: AppTextStyles.cardSubtitle.copyWith(
                      fontSize: 15,
                      fontWeight: stateVal.isNotEmpty
                          ? FontWeight.w500
                          : FontWeight.w400,
                      color: _isEditing
                          ? (stateVal.isNotEmpty
                                ? AppColors.textPrimary
                                : const Color(0xFF94A3B8))
                          : AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_isEditing) ...[
                  InkWell(
                    onTap: () => setState(() => _isManualStateInput = true),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        Icons.edit_note,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                ],
                Icon(
                  Icons.keyboard_arrow_down,
                  color: _isEditing
                      ? const Color(0xFF0F3E99)
                      : const Color(0xFF94A3B8),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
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
                  style: AppTextStyles.cardTitle,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (_isEditing)
                InkWell(
                  onTap: () => setState(() => _isManualCityInput = false),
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
          const SizedBox(height: 7),
          _field(
            '',
            _cityController,
            focusNode: _cityFocusNode,
            hint: 'Enter $label',
            textInputAction: TextInputAction.next,
            onSubmitted: (_) => _stateFocusNode.requestFocus(),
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
                style: AppTextStyles.cardTitle,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        const SizedBox(height: 7),
        InkWell(
          onTap: _isEditing ? () => _showCityPicker(context) : null,
          borderRadius: AppDimensions.borderRadiusLarge,
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: _isEditing
                  ? AppColors.searchBarBg
                  : AppColors.cardBorder.withValues(alpha: 0.15),
              borderRadius: AppDimensions.borderRadiusLarge,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    cityVal.isNotEmpty ? cityVal : 'Select $label',
                    style: AppTextStyles.cardSubtitle.copyWith(
                      fontSize: 15,
                      fontWeight: cityVal.isNotEmpty
                          ? FontWeight.w500
                          : FontWeight.w400,
                      color: _isEditing
                          ? (cityVal.isNotEmpty
                                ? AppColors.textPrimary
                                : const Color(0xFF94A3B8))
                          : AppColors.textSecondary,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                if (_isEditing) ...[
                  InkWell(
                    onTap: () => setState(() => _isManualCityInput = true),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 4),
                      child: Icon(
                        Icons.edit_note,
                        color: Color(0xFF64748B),
                        size: 20,
                      ),
                    ),
                  ),
                  const SizedBox(width: 2),
                ],
                Icon(
                  Icons.keyboard_arrow_down,
                  color: _isEditing
                      ? const Color(0xFF0F3E99)
                      : const Color(0xFF94A3B8),
                  size: 20,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCountrySelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
      decoration: BoxDecoration(
        color: _isEditing
            ? AppColors.searchBarBg
            : AppColors.cardBorder.withValues(alpha: 0.15),
        borderRadius: AppDimensions.borderRadiusLarge,
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<CountryTaxConfig>(
          value: _selectedCountryConfig,
          isExpanded: true,
          disabledHint: Row(
            children: [
              Text(
                _selectedCountryConfig.flag,
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _selectedCountryConfig.name,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1E293B),
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              _countryBadge(_selectedCountryConfig),
            ],
          ),
          icon: Icon(
            Icons.arrow_drop_down,
            color: _isEditing
                ? const Color(0xFF0F3E99)
                : AppColors.textSecondary,
          ),
          onChanged: _isEditing
              ? (CountryTaxConfig? newCountry) {
                  if (newCountry != null) {
                    _onCountryChanged(newCountry);
                  }
                }
              : null,
          items: CountryTaxConfig.supportedCountries.map((
            CountryTaxConfig country,
          ) {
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
          const Icon(Icons.policy_outlined, size: 16, color: Color(0xFF0F3E99)),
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
          focusNode: _taxIdFocusNode,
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
          backgroundColor: _isEditing
              ? AppColors.background
              : AppColors.cardBorder.withValues(alpha: 0.1),
          labelStyle: TextStyle(
            fontSize: 13,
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
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        );
      }).toList(),
    );
  }

  Widget _field(
    String label,
    TextEditingController controller, {
    FocusNode? focusNode,
    String? hint,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    Widget? suffixIcon,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppTextStyles.cardTitle),
        const SizedBox(height: 7),
        TextField(
          controller: controller,
          focusNode: focusNode,
          readOnly: !_isEditing,
          canRequestFocus: _isEditing,
          mouseCursor: _isEditing ? null : SystemMouseCursors.basic,
          keyboardType: keyboardType,
          textInputAction: textInputAction ?? TextInputAction.next,
          onSubmitted: onSubmitted ?? (_) => FocusScope.of(context).nextFocus(),
          decoration: InputDecoration(
            hintText: hint,
            hintStyle: const TextStyle(fontSize: 14, color: Color(0xFF94A3B8)),
            filled: true,
            fillColor: _isEditing
                ? AppColors.searchBarBg
                : AppColors.cardBorder.withValues(alpha: 0.15),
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
            suffixIcon: suffixIcon,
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
    return ResponsiveBottomBar(
      child: SizedBox(
        height: 56,
        width: double.infinity,
        child: !_isEditing
            ? ElevatedButton.icon(
                onPressed: () {
                  setState(() => _isEditing = true);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _businessNameFocusNode.requestFocus();
                  });
                },
                icon: const Icon(Icons.edit, size: 18, color: Colors.white),
                label: Text(
                  'Edit Details',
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
                        side: const BorderSide(
                          color: AppColors.cardBorder,
                          width: 1.5,
                        ),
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
                        disabledBackgroundColor: AppColors.cardBorder
                            .withValues(alpha: 0.5),
                        disabledForegroundColor: AppColors.textSecondary
                            .withValues(alpha: 0.6),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: AppDimensions.borderRadiusLarge,
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      child: Text(
                        'Save Changes',
                        style: AppTextStyles.actionButtonText.copyWith(
                          fontSize: 16,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }

  Widget _buildInvoicePreferencesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Invoice display preferences',
          style: AppTextStyles.sectionHeaderTitle.copyWith(fontSize: 17),
        ),
        const SizedBox(height: 6),
        Text(
          'Choose which details to display on customer invoices and receipts',
          style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
        ),
        const SizedBox(height: 14),
        _buildSwitchTile(
          title: 'Print address on invoices',
          subtitle: 'Include store physical address on printed bills',
          value: _printAddressOnInvoices,
          onChanged: _isEditing
              ? (val) => setState(() => _printAddressOnInvoices = val)
              : null,
        ),
        const SizedBox(height: 10),
        _buildSwitchTile(
          title: 'Print phone number on invoices',
          subtitle: 'Include store mobile / phone on printed bills',
          value: _printPhoneOnInvoices,
          onChanged: _isEditing
              ? (val) => setState(() => _printPhoneOnInvoices = val)
              : null,
        ),
        const SizedBox(height: 10),
        _buildSwitchTile(
          title: 'Print email on invoices',
          subtitle: 'Include company email on printed bills',
          value: _printEmailOnInvoices,
          onChanged: _isEditing
              ? (val) => setState(() => _printEmailOnInvoices = val)
              : null,
        ),
      ],
    );
  }

  Widget _buildSwitchTile({
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool>? onChanged,
  }) {
    return InkWell(
      onTap: _isEditing && onChanged != null ? () => onChanged(!value) : null,
      borderRadius: AppDimensions.borderRadiusLarge,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: _isEditing
              ? AppColors.searchBarBg
              : AppColors.cardBorder.withValues(alpha: 0.15),
          borderRadius: AppDimensions.borderRadiusLarge,
          border: Border.all(
            color: AppColors.cardBorder.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: AppTextStyles.cardTitle.copyWith(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: _isEditing
                          ? AppColors.textPrimary
                          : AppColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: AppTextStyles.cardSubtitle.copyWith(
                      fontSize: 12,
                      color: _isEditing
                          ? AppColors.textSecondary
                          : AppColors.textSecondary.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            Switch.adaptive(
              value: value,
              activeTrackColor: _isEditing
                  ? AppColors.primaryBlue
                  : AppColors.primaryBlue.withValues(alpha: 0.35),
              inactiveTrackColor: _isEditing
                  ? null
                  : AppColors.cardBorder.withValues(alpha: 0.3),
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }
}
