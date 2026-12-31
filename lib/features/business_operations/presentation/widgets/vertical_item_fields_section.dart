import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../domain/entities/business_vertical_spec.dart';

/// Shared industry-specific item/service specification card used on both
/// [AddProductPage] and [EditProductPage] for every non-Cosmetics vertical.
class VerticalItemFieldsSection extends StatefulWidget {
  final BusinessVerticalSpec spec;
  final Map<String, String> values;
  final int syncRevision;
  final void Function(String key, String value) onChanged;

  const VerticalItemFieldsSection({
    super.key,
    required this.spec,
    required this.values,
    required this.onChanged,
    this.syncRevision = 0,
  });

  @override
  State<VerticalItemFieldsSection> createState() =>
      _VerticalItemFieldsSectionState();
}

class _VerticalItemFieldsSectionState extends State<VerticalItemFieldsSection> {
  final Map<String, TextEditingController> _controllers = {};

  @override
  void initState() {
    super.initState();
    _syncControllers();
  }

  @override
  void didUpdateWidget(covariant VerticalItemFieldsSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spec.key != widget.spec.key ||
        oldWidget.syncRevision != widget.syncRevision) {
      _syncControllers();
    }
  }

  void _syncControllers() {
    final activeKeys = widget.spec.itemFields.map((f) => f.key).toSet();
    final stale =
        _controllers.keys.where((k) => !activeKeys.contains(k)).toList();
    for (final k in stale) {
      _controllers.remove(k)?.dispose();
    }
    for (final field in widget.spec.itemFields) {
      final text = widget.values[field.key] ?? '';
      final existing = _controllers[field.key];
      if (existing == null) {
        _controllers[field.key] = TextEditingController(text: text);
      } else if (existing.text != text) {
        existing.text = text;
      }
    }
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.spec.itemFields.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      key: ValueKey('vertical_item_fields_section_${widget.spec.key}'),
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: widget.spec.accentSoftBg,
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: widget.spec.accentBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(widget.spec.hubIcon, size: 18, color: widget.spec.accentColor),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      widget.spec.itemSectionTitle,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      widget.spec.displayName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: widget.spec.accentColor,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < widget.spec.itemFields.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            _buildField(widget.spec.itemFields[i]),
          ],
        ],
      ),
    );
  }

  Widget _buildField(VerticalFieldDef field) {
    if (field.type == VerticalFieldType.choice && field.options.isNotEmpty) {
      final current = (widget.values[field.key] ?? '').trim();
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            field.label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: field.options.map((option) {
              final selected = current == option;
              return ChoiceChip(
                key: ValueKey('vertical_choice_${field.key}_$option'),
                label: Text(option),
                selected: selected,
                selectedColor: widget.spec.accentColor.withValues(alpha: 0.14),
                backgroundColor: Colors.white,
                labelStyle: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: selected
                      ? widget.spec.accentColor
                      : AppColors.textPrimary,
                ),
                side: BorderSide(
                  color: selected
                      ? widget.spec.accentColor
                      : AppColors.cardBorder,
                ),
                onSelected: (_) {
                  final next = selected ? '' : option;
                  _controllers[field.key]?.text = next;
                  widget.onChanged(field.key, next);
                },
              );
            }).toList(),
          ),
        ],
      );
    }

    final controller =
        _controllers.putIfAbsent(field.key, () => TextEditingController());
    return TextField(
      key: ValueKey('vertical_item_field_${field.key}'),
      controller: controller,
      keyboardType: field.type == VerticalFieldType.integer
          ? TextInputType.number
          : (field.type == VerticalFieldType.multiline
              ? TextInputType.multiline
              : TextInputType.text),
      inputFormatters: field.type == VerticalFieldType.integer
          ? [FilteringTextInputFormatter.digitsOnly]
          : null,
      maxLines: field.type == VerticalFieldType.multiline ? 3 : 1,
      decoration: InputDecoration(
        labelText: field.label,
        hintText: field.hint,
        filled: true,
        fillColor: Colors.white,
        isDense: true,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: const BorderSide(color: AppColors.cardBorder),
        ),
      ),
      onChanged: (v) => widget.onChanged(field.key, v),
    );
  }
}
