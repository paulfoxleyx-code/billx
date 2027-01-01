import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/config/feature_flags.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../domain/entities/user_profile.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../widgets/inventory_capabilities_preview_card.dart';
import 'business_tax_location_page.dart';

/// Screen displaying the Business Setup view (Screen 20)
/// with personalized Billing Type (Thermal, Invoice, Both) and
/// Business Nature (Vendor, Services, Both + Curated Categories).
/// Built with Clean Architecture, BLoC state management, and full tablet support.
class BusinessSetupPage extends StatefulWidget {
  final String initialBusinessName;
  final String initialOwnerName;
  final String initialBusinessCategory;
  final String initialState;
  final String initialCity;
  final String initialGstRegistration;
  final String initialGstin;
  final BillingType initialBillingType;
  final BusinessType initialBusinessType;
  final VoidCallback? onSaveAndContinue;
  final String? continueButtonText;
  final WidgetBuilder? nextScreenBuilder;

  const BusinessSetupPage({
    super.key,
    this.initialBusinessName = '',
    this.initialOwnerName = '',
    this.initialBusinessCategory = '',
    this.initialState = '',
    this.initialCity = '',
    this.initialGstRegistration = 'Registered',
    this.initialGstin = '',
    this.initialBillingType = BillingType.both,
    this.initialBusinessType = BusinessType.vendor,
    this.showAllStepsInline = false,
    this.showBackButton = true,
    this.onSaveAndContinue,
    this.continueButtonText,
    this.nextScreenBuilder,
  });

  final bool showAllStepsInline;
  final bool showBackButton;

  @override
  State<BusinessSetupPage> createState() => _BusinessSetupPageState();
}

class _BusinessSetupPageState extends State<BusinessSetupPage> {
  late final TextEditingController _businessNameController;
  late final TextEditingController _ownerNameController;
  late final TextEditingController _categoryController;
  late final TextEditingController _customCategoryController;
  late final TextEditingController _stateController;
  late final TextEditingController _cityController;
  late final TextEditingController _gstRegistrationController;
  late final TextEditingController _gstinController;

  late final FocusNode _businessNameFocusNode;
  late final FocusNode _ownerNameFocusNode;
  DateTime? _lastSaveTime;
  String? _businessNameError;
  String? _ownerNameError;

  late BillingType _selectedBillingType;
  late BusinessType _selectedBusinessType;
  late String _selectedCategory;
  bool _isCustomCategory = false;
  late InventoryCapabilities _selectedCapabilities;
  bool _capabilitiesCustomized = false;

  // Curated categories for Vendor / Retail / Wholesale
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

  // Curated categories for Services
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
    _businessNameFocusNode = FocusNode();
    _ownerNameFocusNode = FocusNode();
    _businessNameController = TextEditingController(
      text: widget.initialBusinessName,
    );
    _ownerNameController = TextEditingController(text: widget.initialOwnerName);
    _categoryController = TextEditingController(
      text: widget.initialBusinessCategory,
    );
    _customCategoryController = TextEditingController();
    _stateController = TextEditingController(text: widget.initialState);
    _cityController = TextEditingController(text: widget.initialCity);
    _gstRegistrationController = TextEditingController(
      text: widget.initialGstRegistration,
    );
    _gstinController = TextEditingController(text: widget.initialGstin);

    _selectedBillingType = widget.initialBillingType;
    _selectedBusinessType = widget.initialBusinessType;
    _selectedCategory = widget.initialBusinessCategory;

