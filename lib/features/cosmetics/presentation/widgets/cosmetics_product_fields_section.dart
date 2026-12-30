import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../domain/entities/cosmetics_metadata.dart';

/// Cosmetics-specific SKU attributes section shown in Add/Edit Product ONLY when
/// the active business is gated via [CosmeticsFeatureGate].
class CosmeticsProductFieldsSection extends StatelessWidget {
  final TextEditingController brandController;
  final TextEditingController shadeNameController;
  final TextEditingController shadeHexController;
  final TextEditingController packSizeController;
  final TextEditingController skinOrHairTypeController;
  final TextEditingController supplierController;
  final String selectedPaoMonths;
  final ValueChanged<String> onPaoSelected;
  final int testerUnits;
  final VoidCallback? onChanged;

  const CosmeticsProductFieldsSection({
    super.key,
    required this.brandController,
    required this.shadeNameController,
    required this.shadeHexController,
    required this.packSizeController,
    required this.skinOrHairTypeController,
    required this.supplierController,
    required this.selectedPaoMonths,
    required this.onPaoSelected,
    this.testerUnits = 0,
    this.onChanged,
  });

  static const Color accentColor = Color(0xFFBE185D);
  static const Color accentSoftBg = Color(0xFFFDF2F8);
  static const Color accentBorder = Color(0xFFFBCFE8);

  static const List<String> _brandPresets = [
    'Lakmé',
    'Maybelline',
    "L'Oréal Paris",
    'Minimalist',
    'Plum',
    'MAC Cosmetics',
    'Mamaearth',
  ];

  static const List<String> _packSizePresets = [
    '4.2 g',
    '15 ml',
    '30 ml',
    '50 ml',
    '100 ml',
    '200 ml',
  ];

  static const List<String> _skinTypePresets = [
    'All Skin',
    'Oily / Acne',
    'Dry / Sensitive',
    'Matte Finish',
    'Dewy / Satin',
    'All Hair',
    'EDP',
  ];

  static const List<String> _paoPresets = [
    '6M',
    '12M',
    '18M',
    '24M',
    '36M',
  ];

  static const List<({String name, String hex})> _shadeSwatches = [
    (name: 'Crimson', hex: '#B91C1C'),
    (name: 'Ruby', hex: '#C81D4E'),
    (name: 'Nude Rose', hex: '#D48C84'),
    (name: 'Warm Ivory', hex: '#E6C2A6'),
    (name: 'Caramel', hex: '#8D5524'),
    (name: 'Plum Berry', hex: '#7B1E4B'),
    (name: 'Peach', hex: '#E89973'),
    (name: 'Espresso', hex: '#3B2314'),
  ];

