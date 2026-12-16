import 'package:flutter/material.dart';

import '../../domain/entities/onboarding_preferences.dart';

/// Displays optional inventory modules tailored to the selected
/// Business Model + Category on Select Business Type and Business Setup screens.
///
/// Extra modules start OFF by default ("Not required") so merchants only opt
/// into the features their store wants, or can enable the recommended bundle in
/// one tap.
class InventoryCapabilitiesPreviewCard extends StatelessWidget {
  final BusinessType businessType;
  final String category;
  final InventoryCapabilities? capabilities;
  final ValueChanged<InventoryCapabilities>? onChanged;

  const InventoryCapabilitiesPreviewCard({
    super.key,
    required this.businessType,
    required this.category,
    this.capabilities,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveCategory =
        category.trim().isEmpty ? 'Other' : category.trim();
    final recommended = InventoryCapabilities.defaultsFor(
      businessType: businessType,
      category: effectiveCategory,
    );
    final current = capabilities ??
        InventoryCapabilities.minimalFor(
          businessType: businessType,
          category: effectiveCategory,
        );
    final isInteractive = onChanged != null;
    final options = _buildOptionsForCategory(
      recommended: recommended,
      current: current,
    );

    return Container(
      key: const ValueKey('business_capability_preview_card'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                businessType == BusinessType.services
                    ? Icons.tune_outlined
                    : Icons.inventory_2_outlined,
                size: 18,
                color: const Color(0xFF0F3E99),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Optional options for $effectiveCategory',
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF0F172A),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFE2E8F0),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'Not required',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF475569),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              if (businessType == BusinessType.services &&
                  !current.trackInventory)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE2EBF8),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Text(
                    'Billed services only',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF0F3E99),
                    ),
                  ),
                ),
              ...options.map((opt) {
                if (!isInteractive) {
                  return Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: opt.selected
                          ? const Color(0xFFE2EBF8)
                          : Colors.white,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: opt.selected
                            ? const Color(0xFFBFDBFE)
                            : const Color(0xFFE2E8F0),
                      ),
                    ),
                    child: Text(
                      opt.label,
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: opt.selected
                            ? const Color(0xFF0F3E99)
                            : const Color(0xFF475569),
                      ),
                    ),
                  );
                }

                return FilterChip(
                  key: opt.chipKey,
                  label: Text(opt.label),
                  selected: opt.selected,
                  onSelected: (checked) => onChanged!(opt.apply(checked)),
                  selectedColor: const Color(0xFFE2EBF8),
                  checkmarkColor: const Color(0xFF0F3E99),
                  backgroundColor: Colors.white,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  visualDensity: VisualDensity.compact,
                  labelStyle: TextStyle(
                    fontSize: 11.5,
                    fontWeight:
                        opt.selected ? FontWeight.w700 : FontWeight.w500,
                    color: opt.selected
                        ? const Color(0xFF0F3E99)
                        : const Color(0xFF475569),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                    side: BorderSide(
                      color: opt.selected
                          ? const Color(0xFF0F3E99)
                          : const Color(0xFFCBD5E1),
                    ),
                  ),
                );
              }),
            ],
          ),
          if (isInteractive && recommended.hasAnyOptionalModule) ...[
            const SizedBox(height: 6),
            Wrap(
              spacing: 12,
              children: [
                if (current != recommended)
                  TextButton(
                    key: const ValueKey('cap_enable_recommended_btn'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => onChanged!(recommended),
                    child: const Text(
                      'Enable recommended',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF0F3E99),
                      ),
                    ),
                  ),
                if (current.hasAnyOptionalModule)
                  TextButton(
                    key: const ValueKey('cap_clear_optional_btn'),
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    ),
                    onPressed: () => onChanged!(
                      InventoryCapabilities.minimalFor(
                        businessType: businessType,
                        category: effectiveCategory,
                      ),
                    ),
                    child: const Text(
                      'Clear optional',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF64748B),
                      ),
                    ),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 6),
          const Text(
            'Extra options are optional and off by default. Toggle only what you need now or later in Settings.',
            style: TextStyle(
              fontSize: 11.5,
              color: Color(0xFF64748B),
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  List<_CapabilityChipOption> _buildOptionsForCategory({
    required InventoryCapabilities recommended,
    required InventoryCapabilities current,
  }) {
    if (businessType == BusinessType.services) {
      return [
        _CapabilityChipOption(
          chipKey: const ValueKey('cap_chip_trackInventory'),
          label: 'Track stock (parts / retail)',
          selected: current.trackInventory,
          apply: (val) => current.copyWith(
            trackInventory: val,
            trackCostAndMargin: val ? current.trackCostAndMargin : false,
            trackExpiryAndBatches: val ? current.trackExpiryAndBatches : false,
            allowFractionalQuantities:
                val ? current.allowFractionalQuantities : false,
            structuredShrinkageReasons:
                val ? current.structuredShrinkageReasons : false,
            enableCycleCountAndShelfLocation:
                val ? current.enableCycleCountAndShelfLocation : false,
          ),
        ),
        if (current.trackInventory) ...[
          _CapabilityChipOption(
            chipKey: const ValueKey('cap_chip_trackCostAndMargin'),
            label: 'Cost & profit margin',
            selected: current.trackCostAndMargin,
            apply: (val) => current.copyWith(trackCostAndMargin: val),
          ),
          _CapabilityChipOption(
            chipKey: const ValueKey('cap_chip_structuredShrinkageReasons'),
            label: 'Wastage & shrinkage codes',
            selected: current.structuredShrinkageReasons,
            apply: (val) => current.copyWith(structuredShrinkageReasons: val),
          ),
        ],
      ];
    }

    return [
      _CapabilityChipOption(
        chipKey: const ValueKey('cap_chip_trackInventory'),
        label: 'Stock & par levels',
        selected: current.trackInventory,
        apply: (val) => current.copyWith(trackInventory: val),
      ),
      if (recommended.trackCostAndMargin)
        _CapabilityChipOption(
          chipKey: const ValueKey('cap_chip_trackCostAndMargin'),
          label: 'Cost & profit margin',
          selected: current.trackCostAndMargin,
          apply: (val) => current.copyWith(trackCostAndMargin: val),
        ),
      if (recommended.trackExpiryAndBatches)
        _CapabilityChipOption(
          chipKey: const ValueKey('cap_chip_trackExpiryAndBatches'),
          label: 'Batch & expiry (FEFO)',
          selected: current.trackExpiryAndBatches,
          apply: (val) => current.copyWith(trackExpiryAndBatches: val),
        ),
      if (recommended.allowFractionalQuantities)
        _CapabilityChipOption(
          chipKey: const ValueKey('cap_chip_allowFractionalQuantities'),
          label: 'Weighted / decimal qty',
          selected: current.allowFractionalQuantities,
          apply: (val) => current.copyWith(allowFractionalQuantities: val),
        ),
      if (recommended.structuredShrinkageReasons)
        _CapabilityChipOption(
          chipKey: const ValueKey('cap_chip_structuredShrinkageReasons'),
          label: 'Wastage & shrinkage codes',
          selected: current.structuredShrinkageReasons,
          apply: (val) => current.copyWith(structuredShrinkageReasons: val),
        ),
      if (recommended.enableCycleCountAndShelfLocation)
        _CapabilityChipOption(
          chipKey: const ValueKey('cap_chip_enableCycleCountAndShelfLocation'),
          label: 'Cycle count & shelf tags',
          selected: current.enableCycleCountAndShelfLocation,
          apply: (val) =>
              current.copyWith(enableCycleCountAndShelfLocation: val),
        ),
    ];
  }
}

class _CapabilityChipOption {
  final ValueKey<String> chipKey;
  final String label;
  final bool selected;
  final InventoryCapabilities Function(bool checked) apply;

  const _CapabilityChipOption({
    required this.chipKey,
    required this.label,
    required this.selected,
    required this.apply,
  });
}