    // Retrieve chosen category and preferences from AccountBloc (from Step 1)
    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        final prefs = accountState.preferences;
        if (prefs.businessCategory.isNotEmpty &&
            (widget.initialBusinessCategory.isEmpty ||
                widget.initialBusinessCategory == 'Grocery & Supermarket')) {
          _selectedCategory = prefs.businessCategory;
          _categoryController.text = prefs.businessCategory;
        }
        if (widget.initialBusinessType == BusinessType.vendor) {
          _selectedBusinessType = prefs.businessType;
        }
        if (widget.initialBillingType == BillingType.both) {
          _selectedBillingType = prefs.billingType;
        }
      }
    } catch (_) {}

    final isKnownCategory =
        _vendorCategories.contains(_selectedCategory) ||
        _serviceCategories.contains(_selectedCategory) ||
        _selectedCategory == 'Stationery & office supplies';
    if (!isKnownCategory && _selectedCategory.isNotEmpty) {
      _isCustomCategory = true;
      _customCategoryController.text = _selectedCategory;
    }
    _selectedCapabilities = _resolveInitialCapabilities();
  }

  String get _effectiveCategoryForCaps => _isCustomCategory
      ? (_customCategoryController.text.trim().isNotEmpty
          ? _customCategoryController.text.trim()
          : 'Other')
      : (_selectedCategory.isNotEmpty
          ? _selectedCategory
          : _categoryController.text.trim());

  InventoryCapabilities _resolveInitialCapabilities() {
    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        final prefs = accountState.preferences;
        if (prefs.businessType == _selectedBusinessType &&
            prefs.businessCategory == _effectiveCategoryForCaps &&
            prefs.inventoryCapabilitiesCustomized &&
            prefs.inventoryCapabilities != null) {
          _capabilitiesCustomized = true;
          return prefs.inventoryCapabilities!;
        }
      }
    } catch (_) {}
    _capabilitiesCustomized = false;
    return InventoryCapabilities.minimalFor(
      businessType: _selectedBusinessType,
      category: _effectiveCategoryForCaps,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    try {
      final accountState = context.read<AccountBloc>().state;
      if (accountState is AccountLoadedState) {
        final prefs = accountState.preferences;
        if (prefs.businessCategory.isNotEmpty &&
            (widget.initialBusinessCategory.isEmpty ||
                widget.initialBusinessCategory == 'Grocery & Supermarket' ||
                _selectedCategory.isEmpty ||
                _selectedCategory == 'Grocery & Supermarket')) {
          setState(() {
            _selectedCategory = prefs.businessCategory;
            _categoryController.text = prefs.businessCategory;
            _selectedBusinessType = prefs.businessType;
            _selectedBillingType = prefs.billingType;
            if (!_capabilitiesCustomized) {
              if (prefs.inventoryCapabilitiesCustomized &&
                  prefs.inventoryCapabilities != null) {
                _selectedCapabilities = prefs.inventoryCapabilities!;
                _capabilitiesCustomized = true;
              } else {
                _selectedCapabilities = InventoryCapabilities.minimalFor(
                  businessType: _selectedBusinessType,
                  category: _effectiveCategoryForCaps,
                );
              }
            }
          });
        }
      }
    } catch (_) {}
  }

  @override
  void dispose() {
    _businessNameFocusNode.dispose();
    _ownerNameFocusNode.dispose();
    _businessNameController.dispose();
    _ownerNameController.dispose();
    _categoryController.dispose();
    _customCategoryController.dispose();
    _stateController.dispose();
    _cityController.dispose();
    _gstRegistrationController.dispose();
    _gstinController.dispose();
    super.dispose();
  }

  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
      _categoryController.text = category;
      _isCustomCategory = category == 'Other';
      _capabilitiesCustomized = false;
      _selectedCapabilities = InventoryCapabilities.minimalFor(
        businessType: _selectedBusinessType,
        category: _effectiveCategoryForCaps,
      );
    });
  }

  void _onSave() {
    final businessName = _businessNameController.text.trim();
    final ownerName = _ownerNameController.text.trim();

    String? bError;
    String? oError;

    if (businessName.isEmpty) {
      bError = 'Business name is required';
    }
    if (ownerName.isEmpty) {
      oError = 'Owner name is required';
    }

    if (bError != null || oError != null) {
      setState(() {
        _businessNameError = bError;
        _ownerNameError = oError;
      });

      if (bError != null) {
        _businessNameFocusNode.requestFocus();
      } else {
        _ownerNameFocusNode.requestFocus();
      }
      return;
    }

    if (_businessNameError != null || _ownerNameError != null) {
      setState(() {
        _businessNameError = null;
        _ownerNameError = null;
      });
    }

    final now = DateTime.now();
    if (_lastSaveTime != null &&
        now.difference(_lastSaveTime!) < const Duration(milliseconds: 500)) {
      return;
    }
    _lastSaveTime = now;

    final finalCategory = _isCustomCategory
        ? (_customCategoryController.text.trim().isNotEmpty
            ? _customCategoryController.text.trim()
            : 'Custom Business')
        : (_selectedCategory.isNotEmpty
            ? _selectedCategory
            : (_categoryController.text.trim().isNotEmpty
                ? _categoryController.text.trim()
                : 'Grocery & Supermarket'));

    OnboardingPreferences currentPrefs = const OnboardingPreferences();
    try {
      final state = context.read<AccountBloc>().state;
      if (state is AccountLoadedState) {
        currentPrefs = state.preferences;
      }
    } catch (_) {}

    final preferences = currentPrefs.copyWith(
      billingType: _selectedBillingType,
      businessType: _selectedBusinessType,
      businessCategory: finalCategory,
      isCustomCategory: _isCustomCategory,
      inventoryCapabilities: _selectedCapabilities,
      inventoryCapabilitiesCustomized: _capabilitiesCustomized,
    );

    // Persist via BLoC Clean Architecture
    try {
      final accountBloc = context.read<AccountBloc>();
      accountBloc.add(SavePreferencesEvent(preferences));

      final ownerName = _ownerNameController.text.trim();
      final storeName = _businessNameController.text.trim();
      final state = accountBloc.state;
      if (state is AccountLoadedState) {
        final updatedProfile = state.profile.copyWith(
          storeName: storeName,
          name: ownerName,
          initials: UserProfile.computeInitials(ownerName),
          email: state.profile.email,
          upiId: state.profile.upiId,
          domain: state.profile.domain,
        );
        accountBloc.add(UpdateProfileEvent(updatedProfile));
      } else {
        InjectionContainer.getUserProfileUseCase().then((profile) {
          accountBloc.add(
            UpdateProfileEvent(
              profile.copyWith(
                storeName: storeName,
                name: ownerName,
                initials: UserProfile.computeInitials(ownerName),
              ),
            ),
          );
        });
      }
    } catch (_) {
      // In standalone widget tests where AccountBloc may not be in tree
    }

    try {
      InjectionContainer.preferencesLocalDataSource
          .setOnboardingStep(OnboardingStep.locationTax);
    } catch (_) {}

    if (widget.nextScreenBuilder != null) {
      Navigator.of(context).push(
        MaterialPageRoute(builder: widget.nextScreenBuilder!),
      );
    } else if (widget.onSaveAndContinue != null) {
      widget.onSaveAndContinue!();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => BusinessTaxLocationPage(
            businessName: _businessNameController.text.trim(),
            ownerName: _ownerNameController.text.trim(),
            businessCategory: finalCategory,
            initialCountry: preferences.country,
            initialState: widget.initialState,
            initialCity: widget.initialCity,
            initialTaxRegistration: widget.initialGstRegistration,
            initialTaxId: widget.initialGstin,
            selectedBillingType: _selectedBillingType,
            selectedBusinessType: _selectedBusinessType,
            isCustomCategory: _isCustomCategory,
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

        if (widget.showAllStepsInline) ...[
          // Step 1: Billing Type Selection
          _buildBillingTypeSection(),
          const SizedBox(height: 24),

          // Step 2: Business Type & Category
          _buildBusinessTypeSection(),
          const SizedBox(height: 24),
        ] else ...[
          _buildPreferencesSummaryCard(context),
          const SizedBox(height: 20),
        ],

        // Step 3: Shop & Registration Details
        _buildShopDetailsSection(),
        const SizedBox(height: 20),
      ],
    );
  }

  Widget _buildPreferencesSummaryCard(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF0F5FF),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFF0F3E99).withValues(alpha: 0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.check_circle_outline,
                color: Color(0xFF0F3E99),
                size: 18,
              ),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Configured Onboarding Setup',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F3E99),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: _buildSummaryBadge(
                  label: 'Business Model',
                  value: _selectedBusinessType.displayName.split(' / ').first,
                  icon: Icons.storefront,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildSummaryBadge(
                  label: 'Billing & Print',
                  value: _selectedBillingType.displayName.split(' (').first,
                  icon: Icons.print,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryBadge({
    required String label,
    required String value,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 16, color: const Color(0xFF0F3E99)),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 10.5,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w500,
                  ),
                ),
                Text(
                  value,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF1E293B),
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

  Widget _buildHeader(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.showBackButton) ...[
          IconButton(
            icon: const Icon(Icons.chevron_left, size: 28),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 32, minHeight: 32),
            onPressed: () => Navigator.of(context).maybePop(),
            tooltip: 'Back',
          ),
          const SizedBox(width: 8),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Business Setup',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 26,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                'Let us set up your shop',
                style: AppTextStyles.greetingSubtitle.copyWith(fontSize: 14),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Step 1: Billing Type Selector ──────────────────────────────────────────
  Widget _buildBillingTypeSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFE2EBF8),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'STEP 1',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F3E99),
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'How will you bill your customers?',
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        _buildBillingTypeCard(
          type: BillingType.invoice,
          icon: Icons.picture_as_pdf_outlined,
          title: 'Standard Invoice (A4 / PDF / Eco)',
          subtitle: 'Formal tax invoices, GST billing, and WhatsApp/Email PDF sharing',
        ),
        const SizedBox(height: 10),
        _buildBillingTypeCard(
          type: BillingType.thermal,
          icon: Icons.receipt_long_outlined,
          title: 'Thermal Printing (POS Receipts)',
          subtitle: FeatureFlags.enableUsbPrinting
              ? 'Instant 58mm / 80mm counter receipts via Bluetooth / USB POS printers'
              : 'Instant 58mm / 80mm counter receipts via Bluetooth POS printers',
        ),
        const SizedBox(height: 10),
        _buildBillingTypeCard(
          type: BillingType.both,
          icon: Icons.splitscreen_outlined,
          title: 'Both (Hybrid - Invoice & Thermal)',
          subtitle: 'Recommended: Switch seamlessly between thermal receipts and formal GST invoices',
          isRecommended: true,
        ),
      ],
    );
  }

  Widget _buildBillingTypeCard({
    required BillingType type,
    required IconData icon,
    required String title,
    required String subtitle,
    bool isRecommended = false,
  }) {
    final isSelected = _selectedBillingType == type;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedBillingType = type;
        });
      },
      borderRadius: BorderRadius.circular(12),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFFF0F5FF)
              : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFFE2E8F0),
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: isSelected
                    ? const Color(0xFF0F3E99).withValues(alpha: 0.12)
                    : const Color(0xFFF8FAFC),
                shape: BoxShape.circle,
              ),
              child: Icon(
                icon,
                size: 20,
                color: isSelected
                    ? const Color(0xFF0F3E99)
                    : AppColors.textSecondary,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.w600,
                            color: isSelected
                                ? const Color(0xFF0F3E99)
                                : AppColors.textPrimary,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if (isRecommended) ...[
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFDCFCE7),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: const Text(
                            'RECOMMENDED',
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF15803D),
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                      height: 1.3,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Icon(
              isSelected ? Icons.check_circle : Icons.radio_button_unchecked,
              size: 20,
              color: isSelected
                  ? const Color(0xFF0F3E99)
                  : const Color(0xFFCBD5E1),
            ),
          ],
        ),
      ),
    );
  }

  // ── Step 2: Business Type & Category ───────────────────────────────────────
  Widget _buildBusinessTypeSection() {
    final categories = _selectedBusinessType == BusinessType.services
        ? _serviceCategories
        : _vendorCategories;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFE2EBF8),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'STEP 2',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F3E99),
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'What type of business do you run?',
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),

        // Business Nature Segment Selector
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            children: [
              _buildNatureTab(BusinessType.vendor, 'Vendor / Retail'),
              _buildNatureTab(BusinessType.services, 'Services'),
            ],
          ),
        ),
        const SizedBox(height: 14),

        Text(
          'Select your primary category:',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
          ),
        ),
        const SizedBox(height: 8),

        // Category Chips
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: categories.map((cat) {
            final isSelected =
                _selectedCategory == cat || _categoryController.text == cat;

            return FilterChip(
              label: Text(cat),
              selected: isSelected,
              onSelected: (_) => _onCategorySelected(cat),
              backgroundColor: Colors.white,
              selectedColor: const Color(0xFFE2EBF8),
              checkmarkColor: const Color(0xFF0F3E99),
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected
                    ? const Color(0xFF0F3E99)
                    : AppColors.textPrimary,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
                side: BorderSide(
                  color: isSelected
                      ? const Color(0xFF0F3E99)
                      : const Color(0xFFE2E8F0),
                ),
              ),
            );
          }).toList(),
        ),
        if (_isCustomCategory) ...[
          const SizedBox(height: 12),
          Container(
            decoration: BoxDecoration(
              color: const Color(0xFFF8FAFC),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: const Color(0xFF0F3E99), width: 1.2),
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
            child: Row(
              children: [
                const Icon(Icons.edit_note, color: Color(0xFF0F3E99), size: 20),
                const SizedBox(width: 8),
                Expanded(
                  child: TextField(
                    controller: _customCategoryController,
                    textCapitalization: TextCapitalization.words,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F3E99),
                    ),
                    decoration: InputDecoration(
                      border: InputBorder.none,
                      hintText: _selectedBusinessType == BusinessType.services
                          ? 'Enter custom service category'
                          : 'Enter custom business category',
                      hintStyle: const TextStyle(
                        fontSize: 12,
                        color: Color(0xFF94A3B8),
                      ),
                      contentPadding: const EdgeInsets.symmetric(vertical: 10),
                      isDense: true,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        InventoryCapabilitiesPreviewCard(
          businessType: _selectedBusinessType,
          category: _effectiveCategoryForCaps,
          capabilities: _selectedCapabilities,
          onChanged: (next) {
            setState(() {
              _selectedCapabilities = next;
              _capabilitiesCustomized = true;
            });
          },
        ),
      ],
    );
  }

  Widget _buildNatureTab(BusinessType type, String label) {
    final isSelected = _selectedBusinessType == type;

    return Expanded(
      child: GestureDetector(
        onTap: () {
          setState(() {
            _selectedBusinessType = type;
            if (type == BusinessType.services) {
              _onCategorySelected(_serviceCategories.first);
            } else {
              _onCategorySelected(_vendorCategories.first);
            }
          });
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: isSelected ? Colors.white : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            boxShadow: isSelected
                ? [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 4,
                      offset: const Offset(0, 1),
                    ),
                  ]
                : null,
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
              color: isSelected
                  ? const Color(0xFF0F3E99)
                  : AppColors.textSecondary,
            ),
          ),
        ),
      ),
    );
  }

  // ── Step 3: Shop Details ───────────────────────────────────────────────────
  Widget _buildShopDetailsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: const Color(0xFFE2EBF8),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'STEP 3',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF0F3E99),
                  letterSpacing: 0.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Business Information',
                style: AppTextStyles.cardTitle.copyWith(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildFieldItem(
          label: 'Business name',
          controller: _businessNameController,
          focusNode: _businessNameFocusNode,
          hint: 'Enter business / store name',
          isRequired: true,
          errorText: _businessNameError,
          onChanged: (val) {
            if (_businessNameError != null && val.trim().isNotEmpty) {
              setState(() {
                _businessNameError = null;
              });
            }
          },
          textInputAction: TextInputAction.next,
          onEditingComplete: () {
            if (_businessNameController.text.trim().isEmpty) {
              setState(() {
                _businessNameError = 'Business name is required';
              });
              _businessNameFocusNode.requestFocus();
              return;
            }
            _ownerNameFocusNode.requestFocus();
            if (_ownerNameController.text.isNotEmpty) {
              _ownerNameController.selection = TextSelection(
                baseOffset: 0,
                extentOffset: _ownerNameController.text.length,
              );
            }
          },
          onSubmitted: (_) {
            if (_businessNameController.text.trim().isEmpty) {
              setState(() {
                _businessNameError = 'Business name is required';
              });
              _businessNameFocusNode.requestFocus();
              return;
            }
            _ownerNameFocusNode.requestFocus();
            if (_ownerNameController.text.isNotEmpty) {
              _ownerNameController.selection = TextSelection(
                baseOffset: 0,
                extentOffset: _ownerNameController.text.length,
              );
            }
          },
        ),
        const SizedBox(height: 14),
        _buildFieldItem(
          label: 'Owner name',
          controller: _ownerNameController,
          focusNode: _ownerNameFocusNode,
          hint: 'Enter owner name',
          isRequired: true,
          errorText: _ownerNameError,
          onChanged: (val) {
            if (_ownerNameError != null && val.trim().isNotEmpty) {
              setState(() {
                _ownerNameError = null;
              });
            }
          },
          textInputAction: TextInputAction.done,
          onEditingComplete: () {
            _ownerNameFocusNode.unfocus();
            _onSave();
          },
          onSubmitted: (_) {
            _ownerNameFocusNode.unfocus();
            _onSave();
          },
        ),
        const SizedBox(height: 14),
        _buildCategoryDisplayItem(),
      ],
    );
  }

  String _getCategoryEmoji(String category) {
    switch (category) {
      case 'Mobile, Electronics & Computers':
        return '📱';
      case 'Clothing, Apparel & Footwear':
        return '👕';
      case 'Hardware, Electrical & Sanitary':
        return '🔧';
      case 'Pharmacy & Medical Store':
        return '💊';
      case 'Cosmetics & Beauty Store':
        return '💄';
      case 'Cafe, Coffee & Snacks':
      case 'Restaurant, Bakery & Cafe':
        return '☕';
      case 'Wholesale Distributor & FMCG':
        return '📦';
      case 'Books & Stationery Store':
      case 'Stationery & office supplies':
        return '📚';
      case 'Grocery & Supermarket':
        return '🌾';
      case 'Salon, Spa & Personal Care':
      case 'Salon & Spa Services':
        return '✂️';
      case 'Repair & Maintenance (Auto/Home)':
        return '🛠️';
      case 'IT, Creative, Freelance & Web':
        return '💻';
      case 'Accounting, Legal & Consulting':
        return '💼';
      case 'Education, Tuition & Coaching':
        return '🎓';
      case 'Healthcare, Clinic & Diagnostics':
        return '🏥';
      case 'Logistics, Transport & Delivery':
        return '🚚';
      case 'Cleaning & Facility Services':
        return '🧹';
      default:
        return _selectedBusinessType == BusinessType.services ? '💼' : '🏬';
    }
  }

  Widget _buildCategoryDisplayItem() {
    final emoji = _getCategoryEmoji(_selectedCategory);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Business category',
          style: AppTextStyles.cardTitle.copyWith(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 6),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 12,
          ),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            children: [
              Text(
                emoji,
                style: const TextStyle(fontSize: 18),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  _selectedCategory.isNotEmpty
                      ? _selectedCategory
                      : 'Grocery & Supermarket',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: const Color(0xFF1E293B),
                  ),
                ),
              ),
              const Icon(
                Icons.lock_outline,
                size: 16,
                color: Color(0xFF94A3B8),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFieldItem({
    required String label,
    required TextEditingController controller,
    String? hint,
    FocusNode? focusNode,
    bool isRequired = false,
    String? errorText,
    ValueChanged<String>? onChanged,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
    VoidCallback? onEditingComplete,
  }) {
    final hasError = errorText != null && errorText.isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              label,
              style: AppTextStyles.cardTitle.copyWith(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: AppColors.textPrimary,
              ),
            ),
            if (isRequired) ...[
              const SizedBox(width: 4),
              const Text(
                '*',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFFDC2626),
                ),
              ),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: hasError ? const Color(0xFFFEF2F2) : const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(10),
            border: hasError
                ? Border.all(color: const Color(0xFFEF4444), width: 1.2)
                : null,
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            textInputAction: textInputAction ?? TextInputAction.next,
            onChanged: onChanged,
            onEditingComplete: onEditingComplete,
            onSubmitted: onSubmitted,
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
        if (hasError) ...[
          const SizedBox(height: 5),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                const Icon(
                  Icons.error_outline,
                  size: 13,
                  color: Color(0xFFDC2626),
                ),
                const SizedBox(width: 4),
                Text(
                  errorText,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFFDC2626),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final buttonText = widget.continueButtonText ?? 'Continue to Location & Tax';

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
          maxWidth: context.isDesktop ? 860 : 720,
          child: SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _onSave,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      buttonText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        fontSize: 15,
                        letterSpacing: 0.2,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward, size: 18, color: Colors.white),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
