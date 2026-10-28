import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
import 'select_printing_mode_page.dart';

/// Dedicated Onboarding Screen (Step 1 of 3): Business Type & Category
/// Asks merchant whether they run a Vendor/Retail store, Services, or Both,
/// and lets them pick their specific business category.
class SelectBusinessTypePage extends StatefulWidget {
  final BusinessType? initialBusinessType;
  final String? initialCategory;
  final VoidCallback? onContinue;

  const SelectBusinessTypePage({
    super.key,
    this.initialBusinessType,
    this.initialCategory,
    this.onContinue,
  });

  @override
  State<SelectBusinessTypePage> createState() => _SelectBusinessTypePageState();
}

class _SelectBusinessTypePageState extends State<SelectBusinessTypePage> {
  late BusinessType _selectedBusinessType;
  late String _selectedCategory;
  final FocusNode _keyboardFocusNode = FocusNode();
  DateTime? _lastContinueTime;

  // Curated categories for Vendor / Retail / Wholesale
  static const List<String> _vendorCategories = [
    'Grocery & Supermarket',
    'Mobile, Electronics & Computers',
    'Clothing, Apparel & Footwear',
    'Hardware, Electrical & Sanitary',
    'Pharmacy & Medical Store',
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
    _selectedBusinessType = (widget.initialBusinessType == BusinessType.services)
        ? BusinessType.services
        : BusinessType.vendor;
    _selectedCategory = widget.initialCategory ?? 'Grocery & Supermarket';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    super.dispose();
  }

  List<String> get _currentCategoryList {
    return _selectedBusinessType == BusinessType.services
        ? _serviceCategories
        : _vendorCategories;
  }

  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
    });
  }

  void _onContinuePressed() {
    final now = DateTime.now();
    if (_lastContinueTime != null &&
        now.difference(_lastContinueTime!) < const Duration(milliseconds: 500)) {
      return;
    }
    _lastContinueTime = now;

    // Save to BLoC state
    try {
      final accountBloc = context.read<AccountBloc>();
      final currentState = accountBloc.state;
      OnboardingPreferences currentPrefs = const OnboardingPreferences();
      if (currentState is AccountLoadedState) {
        currentPrefs = currentState.preferences;
      }

      final updatedPrefs = currentPrefs.copyWith(
        businessType: _selectedBusinessType,
        businessCategory: _selectedCategory,
        isCustomCategory: _selectedCategory == 'Other',
      );

      accountBloc.add(SavePreferencesEvent(updatedPrefs));
    } catch (_) {
      // In standalone tests where AccountBloc may not be in tree
    }

    if (widget.onContinue != null) {
      widget.onContinue!();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SelectPrintingModePage(
            businessType: _selectedBusinessType,
            businessCategory: _selectedCategory,
            isCustomCategory: _selectedCategory == 'Other',
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.enter): _onContinuePressed,
        const SingleActivator(LogicalKeyboardKey.numpadEnter): _onContinuePressed,
      },
      child: Focus(
        focusNode: _keyboardFocusNode,
        autofocus: true,
        child: Scaffold(
          backgroundColor: AppColors.background,
          body: SafeArea(
            child: ResponsiveLayout(
              mobile: (context) => _buildMobileView(context),
              tablet: (context) => _buildTabletView(context),
              desktop: (context) => _buildDesktopView(context),
            ),
          ),
          bottomNavigationBar: _buildBottomBar(context),
        ),
      ),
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
        const SizedBox(height: 24),
        _buildBusinessTypeSelector(),
        const SizedBox(height: 24),
        _buildCategoriesSection(),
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
                  'STEP 1 OF 3 • BUSINESS MODEL',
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
                'What type of business do you run?',
                style: AppTextStyles.storeTitle.copyWith(
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Select your business model so we can customize your categories and catalog.',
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

  Widget _buildBusinessTypeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Choose business model',
          style: AppTextStyles.sectionHeaderTitle.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: 12),
        _buildTypeCard(
          type: BusinessType.vendor,
          title: 'Vendor / Retail / Wholesale',
          subtitle: 'Shops selling physical inventory, items, retail or wholesale goods',
          badgeText: 'Products & Inventory',
          icon: Icons.storefront_outlined,
        ),
        const SizedBox(height: 12),
        _buildTypeCard(
          type: BusinessType.services,
          title: 'Services',
          subtitle: 'Professionals, repair, agencies, salons, or service providers',
          badgeText: 'Billed Services',
          icon: Icons.build_circle_outlined,
        ),
      ],
    );
  }

  Widget _buildTypeCard({
    required BusinessType type,
    required String title,
    required String subtitle,
    required String badgeText,
    required IconData icon,
  }) {
    final isSelected = _selectedBusinessType == type;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedBusinessType = type;
          // Set first category if current isn't in new list
          final list = _currentCategoryList;
          if (!list.contains(_selectedCategory)) {
            _selectedCategory = list.first;
          }
        });
      },
      borderRadius: BorderRadius.circular(16),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFF0F5FF) : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFFE2E8F0),
            width: isSelected ? 2.0 : 1.0,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: const Color(0xFF0F3E99).withValues(alpha: 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : [],
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFFF1F5F9),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                icon,
                color: isSelected ? Colors.white : const Color(0xFF475569),
                size: 24,
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF1E293B),
                    ),
                  ),
                  const SizedBox(height: 4),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF0F3E99).withValues(alpha: 0.12)
                          : const Color(0xFFF1F5F9),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: Text(
                      badgeText,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                        color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: Color(0xFF64748B),
                      height: 1.35,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Container(
              width: 22,
              height: 22,
              margin: const EdgeInsets.only(top: 2),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF94A3B8),
                  width: isSelected ? 6.5 : 2.0,
                ),
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategoriesSection() {
    final categories = _currentCategoryList;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Select business category',
                style: AppTextStyles.sectionHeaderTitle.copyWith(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            Text(
              '${categories.length} choices',
              style: const TextStyle(
                fontSize: 12,
                color: Color(0xFF94A3B8),
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: categories.map((cat) {
            final isSelected = _selectedCategory == cat;

            return FilterChip(
              label: Text(cat),
              selected: isSelected,
              onSelected: (_) => _onCategorySelected(cat),
              selectedColor: const Color(0xFFE2EBF8),
              checkmarkColor: const Color(0xFF0F3E99),
              labelStyle: TextStyle(
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFF334155),
              ),
              backgroundColor: const Color(0xFFF8FAFC),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(
                  color: isSelected ? const Color(0xFF0F3E99) : const Color(0xFFE2E8F0),
                  width: isSelected ? 1.5 : 1.0,
                ),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            );
          }).toList(),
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
              onPressed: _onContinuePressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
              ),
              child: const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Flexible(
                    child: Text(
                      'Continue to Printing Setup',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.2,
                      ),
                      overflow: TextOverflow.ellipsis,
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
