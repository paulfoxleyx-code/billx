import 'package:flutter/material.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/utils/quantity_formatter.dart';

/// Prompts the user to enter an exact quantity (supporting 3-decimal weights /
/// measures like `0.75 kg` when [allowFractional] is `true`).
///
/// Returns the entered quantity in milli-units (`1.000 = 1000`), or `null` if
/// cancelled. Entering `0` clears the line item from the bill.
Future<int?> showDecimalQuantityDialog(
  BuildContext context, {
  required String itemName,
  required String unit,
  required int currentMilli,
  int? maxAvailableMilli,
  bool allowFractional = true,
}) {
  return showDialog<int>(
    context: context,
    builder: (ctx) => _DecimalQuantityDialog(
      itemName: itemName,
      unit: unit,
      currentMilli: currentMilli,
      maxAvailableMilli: maxAvailableMilli,
      allowFractional: allowFractional,
    ),
  );
}

class _DecimalQuantityDialog extends StatefulWidget {
  final String itemName;
  final String unit;
  final int currentMilli;
  final int? maxAvailableMilli;
  final bool allowFractional;

  const _DecimalQuantityDialog({
    required this.itemName,
    required this.unit,
    required this.currentMilli,
    this.maxAvailableMilli,
    required this.allowFractional,
  });

  @override
  State<_DecimalQuantityDialog> createState() => _DecimalQuantityDialogState();
}

class _DecimalQuantityDialogState extends State<_DecimalQuantityDialog> {
  late final TextEditingController _controller;
  String? _errorText;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(
      text: widget.currentMilli > 0
          ? QuantityFormatter.formatMilli(widget.currentMilli)
          : '',
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _submit() {
    final parsed = QuantityFormatter.tryParseMilli(
      _controller.text,
      allowFractional: widget.allowFractional,
    );
    if (parsed == null || parsed < 0) {
      setState(() {
        _errorText = widget.allowFractional
            ? 'Enter a valid quantity (e.g. 0.75)'
            : 'Enter a whole number quantity';
      });
      return;
    }
    if (widget.maxAvailableMilli != null && parsed > widget.maxAvailableMilli!) {
      setState(() {
        _errorText =
            'Only ${QuantityFormatter.formatMilli(widget.maxAvailableMilli!)} ${widget.unit} in stock';
      });
      return;
    }
    Navigator.of(context).pop(parsed);
  }

  @override
  Widget build(BuildContext context) {
    final presets = widget.allowFractional
        ? const [250, 500, 750, 1000, 1500, 2000]
        : const [1000, 2000, 5000, 10000];

    return AlertDialog(
      title: Text(
        widget.itemName,
        maxLines: 2,
        overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (widget.maxAvailableMilli != null) ...[
            Text(
              'In stock: ${QuantityFormatter.formatMilli(widget.maxAvailableMilli!)} ${widget.unit}',
              style: const TextStyle(
                fontSize: 12,
                color: AppColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 10),
          ],
          TextField(
            controller: _controller,
            autofocus: true,
            keyboardType: TextInputType.numberWithOptions(
              decimal: widget.allowFractional,
            ),
            decoration: InputDecoration(
              labelText: 'Quantity (${widget.unit})',
              hintText: widget.allowFractional ? 'e.g. 0.75' : 'e.g. 2',
              errorText: _errorText,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
              ),
              isDense: true,
            ),
            onChanged: (_) {
              if (_errorText != null) setState(() => _errorText = null);
            },
            onSubmitted: (_) => _submit(),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: presets.map((milli) {
              final disabled = widget.maxAvailableMilli != null &&
                  milli > widget.maxAvailableMilli!;
              final label = '${QuantityFormatter.formatMilli(milli)} ${widget.unit}';
              return ActionChip(
                label: Text(
                  label,
                  style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                ),
                onPressed: disabled
                    ? null
                    : () {
                        _controller.text = QuantityFormatter.formatMilli(milli);
                        if (_errorText != null) {
                          setState(() => _errorText = null);
                        }
                      },
              );
            }).toList(),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        ElevatedButton(
          onPressed: _submit,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
          ),
          child: const Text('Apply'),
        ),
      ],
    );
  }
}
