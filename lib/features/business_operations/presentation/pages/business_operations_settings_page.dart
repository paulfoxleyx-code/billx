import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../account/domain/entities/onboarding_preferences.dart';
import '../../../account/presentation/bloc/account_bloc.dart';
import '../../../account/presentation/bloc/account_event.dart';
import '../../../account/presentation/bloc/account_state.dart';
import '../../../account/presentation/pages/inventory_settings_page.dart';
import '../../../account/presentation/pages/select_business_type_page.dart';
import '../../../cosmetics/presentation/pages/cosmetics_manager_page.dart';
import '../../domain/entities/business_vertical_catalog.dart';
import '../../domain/entities/business_vertical_spec.dart';
import 'business_operations_hub_page.dart';

/// Persisted Settings page allowing merchants to switch Business Model
/// (Vendor / Services / Both), choose or customize Business Category,
/// and tune Senior Manager rules persisted directly in local SQLite.
class BusinessOperationsSettingsPage extends StatefulWidget {
  const BusinessOperationsSettingsPage({super.key});

  @override
  State<BusinessOperationsSettingsPage> createState() =>
      _BusinessOperationsSettingsPageState();
}

class _BusinessOperationsSettingsPageState
    extends State<BusinessOperationsSettingsPage> {
  late OnboardingPreferences _initialPrefs;
  late BusinessType _businessType;
  late String _selectedCategory;
  late bool _isCustomCategory;
  late TextEditingController _customCategoryCtrl;

  String? _loadedSettingsKey;
  BusinessOperationsSettings _verticalSettings =
      const BusinessOperationsSettings();
  late TextEditingController _warrantyDaysCtrl;
  late TextEditingController _returnDaysCtrl;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _initialPrefs = _readCurrentPrefs();
    _businessType = _initialPrefs.businessType;
    _selectedCategory = _initialPrefs.businessCategory;
    _isCustomCategory = _initialPrefs.isCustomCategory;
    _customCategoryCtrl = TextEditingController(
      text: _isCustomCategory ? _selectedCategory : '',
    );
    _warrantyDaysCtrl = TextEditingController(text: '0');
    _returnDaysCtrl = TextEditingController(text: '0');
    _loadVerticalSettings(_currentSpec);
  }

  OnboardingPreferences _readCurrentPrefs() {
    try {
      final s = context.read<AccountBloc>().state;
      if (s is AccountLoadedState) return s.preferences;
    } catch (_) {}
    return const OnboardingPreferences();
  }

  BusinessVerticalSpec get _currentSpec {
    final effectiveCategory = _isCustomCategory
        ? (_customCategoryCtrl.text.trim().isEmpty
            ? 'Custom Business'
            : _customCategoryCtrl.text.trim())
        : _selectedCategory;
    return BusinessVerticalCatalog.resolve(
      businessType: _businessType,
      category: effectiveCategory,
      isCustomCategory: _isCustomCategory,
    );
  }

  Future<void> _loadVerticalSettings(BusinessVerticalSpec spec) async {
    _loadedSettingsKey = spec.key;
    final loaded =
        await InjectionContainer.businessOperationsStore.getSettings(spec);
    if (!mounted || _loadedSettingsKey != spec.key) return;
    setState(() {
      _verticalSettings = loaded;
      _warrantyDaysCtrl.text = '${loaded.defaultWarrantyDays}';
      _returnDaysCtrl.text = '${loaded.defaultReturnWindowDays}';
    });
  }

  List<String> get _availableCategories {
    if (_businessType == BusinessType.vendor) {
      return SelectBusinessTypePage.vendorCategories;
    }
    if (_businessType == BusinessType.services) {
      return SelectBusinessTypePage.serviceCategories;
    }
    return [
      ...SelectBusinessTypePage.vendorCategories,
      ...SelectBusinessTypePage.serviceCategories,
    ];
  }

  Future<void> _saveAll() async {
    if (_saving) return;
    setState(() => _saving = true);
    try {
      final resolvedCategory = _isCustomCategory
          ? (_customCategoryCtrl.text.trim().isEmpty
              ? 'Custom Business'
              : _customCategoryCtrl.text.trim())
          : _selectedCategory;
      final spec = BusinessVerticalCatalog.resolve(
        businessType: _businessType,
        category: resolvedCategory,
        isCustomCategory: _isCustomCategory,
      );

      final warrantyDays = int.tryParse(_warrantyDaysCtrl.text.trim()) ??
          _verticalSettings.defaultWarrantyDays;
      final returnDays = int.tryParse(_returnDaysCtrl.text.trim()) ??
          _verticalSettings.defaultReturnWindowDays;

      final updatedSettings = _verticalSettings.copyWith(
        defaultWarrantyDays: warrantyDays.clamp(0, 3650),
        defaultReturnWindowDays: returnDays.clamp(0, 365),
      );
      await InjectionContainer.businessOperationsStore.saveSettings(
        spec.key,
        updatedSettings,
      );

      final categoryOrModelChanged =
          _businessType != _initialPrefs.businessType ||
              resolvedCategory != _initialPrefs.businessCategory ||
              _isCustomCategory != _initialPrefs.isCustomCategory;

      final nextPrefs = _initialPrefs.copyWith(
        businessType: _businessType,
        businessCategory: resolvedCategory,
        isCustomCategory: _isCustomCategory,
        clearInventoryCapabilities: categoryOrModelChanged &&
            !_initialPrefs.inventoryCapabilitiesCustomized,
      );

      if (mounted) {
        try {
          context.read<AccountBloc>().add(SavePreferencesEvent(nextPrefs));
        } catch (_) {
          await InjectionContainer.preferencesLocalDataSource.savePreferences(
            nextPrefs,
          );
        }
      } else {
        await InjectionContainer.preferencesLocalDataSource.savePreferences(
          nextPrefs,
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              'Saved ${spec.displayName} operations settings to local database',
            ),
            backgroundColor: AppColors.primaryBlue,
            behavior: SnackBarBehavior.floating,
          ),
        );
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  void dispose() {
    _customCategoryCtrl.dispose();
    _warrantyDaysCtrl.dispose();
    _returnDaysCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final spec = _currentSpec;
    final categories = _availableCategories;

    return Scaffold(
      backgroundColor: AppColors.scaffoldBackground,
      appBar: const CommonAppBar(
        title: 'Business Type & Operations',
        subtitle: 'Industry workflows & local SQLite rules',
        showBackButton: true,
        backgroundColor: AppColors.scaffoldBackground,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 100),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _sectionCard(
              title: '1. Business Model',
              subtitle:
                  'Switch between physical products, services, or hybrid operations.',
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: BusinessType.values.map((bt) {
                  final selected = _businessType == bt;
                  return ChoiceChip(
                    key: ValueKey('biz_ops_model_${bt.name}'),
                    label: Text(bt.displayName),
                    selected: selected,
                    selectedColor:
                        AppColors.primaryBlue.withValues(alpha: 0.14),
                    onSelected: (_) {
                      setState(() {
                        _businessType = bt;
                        final validList = _availableCategories;
                        if (!_isCustomCategory &&
                            !validList.contains(_selectedCategory)) {
                          _selectedCategory = validList.first;
                        }
                      });
                      _loadVerticalSettings(_currentSpec);
                    },
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 14),
            _sectionCard(
              title: '2. Industry / Business Category',
              subtitle:
                  'Select your primary trade to tailor catalog specs, billing capture & manager reports.',
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      ...categories.map((cat) {
                        final selected =
                            !_isCustomCategory && _selectedCategory == cat;
                        return ChoiceChip(
                          key: ValueKey('biz_ops_cat_$cat'),
                          label: Text(cat),
                          selected: selected,
                          selectedColor: spec.accentColor.withValues(alpha: 0.15),
                          onSelected: (_) {
                            setState(() {
                              _isCustomCategory = false;
                              _selectedCategory = cat;
                            });
                            _loadVerticalSettings(_currentSpec);
                          },
                        );
                      }),
                      ChoiceChip(
                        key: const ValueKey('biz_ops_cat_custom'),
                        label: const Text('Other (Custom)'),
                        selected: _isCustomCategory,
                        selectedColor: spec.accentColor.withValues(alpha: 0.15),
                        onSelected: (_) {
                          setState(() => _isCustomCategory = true);
                          _loadVerticalSettings(_currentSpec);
                        },
                      ),
                    ],
                  ),
                  if (_isCustomCategory) ...[
                    const SizedBox(height: 12),
                    TextField(
                      key: const ValueKey('biz_ops_custom_cat_input'),
                      controller: _customCategoryCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Custom Business Category Name',
                        hintText: 'e.g. Boutique Furniture, Pet Clinic',
                        border: OutlineInputBorder(),
                        isDense: true,
                      ),
                      onChanged: (_) => setState(() {}),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            _sectionCard(
              title: '3. ${spec.displayName} Controls',
              subtitle:
                  'Senior-manager operational controls stored in local SQLite.',
              child: Column(
                children: [
                  SwitchListTile(
                    key: const ValueKey('biz_ops_switch_item_specs'),
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Industry Item / Service Specifications'),
                    subtitle: Text(
                      spec.itemSectionTitle,
                      style: const TextStyle(fontSize: 12),
                    ),
                    value: _verticalSettings.enableItemVerticalSpecs,
                    onChanged: (v) => setState(
                      () => _verticalSettings = _verticalSettings.copyWith(
                        enableItemVerticalSpecs: v,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    key: const ValueKey('biz_ops_switch_team_attr'),
                    contentPadding: EdgeInsets.zero,
                    title: Text('${spec.teamRoleTitle} Sales Attribution'),
                    subtitle: const Text(
                      'Tag bills to staff / reps and calculate commissions automatically.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _verticalSettings.enableTeamAttribution,
                    onChanged: (v) => setState(
                      () => _verticalSettings = _verticalSettings.copyWith(
                        enableTeamAttribution: v,
                      ),
                    ),
                  ),
                  SwitchListTile(
                    key: const ValueKey('biz_ops_switch_bill_context'),
                    contentPadding: EdgeInsets.zero,
                    title: Text('Counter Capture: ${spec.billContextTitle}'),
                    subtitle: const Text(
                      'Keep context fields expanded on Quick Counter Bill.',
                      style: TextStyle(fontSize: 12),
                    ),
                    value: _verticalSettings.enableBillJobContext,
                    onChanged: (v) => setState(
                      () => _verticalSettings = _verticalSettings.copyWith(
                        enableBillJobContext: v,
                      ),
                    ),
                  ),
                  if (!spec.isServiceVertical)
                    SwitchListTile(
                      key: const ValueKey('biz_ops_switch_block_expired'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Strict Expired Batch Block'),
                      subtitle: const Text(
                        'Prevent cashiers from billing expired product batches.',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: _verticalSettings.blockExpiredBatchSales,
                      onChanged: (v) => setState(
                        () => _verticalSettings = _verticalSettings.copyWith(
                          blockExpiredBatchSales: v,
                        ),
                      ),
                    ),
                  if (spec.key == 'pharmacy')
                    SwitchListTile(
                      key: const ValueKey('biz_ops_switch_rx_required'),
                      contentPadding: EdgeInsets.zero,
                      title: const Text('Require Rx Ref for Schedule H / X'),
                      subtitle: const Text(
                        'Enforce Doctor & Prescription Ref before billing controlled drugs.',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: _verticalSettings.requireRxForControlledItems,
                      onChanged: (v) => setState(
                        () => _verticalSettings = _verticalSettings.copyWith(
                          requireRxForControlledItems: v,
                        ),
                      ),
                    ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          key: const ValueKey('biz_ops_warranty_days_input'),
                          controller: _warrantyDaysCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Default Warranty (Days)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: TextField(
                          key: const ValueKey('biz_ops_return_days_input'),
                          controller: _returnDaysCtrl,
                          keyboardType: TextInputType.number,
                          inputFormatters: [
                            FilteringTextInputFormatter.digitsOnly,
                          ],
                          decoration: const InputDecoration(
                            labelText: 'Return Window (Days)',
                            border: OutlineInputBorder(),
                            isDense: true,
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (spec.supportsOrderTokenCounter) ...[
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Next Sequential Token / Job No: #${_verticalSettings.nextTokenNumber}',
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () => setState(
                            () => _verticalSettings =
                                _verticalSettings.copyWith(nextTokenNumber: 1),
                          ),
                          child: const Text('Reset to #1'),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => const InventorySettingsPage(),
                        ),
                      );
                    },
                    icon: const Icon(Icons.inventory_2_outlined, size: 18),
                    label: const Text('Inventory Options'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => spec.usesSpecializedCosmeticsModule
                              ? const CosmeticsManagerPage()
                              : BusinessOperationsHubPage(specOverride: spec),
                        ),
                      );
                    },
                    icon: Icon(spec.hubIcon, size: 18),
                    label: Text(
                      spec.usesSpecializedCosmeticsModule
                          ? 'Cosmetics Hub'
                          : 'Open Hub',
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
          child: SizedBox(
            height: 52,
            child: ElevatedButton(
              key: const ValueKey('biz_ops_save_settings_btn'),
              onPressed: _saving ? null : _saveAll,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryBlue,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                ),
              ),
              child: Text(
                _saving ? 'Saving...' : 'Save Business & Operations Settings',
                style: AppTextStyles.actionButtonText.copyWith(
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sectionCard({
    required String title,
    required String subtitle,
    required Widget child,
  }) {
    return Material(
      color: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: AppDimensions.borderRadiusLarge,
        side: const BorderSide(color: AppColors.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 15.5,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subtitle,
              style: const TextStyle(
                fontSize: 12.5,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 12),
            child,
          ],
        ),
      ),
    );
  }
}
