import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/responsive_scaler.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../../../business_operations/domain/entities/business_vertical_catalog.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';
import '../widgets/inventory_capabilities_preview_card.dart';
import 'select_printing_mode_page.dart';

enum _FocusSection {
  businessModel,
  category,
  customCategory,
  continueButton,
}

/// Dedicated Onboarding Screen (Step 1 of 3): Business Type & Category
/// Asks merchant whether they run a Vendor/Retail store, Services, or Both,
/// and lets them pick their specific business category.
class SelectBusinessTypePage extends StatefulWidget {
  // Curated categories for Vendor / Retail / Wholesale (shared with Settings)
  static const List<String> vendorCategories = [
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
  ];

  // Curated categories for Services (shared with Settings)
  static const List<String> serviceCategories = [
    'Repair & Maintenance (Auto/Home)',
    'IT, Creative, Freelance & Web',
    'Accounting, Legal & Consulting',
    'Salon, Spa & Personal Care',
    'Education, Tuition & Coaching',
    'Healthcare, Clinic & Diagnostics',
    'Logistics, Transport & Delivery',
    'Cleaning & Facility Services',
  ];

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
  late final TextEditingController _customCategoryController;
  late final FocusNode _customCategoryFocusNode;
  final FocusNode _keyboardFocusNode = FocusNode();
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _categorySectionKey = GlobalKey();
  _FocusSection _focusSection = _FocusSection.businessModel;
  int _focusedCategoryIndex = 0;
  DateTime? _lastContinueTime;
  String? _customCategoryError;
  late InventoryCapabilities _selectedCapabilities;
  bool _capabilitiesCustomized = false;

  static const List<String> _vendorCategories = [
    ...SelectBusinessTypePage.vendorCategories,
    'Other',
  ];

  static const List<String> _serviceCategories = [
    ...SelectBusinessTypePage.serviceCategories,
    'Other',
  ];