  @override
  Widget build(BuildContext context) {
    final swatchColor = CosmeticsProductMeta.parseHexColor(shadeHexController.text);

    return Container(
      key: const ValueKey('cosmetics_product_fields_section'),
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: accentSoftBg,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: accentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: accentBorder),
                ),
                child: const Icon(
                  Icons.face_retouching_natural_outlined,
                  size: 18,
                  color: accentColor,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Cosmetics & Counter Details',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    SizedBox(height: 2),
                    Text(
                      'Brand, shade swatch, pack size, PAO & supplier',
                      style: TextStyle(
                        fontSize: 12,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              if (testerUnits > 0)
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: accentBorder),
                  ),
                  child: Text(
                    '$testerUnits tester${testerUnits == 1 ? '' : 's'}',
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: accentColor,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 14),

          // Brand
          _label('Brand'),
          const SizedBox(height: 6),
          _inputField(
            fieldKey: const ValueKey('cosmetics_brand_field'),
            controller: brandController,
            hint: "e.g. Lakmé, L'Oréal Paris, Minimalist",
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _brandPresets.map((brand) {
              final selected =
                  brandController.text.trim().toLowerCase() == brand.toLowerCase();
              return ChoiceChip(
                label: Text(brand, style: const TextStyle(fontSize: 12)),
                selected: selected,
                selectedColor: accentColor.withValues(alpha: 0.14),
                onSelected: (_) {
                  brandController.text = brand;
                  onChanged?.call();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Shade name + Hex swatch
          Row(
            children: [
              Expanded(
                flex: 3,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Shade / Variant Name'),
                    const SizedBox(height: 6),
                    _inputField(
                      fieldKey: const ValueKey('cosmetics_shade_field'),
                      controller: shadeNameController,
                      hint: 'e.g. 220 Warm Vanilla, Ruby Woo',
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Swatch Hex'),
                    const SizedBox(height: 6),
                    _inputField(
                      fieldKey: const ValueKey('cosmetics_shade_hex_field'),
                      controller: shadeHexController,
                      hint: '#B91C1C',
                      prefix: Padding(
                        padding: const EdgeInsets.only(left: 10, right: 6),
                        child: Container(
                          width: 16,
                          height: 16,
                          decoration: BoxDecoration(
                            color: swatchColor ?? const Color(0xFFE2E8F0),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: AppColors.cardBorder,
                              width: 1.2,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            key: const ValueKey('cosmetics_shade_swatch_row'),
            spacing: 8,
            runSpacing: 6,
            children: _shadeSwatches.map((swatch) {
              final hex = swatch.hex;
              final isSelected =
                  shadeHexController.text.trim().toUpperCase() == hex;
              final color = CosmeticsProductMeta.parseHexColor(hex) ??
                  const Color(0xFFBE185D);
              return InkWell(
                borderRadius: BorderRadius.circular(999),
                onTap: () {
                  shadeHexController.text = hex;
                  if (shadeNameController.text.trim().isEmpty) {
                    shadeNameController.text = swatch.name;
                  }
                  onChanged?.call();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(
                      color: isSelected ? accentColor : AppColors.cardBorder,
                      width: isSelected ? 1.5 : 1,
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 12,
                        height: 12,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 5),
                      Text(
                        swatch.name,
                        style: const TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Pack size
          _label('Pack Size (ml / g)'),
          const SizedBox(height: 6),
          _inputField(
            fieldKey: const ValueKey('cosmetics_pack_size_field'),
            controller: packSizeController,
            hint: 'e.g. 30 ml, 50 ml, 4.2 g',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _packSizePresets.map((size) {
              final selected =
                  packSizeController.text.trim().toLowerCase() ==
                      size.toLowerCase();
              return ChoiceChip(
                label: Text(size, style: const TextStyle(fontSize: 12)),
                selected: selected,
                selectedColor: accentColor.withValues(alpha: 0.14),
                onSelected: (_) {
                  packSizeController.text = size;
                  onChanged?.call();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Skin / Hair type
          _label('Skin / Hair Type or Finish'),
          const SizedBox(height: 6),
          _inputField(
            fieldKey: const ValueKey('cosmetics_skin_type_field'),
            controller: skinOrHairTypeController,
            hint: 'e.g. Oily / Acne, Dry Skin, Matte Finish',
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: _skinTypePresets.map((type) {
              final selected =
                  skinOrHairTypeController.text.trim().toLowerCase() ==
                      type.toLowerCase();
              return ChoiceChip(
                label: Text(type, style: const TextStyle(fontSize: 12)),
                selected: selected,
                selectedColor: accentColor.withValues(alpha: 0.14),
                onSelected: (_) {
                  skinOrHairTypeController.text = type;
                  onChanged?.call();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // PAO months
          _label('PAO (Period After Opening)'),
          const SizedBox(height: 6),
          Wrap(
            key: const ValueKey('cosmetics_pao_chips'),
            spacing: 8,
            runSpacing: 6,
            children: _paoPresets.map((pao) {
              final selected = selectedPaoMonths.trim().toUpperCase() == pao;
              return ChoiceChip(
                label: Text(pao, style: const TextStyle(fontSize: 12.5)),
                selected: selected,
                selectedColor: accentColor.withValues(alpha: 0.16),
                onSelected: (_) {
                  onPaoSelected(selected ? '' : pao);
                  onChanged?.call();
                },
              );
            }).toList(),
          ),
          const SizedBox(height: 14),

          // Supplier / Distributor
          _label('Brand Distributor / Supplier'),
          const SizedBox(height: 6),
          _inputField(
            fieldKey: const ValueKey('cosmetics_supplier_field'),
            controller: supplierController,
            hint: 'e.g. GlowDistributors India, HUL Beauty Supply',
          ),
        ],
      ),
    );
  }

  Widget _label(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.textPrimary,
      ),
    );
  }

  Widget _inputField({
    required Key fieldKey,
    required TextEditingController controller,
    required String hint,
    Widget? prefix,
  }) {
    return TextField(
      key: fieldKey,
      controller: controller,
      onChanged: (_) => onChanged?.call(),
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w500,
        color: AppColors.textPrimary,
      ),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(
          fontSize: 13.5,
          color: AppColors.textTertiary,
        ),
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        prefixIcon: prefix,
        prefixIconConstraints: prefix == null
            ? null
            : const BoxConstraints(minWidth: 28, minHeight: 28),
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 11,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: accentColor, width: 1.5),
        ),
      ),
    );
  }
}
