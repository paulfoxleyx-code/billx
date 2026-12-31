import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../domain/entities/product_item.dart';

/// Quick restock dialog opened from the Catalogue section of [ProductsPage].
///
/// Offers suggested add-count options as well as a **Custom** option that lets
/// the user enter an arbitrary stock quantity to add to the product's current stock.
class QuickAddStockDialog extends StatefulWidget {
  final ProductItem product;
  final bool allowFractional;

  const QuickAddStockDialog({
    super.key,
    required this.product,
    this.allowFractional = false,
  });

  /// Shows the quick add-stock dialog and returns the selected quantity in
  /// milli-units (`1000 = 1.0`), or `null` if dismissed.
  static Future<int?> show(
    BuildContext context, {
    required ProductItem product,
    bool allowFractional = false,
  }) {
    return showDialog<int>(
      context: context,
      builder: (_) => QuickAddStockDialog(
        product: product,
        allowFractional: allowFractional,
      ),
    );
  }

  @override
  State<QuickAddStockDialog> createState() => _QuickAddStockDialogState();
}

class _QuickAddStockDialogState extends State<QuickAddStockDialog> {
  static const List<int> _defaultCounts = [1, 5, 10, 25, 50, 100];

  int? _selectedPresetCount;
  bool _isCustomMode = false;
  late final TextEditingController _customController;
  late final FocusNode _customFocusNode;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _customController = TextEditingController();
    _customFocusNode = FocusNode();
  }

  @override
  void dispose() {
    _customController.dispose();
    _customFocusNode.dispose();
    super.dispose();
  }

  String _pluralUnit(String unit) {
    final lower = unit.trim().toLowerCase();
    if (lower.isEmpty) return 'units';
    if (lower == 'box') return 'boxes';
    if (lower.endsWith('s')) return unit;
    return '${unit}s';
  }

  int? get _activeDeltaMilli {
    if (_isCustomMode) {
      final parsed = QuantityFormatter.tryParseMilli(
        _customController.text,
        allowFractional: widget.allowFractional,
      );
      if (parsed == null || parsed <= 0) return null;
      return parsed;
    }
    final preset = _selectedPresetCount;
    if (preset == null || preset <= 0) return null;
    return preset * QuantityFormatter.scale;
  }

  void _selectPreset(int count) {
    FocusScope.of(context).unfocus();
    setState(() {
      _isCustomMode = false;
      _selectedPresetCount = count;
      _errorText = null;
    });
  }

  void _enableCustomMode() {
    setState(() {
      _isCustomMode = true;
      _selectedPresetCount = null;
      _errorText = null;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _customFocusNode.requestFocus();
      }
    });
  }

  void _submit() {
    final deltaMilli = _activeDeltaMilli;
    if (deltaMilli == null || deltaMilli <= 0) {
      setState(() {
        _errorText = _isCustomMode
            ? 'Enter a valid quantity greater than 0.'
            : 'Choose a count or tap Custom to enter a quantity.';
      });
      return;
    }
    Navigator.of(context).pop(deltaMilli);
  }

  @override
  Widget build(BuildContext context) {
    final unitPlural = _pluralUnit(widget.product.unit);
    final deltaMilli = _activeDeltaMilli;
    final currentMilli = widget.product.effectiveStockMilli;
    final newMilli =
        deltaMilli != null ? currentMilli + deltaMilli : currentMilli;
    final currentLabel =
        '${widget.product.formattedStockQuantity} $unitPlural';
    final newLabel = '${QuantityFormatter.formatMilli(newMilli)} $unitPlural';
    final deltaLabel =
        deltaMilli != null ? QuantityFormatter.formatMilli(deltaMilli) : null;

    return Dialog(
      backgroundColor: AppColors.background,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(
                      Icons.add_box_outlined,
                      color: AppColors.primaryBlue,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Add Stock',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          widget.product.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    color: AppColors.textSecondary,
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Close',
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                decoration: BoxDecoration(
                  color: widget.product.isOutOfStock
                      ? AppColors.statusOverdueBg
                      : widget.product.isLowStockWarning
                          ? AppColors.statusPendingBg
                          : const Color(0xFFF8FAFC),
                  borderRadius: AppDimensions.borderRadiusLarge,
                  border: Border.all(
                    color: widget.product.isOutOfStock
                        ? const Color(0xFFFECACA)
                        : widget.product.isLowStockWarning
                            ? const Color(0xFFFDE68A)
                            : AppColors.cardBorder,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Current stock',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            currentLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: widget.product.isOutOfStock
                                  ? AppColors.statusOverdueText
                                  : AppColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (deltaMilli != null) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              'After adding +$deltaLabel',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primaryBlue,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              newLabel,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.end,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF047857),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                'Suggested counts to add',
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ..._defaultCounts.map((count) {
                    final selected =
                        !_isCustomMode && _selectedPresetCount == count;
                    return ChoiceChip(
                      key: ValueKey('quick_add_stock_preset_$count'),
                      label: Text('+$count'),
                      selected: selected,
                      onSelected: (_) => _selectPreset(count),
                      showCheckmark: false,
                      selectedColor: AppColors.primaryBlue,
                      backgroundColor: const Color(0xFFF8FAFC),
                      side: BorderSide(
                        color: selected
                            ? AppColors.primaryBlue
                            : AppColors.cardBorder,
                      ),
                      labelStyle: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 13.5,
                        color: selected ? Colors.white : AppColors.textPrimary,
                      ),
                    );
                  }),
                  ChoiceChip(
                    key: const ValueKey('quick_add_stock_custom_option'),
                    avatar: Icon(
                      Icons.edit_outlined,
                      size: 16,
                      color:
                          _isCustomMode ? Colors.white : AppColors.primaryBlue,
                    ),
                    label: const Text('Custom'),
                    selected: _isCustomMode,
                    onSelected: (_) => _enableCustomMode(),
                    showCheckmark: false,
                    selectedColor: AppColors.primaryBlue,
                    backgroundColor: const Color(0xFFEFF6FF),
                    side: BorderSide(
                      color: _isCustomMode
                          ? AppColors.primaryBlue
                          : const Color(0xFFBFDBFE),
                    ),
                    labelStyle: TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 13.5,
                      color:
                          _isCustomMode ? Colors.white : AppColors.primaryBlue,
                    ),
                  ),
                ],
              ),
              if (_isCustomMode) ...[
                const SizedBox(height: 16),
                const Text(
                  'Enter custom stock quantity',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 8),
                TextField(
                  key: const ValueKey('quick_add_stock_custom_field'),
                  controller: _customController,
                  focusNode: _customFocusNode,
                  keyboardType: TextInputType.numberWithOptions(
                    decimal: widget.allowFractional,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(
                      widget.allowFractional
                          ? RegExp(r'^\d*\.?\d{0,3}')
                          : RegExp(r'\d'),
                    ),
                  ],
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _submit(),
                  onChanged: (_) {
                    if (_errorText != null || _isCustomMode) {
                      setState(() => _errorText = null);
                    }
                  },
                  decoration: InputDecoration(
                    hintText: widget.allowFractional
                        ? 'e.g. 12 or 2.5'
                        : 'e.g. 15',
                    suffixText: unitPlural,
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                      borderSide: const BorderSide(color: AppColors.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: AppDimensions.borderRadiusLarge,
                      borderSide: const BorderSide(
                        color: AppColors.primaryBlue,
                        width: 1.5,
                      ),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                  ),
                ),
              ],
              if (_errorText != null) ...[
                const SizedBox(height: 10),
                Text(
                  _errorText!,
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: AppColors.statusOverdueText,
                  ),
                ),
              ],
              const SizedBox(height: 20),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: OutlinedButton.styleFrom(
                        foregroundColor: AppColors.textPrimary,
                        side: const BorderSide(color: AppColors.cardBorder),
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppDimensions.borderRadiusLarge,
                        ),
                      ),
                      child: const Text(
                        'Cancel',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    flex: 2,
                    child: ElevatedButton.icon(
                      key: const ValueKey('quick_add_stock_confirm_btn'),
                      onPressed: _submit,
                      icon: const Icon(Icons.add_rounded, size: 18),
                      label: Text(
                        deltaLabel != null
                            ? 'Add +$deltaLabel'
                            : 'Add Stock',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primaryBlue,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 13),
                        shape: RoundedRectangleBorder(
                          borderRadius: AppDimensions.borderRadiusLarge,
                        ),
                        elevation: 0,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
