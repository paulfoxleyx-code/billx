import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/tablet_constrained_body.dart';
import '../../domain/entities/onboarding_preferences.dart';
import '../bloc/account_bloc.dart';
import '../bloc/account_event.dart';
import '../bloc/account_state.dart';

/// Allows overriding business-type inventory capabilities inside App Settings.
class InventorySettingsPage extends StatelessWidget {
  const InventorySettingsPage({super.key});

  OnboardingPreferences _readPrefs(BuildContext context, {bool listen = true}) {
    try {
      final state = listen
          ? context.watch<AccountBloc>().state
          : context.read<AccountBloc>().state;
      if (state is AccountLoadedState) {
        return state.preferences;
      }
    } catch (_) {}
    return const OnboardingPreferences();
  }

  void _saveCaps(
    BuildContext context,
    OnboardingPreferences prefs,
    InventoryCapabilities next, {
    bool customized = true,
  }) {
    try {
      context.read<AccountBloc>().add(
            SavePreferencesEvent(
              prefs.copyWith(
                inventoryCapabilities: next,
                inventoryCapabilitiesCustomized: customized,
              ),
            ),
          );
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final prefs = _readPrefs(context);
    final caps = prefs.effectiveInventoryCapabilities;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: const CommonAppBar(
        title: 'Inventory & Stock Options',
        subtitle: 'Customize modules for your business type',
        showBackButton: true,
        backgroundColor: AppColors.background,
      ),
      body: SafeArea(
        top: false,
        child: ResponsiveLayout(
          mobile: (_) => SingleChildScrollView(
            padding: AppDimensions.screenPaddingMobile,
            child: _buildBody(context, prefs, caps),
          ),
          tablet: (_) => TabletConstrainedBody.form(
            isDesktop: false,
            child: _buildBody(context, prefs, caps),
          ),
          desktop: (_) => TabletConstrainedBody.form(
            isDesktop: true,
            child: _buildBody(context, prefs, caps),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(
    BuildContext context,
    OnboardingPreferences prefs,
    InventoryCapabilities caps,
  ) {
    final minimal = InventoryCapabilities.minimalFor(
      businessType: prefs.businessType,
      category: prefs.businessCategory,
    );
    final recommended = InventoryCapabilities.defaultsFor(
      businessType: prefs.businessType,
      category: prefs.businessCategory,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFF0F5FF),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFBFDBFE)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.storefront_outlined,
                    color: Color(0xFF0F3E99),
                    size: 22,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          prefs.businessCategory,
                          style: AppTextStyles.cardTitle.copyWith(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: const Color(0xFF0F3E99),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          caps.hasAnyOptionalModule
                              ? 'Optional modules enabled · All switches are optional'
                              : 'Basic mode · Extra options off (not required)',
                          style: AppTextStyles.cardSubtitle
                              .copyWith(fontSize: 12.5),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: [
                  if (recommended.hasAnyOptionalModule && caps != recommended)
                    TextButton(
                      key: const ValueKey('apply_recommended_defaults_btn'),
                      style: TextButton.styleFrom(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 4,
                        ),
                        minimumSize: Size.zero,
                        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      ),
                      onPressed: () {
                        _saveCaps(
                          context,
                          prefs,
                          recommended,
                          customized: true,
                        );
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              'Enabled recommended options for ${prefs.businessCategory}',
                            ),
                            behavior: SnackBarBehavior.floating,
                          ),
                        );
                      },
                      child: const Text('Recommended'),
                    ),
                  TextButton(
                    key: const ValueKey('reset_inventory_defaults_btn'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 4,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () {
                      _saveCaps(context, prefs, minimal, customized: false);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            'Optional modules cleared · Basic mode restored',
                          ),
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    child: const Text('Reset'),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        _switchTile(
          key: const ValueKey('cap_track_inventory_switch'),
          title: 'Track Stock & Par Levels',
          subtitle:
              'Track live stock levels, block overselling on Quick Bill, and set min/max par levels',
          value: caps.trackInventory,
          onChanged: (val) => _saveCaps(
            context,
            prefs,
            caps.copyWith(trackInventory: val),
          ),
        ),
        _switchTile(
          key: const ValueKey('cap_cost_margin_switch'),
          title: 'Cost Price & Profit Margin',
          subtitle:
              'Track purchase cost per unit, gross margin %, and true Cost vs Retail valuation',
          value: caps.trackCostAndMargin,
          onChanged: (val) => _saveCaps(
            context,
            prefs,
            caps.copyWith(trackCostAndMargin: val),
          ),
        ),
        _switchTile(
          key: const ValueKey('cap_expiry_batches_switch'),
          title: 'Batch / Lot & Expiry Tracking (FEFO)',
          subtitle:
              'Assign batch numbers & expiry dates, alert before expiry, and auto-deduct earliest-expiring stock',
          value: caps.trackExpiryAndBatches,
          onChanged: (val) => _saveCaps(
            context,
            prefs,
            caps.copyWith(trackExpiryAndBatches: val),
          ),
        ),
        if (caps.trackExpiryAndBatches) ...[
          Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Near-expiry warning window',
                  style: AppTextStyles.cardTitle.copyWith(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  children: [7, 15, 30, 60].map((days) {
                    final selected = caps.expiryAlertDays == days;
                    return ChoiceChip(
                      key: ValueKey('expiry_window_${days}d'),
                      label: Text('$days days'),
                      selected: selected,
                      selectedColor: const Color(0xFFE2EBF8),
                      onSelected: (_) => _saveCaps(
                        context,
                        prefs,
                        caps.copyWith(expiryAlertDays: days),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
        _switchTile(
          key: const ValueKey('cap_fractional_qty_switch'),
          title: 'Weighted & Fractional Quantities',
          subtitle:
              'Allow decimal quantities (e.g. 0.75 kg, 1.5 L, 2.5 m) and weighing-scale EAN-13 (20–29) barcodes',
          value: caps.allowFractionalQuantities,
          onChanged: (val) => _saveCaps(
            context,
            prefs,
            caps.copyWith(allowFractionalQuantities: val),
          ),
        ),
        _switchTile(
          key: const ValueKey('cap_shrinkage_reasons_switch'),
          title: 'Structured Shrinkage & Wastage Codes',
          subtitle:
              'Classify stock removals (Expired, Damaged, Theft/Shrinkage, Internal Use, Count Variance)',
          value: caps.structuredShrinkageReasons,
          onChanged: (val) => _saveCaps(
            context,
            prefs,
            caps.copyWith(structuredShrinkageReasons: val),
          ),
        ),
        _switchTile(
          key: const ValueKey('cap_cycle_count_shelf_switch'),
          title: 'Cycle Count Stocktake & Shelf / Aisle Tags',
          subtitle:
              'Assign aisle/rack locations to products and run bulk physical stocktake counts',
          value: caps.enableCycleCountAndShelfLocation,
          onChanged: (val) => _saveCaps(
            context,
            prefs,
            caps.copyWith(enableCycleCountAndShelfLocation: val),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _switchTile({
    Key? key,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: AppColors.cardBorder)),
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
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 4),
                Text(subtitle, style: AppTextStyles.cardSubtitle),
              ],
            ),
          ),
          Switch(
            key: key,
            value: value,
            onChanged: onChanged,
            activeThumbColor: AppColors.textWhite,
            activeTrackColor: AppColors.primaryBlue,
            inactiveThumbColor: AppColors.background,
            inactiveTrackColor: AppColors.cardBorder,
          ),
        ],
      ),
    );
  }
}