  @override
  void initState() {
    super.initState();
    _selectedBusinessType = (widget.initialBusinessType == BusinessType.services)
        ? BusinessType.services
        : BusinessType.vendor;
    _customCategoryController = TextEditingController();
    _customCategoryFocusNode = FocusNode();

    final initCat = widget.initialCategory;
    final isKnownVendor = _vendorCategories.contains(initCat);
    final isKnownService = _serviceCategories.contains(initCat);

    if (initCat != null && initCat.isNotEmpty && !isKnownVendor && !isKnownService) {
      _selectedCategory = 'Other';
      _customCategoryController.text = initCat;
    } else {
      _selectedCategory = initCat ?? 'Grocery & Supermarket';
    }
    _syncCategoryOnTypeChange();
    _selectedCapabilities = _initialCapabilities();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _keyboardFocusNode.requestFocus();
      }
    });
  }

  @override
  void dispose() {
    _keyboardFocusNode.dispose();
    _customCategoryFocusNode.dispose();
    _customCategoryController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  List<String> get _currentCategoryList {
    return _selectedBusinessType == BusinessType.services
        ? _serviceCategories
        : _vendorCategories;
  }

  String get _effectiveCategoryForCaps => _selectedCategory == 'Other'
      ? (_customCategoryController.text.trim().isNotEmpty
          ? _customCategoryController.text.trim()
          : 'Other')
      : _selectedCategory;

  InventoryCapabilities _initialCapabilities() {
    try {
      final state = context.read<AccountBloc>().state;
      if (state is AccountLoadedState) {
        final prefs = state.preferences;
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

  void _resetCapabilitiesForSelection() {
    _capabilitiesCustomized = false;
    _selectedCapabilities = InventoryCapabilities.minimalFor(
      businessType: _selectedBusinessType,
      category: _effectiveCategoryForCaps,
    );
  }

  void _syncCategoryOnTypeChange() {
    _customCategoryError = null;
    final list = _currentCategoryList;
    if (_selectedCategory == 'Other') {
      _focusedCategoryIndex = list.indexOf('Other');
      return;
    }
    if (!list.contains(_selectedCategory)) {
      _selectedCategory = list.first;
    }
    _focusedCategoryIndex = list.indexOf(_selectedCategory);
    if (_focusedCategoryIndex < 0) {
      _focusedCategoryIndex = 0;
    }
    _resetCapabilitiesForSelection();
  }

  void _scrollToCategorySection() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_categorySectionKey.currentContext != null) {
        Scrollable.ensureVisible(
          _categorySectionKey.currentContext!,
          duration: const Duration(milliseconds: 250),
          alignment: 0.1,
        );
      }
    });
  }

  void _onCategorySelected(String category) {
    setState(() {
      _selectedCategory = category;
      _customCategoryError = null;
      _focusedCategoryIndex = _currentCategoryList.indexOf(category);
      if (_focusedCategoryIndex < 0) {
        _focusedCategoryIndex = 0;
      }
      _focusSection = _FocusSection.category;
      _resetCapabilitiesForSelection();
    });

    if (category == 'Other') {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _customCategoryFocusNode.requestFocus();
          _scrollToCategorySection();
        }
      });
    }
  }

  KeyEventResult _handleKeyEvent(KeyDownEvent event) {
    final key = event.logicalKey;
    final isControlOrMeta = HardwareKeyboard.instance.isControlPressed ||
        HardwareKeyboard.instance.isMetaPressed;
    final isShift = HardwareKeyboard.instance.isShiftPressed;

    // Quick submit with Ctrl+Enter or Cmd+Enter anytime
    if (isControlOrMeta &&
        (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter)) {
      _onContinuePressed();
      return KeyEventResult.handled;
    }

    // Let the custom category TextField handle text input natively
    if (_customCategoryFocusNode.hasFocus) {
      if (key == LogicalKeyboardKey.tab) {
        setState(() {
          if (isShift) {
            _focusSection = _FocusSection.category;
            _focusedCategoryIndex = _currentCategoryList.indexOf('Other');
            _keyboardFocusNode.requestFocus();
          } else {
            _focusSection = _FocusSection.continueButton;
            _keyboardFocusNode.requestFocus();
          }
        });
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
        _onContinuePressed();
        return KeyEventResult.handled;
      }
      return KeyEventResult.ignored;
    }

    // Tab navigation between sections
    if (key == LogicalKeyboardKey.tab) {
      setState(() {
        if (isShift) {
          switch (_focusSection) {
            case _FocusSection.continueButton:
              if (_selectedCategory == 'Other') {
                _focusSection = _FocusSection.customCategory;
                _customCategoryFocusNode.requestFocus();
              } else {
                _focusSection = _FocusSection.category;
              }
              break;
            case _FocusSection.customCategory:
              _focusSection = _FocusSection.category;
              _keyboardFocusNode.requestFocus();
              break;
            case _FocusSection.category:
              _focusSection = _FocusSection.businessModel;
              break;
            case _FocusSection.businessModel:
              _focusSection = _FocusSection.continueButton;
              break;
          }
        } else {
          switch (_focusSection) {
            case _FocusSection.businessModel:
              _focusSection = _FocusSection.category;
              _scrollToCategorySection();
              break;
            case _FocusSection.category:
              if (_selectedCategory == 'Other') {
                _focusSection = _FocusSection.customCategory;
                _customCategoryFocusNode.requestFocus();
              } else {
                _focusSection = _FocusSection.continueButton;
              }
              break;
            case _FocusSection.customCategory:
              _focusSection = _FocusSection.continueButton;
              _keyboardFocusNode.requestFocus();
              break;
            case _FocusSection.continueButton:
              _focusSection = _FocusSection.businessModel;
              break;
          }
        }
      });
      return KeyEventResult.handled;
    }

    switch (_focusSection) {
      case _FocusSection.businessModel:
        if (key == LogicalKeyboardKey.arrowDown) {
          setState(() {
            if (_selectedBusinessType == BusinessType.vendor) {
              _selectedBusinessType = BusinessType.services;
              _syncCategoryOnTypeChange();
            } else {
              // Pressing down from services moves focus to categories
              _focusSection = _FocusSection.category;
              _scrollToCategorySection();
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            if (_selectedBusinessType == BusinessType.services) {
              _selectedBusinessType = BusinessType.vendor;
              _syncCategoryOnTypeChange();
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
          // Enter confirms business model and jumps to categories
          setState(() {
            _focusSection = _FocusSection.category;
            _focusedCategoryIndex = _currentCategoryList.indexOf(_selectedCategory);
            if (_focusedCategoryIndex < 0) {
              _focusedCategoryIndex = 0;
            }
          });
          _scrollToCategorySection();
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.space) {
          setState(() {
            _selectedBusinessType = (_selectedBusinessType == BusinessType.vendor)
                ? BusinessType.services
                : BusinessType.vendor;
            _syncCategoryOnTypeChange();
          });
          return KeyEventResult.handled;
        }
        break;

      case _FocusSection.category:
        final categories = _currentCategoryList;
        if (key == LogicalKeyboardKey.arrowRight) {
          setState(() {
            if (_focusedCategoryIndex < categories.length - 1) {
              _focusedCategoryIndex++;
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowLeft) {
          setState(() {
            if (_focusedCategoryIndex > 0) {
              _focusedCategoryIndex--;
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowDown) {
          setState(() {
            if (_focusedCategoryIndex + 2 < categories.length) {
              _focusedCategoryIndex += 2;
            } else if (_focusedCategoryIndex < categories.length - 1) {
              _focusedCategoryIndex = categories.length - 1;
            } else if (_selectedCategory == 'Other') {
              _focusSection = _FocusSection.customCategory;
              _customCategoryFocusNode.requestFocus();
            } else {
              _focusSection = _FocusSection.continueButton;
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            if (_focusedCategoryIndex >= 2) {
              _focusedCategoryIndex -= 2;
            } else {
              // Move back up to business model
              _focusSection = _FocusSection.businessModel;
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.space) {
          // Space selects the highlighted category
          _onCategorySelected(categories[_focusedCategoryIndex]);
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
          final targetCategory = categories[_focusedCategoryIndex];
          if (_selectedCategory != targetCategory) {
            // First Enter: select that category!
            _onCategorySelected(targetCategory);
            return KeyEventResult.handled;
          } else {
            // Already selected: if Other, focus custom text field; otherwise continue
            if (targetCategory == 'Other') {
              setState(() {
                _focusSection = _FocusSection.customCategory;
              });
              _customCategoryFocusNode.requestFocus();
              return KeyEventResult.handled;
            }
            _onContinuePressed();
            return KeyEventResult.handled;
          }
        }
        break;

      case _FocusSection.customCategory:
        if (key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            _focusSection = _FocusSection.category;
            _focusedCategoryIndex = _currentCategoryList.indexOf('Other');
            _keyboardFocusNode.requestFocus();
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.arrowDown) {
          setState(() {
            _focusSection = _FocusSection.continueButton;
            _keyboardFocusNode.requestFocus();
          });
          return KeyEventResult.handled;
        }
        break;

      case _FocusSection.continueButton:
        if (key == LogicalKeyboardKey.arrowUp) {
          setState(() {
            if (_selectedCategory == 'Other') {
              _focusSection = _FocusSection.customCategory;
              _customCategoryFocusNode.requestFocus();
            } else {
              _focusSection = _FocusSection.category;
              _focusedCategoryIndex = _currentCategoryList.length - 1;
            }
          });
          return KeyEventResult.handled;
        } else if (key == LogicalKeyboardKey.enter ||
            key == LogicalKeyboardKey.numpadEnter ||
            key == LogicalKeyboardKey.space) {
          _onContinuePressed();
          return KeyEventResult.handled;
        }
        break;
    }

    return KeyEventResult.ignored;
  }

  void _onContinuePressed() {
    final isOther = _selectedCategory == 'Other';
    final customText = _customCategoryController.text.trim();

    if (isOther && customText.isEmpty) {
      setState(() {
        _customCategoryError = 'Please enter your category name';
        _focusSection = _FocusSection.customCategory;
      });
      _customCategoryFocusNode.requestFocus();
      _scrollToCategorySection();
      return;
    }

    final now = DateTime.now();
    if (_lastContinueTime != null &&
        now.difference(_lastContinueTime!) < const Duration(milliseconds: 500)) {
      return;
    }
    _lastContinueTime = now;

    final finalCategory = isOther ? customText : _selectedCategory;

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
        businessCategory: finalCategory,
        isCustomCategory: isOther,
        inventoryCapabilities: _selectedCapabilities,
        inventoryCapabilitiesCustomized: _capabilitiesCustomized,
      );

      accountBloc.add(SavePreferencesEvent(updatedPrefs));
    } catch (_) {
      // In standalone tests where AccountBloc may not be in tree
    }

    try {
      InjectionContainer.preferencesLocalDataSource
          .setOnboardingStep(OnboardingStep.printingMode);
    } catch (_) {}

    if (widget.onContinue != null) {
      widget.onContinue!();
    } else {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SelectPrintingModePage(
            businessType: _selectedBusinessType,
            businessCategory: finalCategory,
            isCustomCategory: isOther,
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _keyboardFocusNode,
      autofocus: true,
      onKeyEvent: (node, event) {
        if (event is KeyDownEvent) {
          return _handleKeyEvent(event);
        }
        return KeyEventResult.ignored;
      },
      child: GestureDetector(
        onTap: () {
          if (!_keyboardFocusNode.hasFocus) {
            _keyboardFocusNode.requestFocus();
          }
        },
        behavior: HitTestBehavior.translucent,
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
      controller: _scrollController,
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
      child: _buildMainColumn(context),
    );
  }

  Widget _buildTabletView(BuildContext context) {
    return SingleChildScrollView(
      controller: _scrollController,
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
      controller: _scrollController,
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
    final isFocused = _focusSection == _FocusSection.businessModel && isSelected;

    return InkWell(
      onTap: () {
        setState(() {
          _selectedBusinessType = type;
          _focusSection = _FocusSection.businessModel;
          _syncCategoryOnTypeChange();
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
            color: isFocused
                ? const Color(0xFF0F3E99)
                : (isSelected ? const Color(0xFF0F3E99) : const Color(0xFFE2E8F0)),
            width: isFocused ? 2.5 : (isSelected ? 2.0 : 1.0),
          ),
          boxShadow: isFocused
              ? [
                  BoxShadow(
                    color: const Color(0xFF0F3E99).withValues(alpha: 0.16),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ]
              : (isSelected
                  ? [
                      BoxShadow(
                        color: const Color(0xFF0F3E99).withValues(alpha: 0.08),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ]
                  : []),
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

    return Container(
      key: _categorySectionKey,
      child: Column(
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
            children: List.generate(categories.length, (index) {
              final cat = categories[index];
              final isSelected = _selectedCategory == cat;
              final isFocused = _focusSection == _FocusSection.category &&
                  _focusedCategoryIndex == index;

              return FilterChip(
                key: ValueKey('category_chip_$cat'),
                label: Text(cat),
                selected: isSelected,
                onSelected: (_) => _onCategorySelected(cat),
                selectedColor: isFocused ? const Color(0xFFD6E4FA) : const Color(0xFFE2EBF8),
                checkmarkColor: const Color(0xFF0F3E99),
                labelStyle: TextStyle(
                  fontSize: 13,
                  fontWeight: isSelected || isFocused ? FontWeight.w700 : FontWeight.w500,
                  color: isSelected || isFocused ? const Color(0xFF0F3E99) : const Color(0xFF334155),
                ),
                backgroundColor: isFocused ? const Color(0xFFF0F5FF) : const Color(0xFFF8FAFC),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(
                    color: (isSelected || isFocused)
                        ? const Color(0xFF0F3E99)
                        : const Color(0xFFE2E8F0),
                    width: isFocused ? 2.0 : (isSelected ? 1.5 : 1.0),
                  ),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              );
            }),
          ),
          if (_selectedCategory == 'Other') ...[
            const SizedBox(height: 16),
            _buildCustomCategoryInput(),
          ],
          const SizedBox(height: 16),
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
          const SizedBox(height: 12),
          _buildVerticalHighlightsPreview(),
        ],
      ),
    );
  }

  Widget _buildVerticalHighlightsPreview() {
    final isCustom = _selectedCategory == 'Other';
    final categoryLabel = isCustom
        ? (_customCategoryController.text.trim().isEmpty
            ? 'Custom Business'
            : _customCategoryController.text.trim())
        : _selectedCategory;
    final spec = BusinessVerticalCatalog.resolve(
      businessType: _selectedBusinessType,
      category: categoryLabel,
      isCustomCategory: isCustom,
    );
    return Container(
      key: ValueKey('onboarding_vertical_preview_${spec.key}'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: spec.accentSoftBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: spec.accentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(spec.hubIcon, size: 17, color: spec.accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  '${spec.hubTitle} Included',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final h in spec.managerHighlights)
            Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    Icons.check_circle_outline,
                    size: 14,
                    color: spec.accentColor,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      h,
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildCustomCategoryInput() {
    final hasError = _customCategoryError != null;
    final isServices = _selectedBusinessType == BusinessType.services;
    final hint = isServices
        ? 'Enter your custom service category (e.g. Photography, Interior Design)'
        : 'Enter your custom business category (e.g. Pet Supplies, Florist)';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: hasError ? const Color(0xFFDC2626) : const Color(0xFF0F3E99),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: (hasError ? const Color(0xFFDC2626) : const Color(0xFF0F3E99)).withValues(alpha: 0.08),
                blurRadius: 8,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
          child: Row(
            children: [
              Icon(
                Icons.edit_note_rounded,
                color: hasError ? const Color(0xFFDC2626) : const Color(0xFF0F3E99),
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: TextField(
                  key: const Key('custom_category_input'),
                  controller: _customCategoryController,
                  focusNode: _customCategoryFocusNode,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.done,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: hasError ? const Color(0xFFDC2626) : const Color(0xFF0F3E99),
                  ),
                  decoration: InputDecoration(
                    border: InputBorder.none,
                    hintText: hint,
                    hintStyle: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w400,
                      color: Color(0xFF94A3B8),
                    ),
                    contentPadding: const EdgeInsets.symmetric(vertical: 12),
                    isDense: true,
                  ),
                  onChanged: (_) {
                    setState(() {
                      if (_customCategoryError != null) {
                        _customCategoryError = null;
                      }
                    });
                  },
                  onSubmitted: (_) => _onContinuePressed(),
                ),
              ),
              ValueListenableBuilder<TextEditingValue>(
                valueListenable: _customCategoryController,
                builder: (context, value, child) {
                  if (value.text.isEmpty) {
                    return const SizedBox.shrink();
                  }
                  return IconButton(
                    key: const Key('clear_custom_category_btn'),
                    icon: const Icon(Icons.close, size: 18, color: Color(0xFF94A3B8)),
                    splashRadius: 18,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    onPressed: () {
                      _customCategoryController.clear();
                      if (_customCategoryError != null) {
                        setState(() {
                          _customCategoryError = null;
                        });
                      }
                    },
                    tooltip: 'Clear',
                  );
                },
              ),
            ],
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 6),
          Row(
            children: [
              const Icon(
                Icons.error_outline,
                size: 15,
                color: Color(0xFFDC2626),
              ),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  _customCategoryError!,
                  style: const TextStyle(
                    color: Color(0xFFDC2626),
                    fontSize: 12.5,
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
    final isButtonFocused = _focusSection == _FocusSection.continueButton;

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
              onPressed: _onContinuePressed,
              style: ElevatedButton.styleFrom(
                backgroundColor: isButtonFocused ? const Color(0xFF0A2B6D) : const Color(0xFF0F3E99),
                foregroundColor: Colors.white,
                elevation: isButtonFocused ? 4 : 0,
                side: isButtonFocused
                    ? const BorderSide(color: Color(0xFF93C5FD), width: 2.0)
                    : BorderSide.none,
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
