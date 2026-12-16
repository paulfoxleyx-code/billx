import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:intl/intl.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_dimensions.dart';
import '../../../../core/constants/app_text_styles.dart';
import '../../../../core/di/injection_container.dart';
import '../../../../core/responsive/responsive_layout.dart';
import '../../../../core/responsive/screen_size.dart';
import '../../../../core/utils/quantity_formatter.dart';
import '../../../../core/widgets/common_app_bar.dart';
import '../../../../core/widgets/responsive_bottom_bar.dart';
import '../../../account/domain/entities/inventory_capabilities.dart';
import '../../../account/presentation/utils/inventory_capabilities_helper.dart';
import '../../domain/entities/product_batch_item.dart';
import '../../domain/entities/product_item.dart';
import '../../domain/entities/shrinkage_reason.dart';
import '../bloc/products_bloc.dart';
import '../bloc/products_event.dart';
import 'stock_updated_page.dart';

class AdjustStockPage extends StatefulWidget {
  final ProductItem product;

  const AdjustStockPage({
    super.key,
    required this.product,
  });

  @override
  State<AdjustStockPage> createState() => _AdjustStockPageState();
}

class _AdjustStockPageState extends State<AdjustStockPage> {
  late final TextEditingController _typeController;
  late final TextEditingController _quantityController;
  late final TextEditingController _reasonController;
  late final TextEditingController _referenceController;
  late final TextEditingController _batchNumberController;
  late final TextEditingController _unitCostController;
  bool _isRemoving = false;
  String? _errorMessage;
  StockAdjustmentReasonCode? _selectedReasonCode;
  DateTime? _batchExpiryDate;
  String? _selectedBatchId;
  List<ProductBatchItem> _batches = const [];

  @override
  void initState() {
    super.initState();
    _typeController = TextEditingController(text: 'Add stock');
    _quantityController = TextEditingController();
    _reasonController = TextEditingController();
    _referenceController = TextEditingController();
    _batchNumberController = TextEditingController();
    _unitCostController = TextEditingController(
      text: widget.product.costPrice != null
          ? (widget.product.costPrice!.truncateToDouble() ==
                  widget.product.costPrice!
              ? widget.product.costPrice!.toInt().toString()
              : widget.product.costPrice!.toStringAsFixed(2))
          : '',
    );
    _quantityController.addListener(_refresh);
    _loadBatches();
  }

  Future<void> _loadBatches() async {
    try {
      final list = await InjectionContainer.getProductBatchesUseCase(
        widget.product.id,
      );
      if (!mounted) return;
      setState(() => _batches = list.where((b) => b.quantityMilli > 0).toList());
    } catch (_) {}
  }

  @override
  void dispose() {
    _typeController.dispose();
    _quantityController.dispose();
    _reasonController.dispose();
    _referenceController.dispose();
    _batchNumberController.dispose();
    _unitCostController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    tryReadOnboardingPreferences(context, listen: true);
    final isDesktopTablet = !context.isMobile;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: isDesktopTablet
          ? CommonAppBar(
              title: 'Adjust Stock',
              subtitle: widget.product.name,
              showBackButton: true,
              backgroundColor: AppColors.background,
            )
          : null,
      body: SafeArea(
        top: !isDesktopTablet,
        child: ResponsiveLayout(
          mobile: (context) => _buildContent(isDesktop: false, isMobile: true),
          tablet: (context) => _buildContent(isDesktop: false, isMobile: false),
          desktop: (context) => _buildContent(isDesktop: true, isMobile: false),
        ),
      ),
      bottomNavigationBar: _buildBottomBar(context),
    );
  }

  Widget _buildContent({required bool isDesktop, required bool isMobile}) {
    final caps = resolveInventoryCapabilities(
      context,
      isServiceItem: widget.product.isService,
      listen: true,
    );
    final allowFractional = caps.allowFractionalQuantities;
    final showReasonChips = _isRemoving && caps.structuredShrinkageReasons;
    final showBatchControls =
        !widget.product.isService && caps.trackExpiryAndBatches;

    final content = SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        isDesktop ? 32 : 20,
        isMobile ? 18 : 24,
        isDesktop ? 32 : 20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isMobile) ...[
            _buildHeader(),
            const SizedBox(height: 28),
          ],
          Text(
            widget.product.formattedStockQuantity,
            style: AppTextStyles.salesHeroAmount.copyWith(
              color: Colors.black,
              fontSize: 38,
              letterSpacing: -1.0,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            '${_capitalizedPluralUnit(widget.product.unit)} currently in stock',
            style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 22),
          if (_errorMessage != null) ...[
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(bottom: 16),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.statusOverdueBg,
                borderRadius: AppDimensions.borderRadiusLarge,
              ),
              child: Text(
                _errorMessage!,
                style: AppTextStyles.cardSubtitle.copyWith(
                  fontSize: 13,
                  color: AppColors.statusOverdueText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
          _fieldLabel('Adjustment type'),
          _field(
            _typeController,
            readOnly: true,
            onTap: _showAdjustmentTypeSheet,
            suffixIcon: const Icon(Icons.arrow_drop_down, color: AppColors.textSecondary),
          ),
          _fieldLabel('Quantity'),
          _field(
            _quantityController,
            hintText: allowFractional
                ? 'Enter quantity (e.g. 0.5 or 10)'
                : 'Enter quantity',
            keyboardType: TextInputType.numberWithOptions(
              decimal: allowFractional,
            ),
          ),
          if (showReasonChips) ...[
            _fieldLabel('Removal / Shrinkage reason'),
            Wrap(
              key: const ValueKey('shrinkage_reason_chips'),
              spacing: 8,
              runSpacing: 8,
              children: StockAdjustmentReasonCode.removalOptions.map((option) {
                final selected = _selectedReasonCode == option;
                return ChoiceChip(
                  key: ValueKey('reason_chip_${option.code}'),
                  label: Text(option.label),
                  selected: selected,
                  onSelected: (_) {
                    setState(() {
                      _selectedReasonCode = option;
                      _reasonController.text = option.label;
                    });
                  },
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
          ],
          _fieldLabel('Reason'),
          _field(
            _reasonController,
            hintText: _isRemoving
                ? 'e.g. Expired, damaged, shrinkage'
                : 'e.g. New stock, damaged, return',
            keyboardType: TextInputType.text,
          ),
          if (showBatchControls && !_isRemoving) ...[
            _buildAddBatchCard(caps),
          ] else if (showBatchControls &&
              _isRemoving &&
              _batches.isNotEmpty) ...[
            _buildRemoveBatchDropdown(),
          ],
          _fieldLabel('Reference / note'),
          _field(
            _referenceController,
            hintText: 'Optional supplier delivery or reference',
            keyboardType: TextInputType.text,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => _saveAdjustment(caps),
          ),
          _summaryRow(
            'Stock after adjustment',
            '${QuantityFormatter.formatMilli(_stockAfterMilli(allowFractional))} ${_pluralUnit(widget.product.unit)}',
          ),
          const SizedBox(height: 8),
          _buildNotice(),
        ],
      ),
    );

    if (!isMobile) {
      return Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: isDesktop ? 860 : 720),
          child: content,
        ),
      );
    }
    return content;
  }

  Widget _buildHeader() {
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
              Text('Adjust Stock', style: AppTextStyles.storeTitle.copyWith(fontSize: 26)),
              const SizedBox(height: 2),
              Text(widget.product.name, style: AppTextStyles.greetingSubtitle),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fieldLabel(String label) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontSize: 15, fontWeight: FontWeight.w500)),
    );
  }

  Widget _field(
    TextEditingController controller, {
    String? hintText,
    bool readOnly = false,
    VoidCallback? onTap,
    Widget? suffixIcon,
    TextInputType? keyboardType,
    TextInputAction? textInputAction,
    ValueChanged<String>? onSubmitted,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 18),
      child: TextField(
        controller: controller,
        readOnly: readOnly,
        onTap: onTap,
        canRequestFocus: !readOnly,
        mouseCursor: readOnly
            ? (onTap != null ? SystemMouseCursors.click : SystemMouseCursors.basic)
            : null,
        textInputAction: textInputAction ?? (readOnly ? null : TextInputAction.next),
        onSubmitted: onSubmitted ?? (readOnly ? null : (_) => FocusScope.of(context).nextFocus()),
        keyboardType: keyboardType ?? const TextInputType.numberWithOptions(decimal: false),
        decoration: InputDecoration(
          hintText: hintText,
          hintStyle: AppTextStyles.cardSubtitle,
          suffixIcon: suffixIcon,
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          enabledBorder: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          focusedBorder: !readOnly
              ? OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusLarge,
                  borderSide: const BorderSide(color: AppColors.primaryBlue, width: 1.5),
                )
              : OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          disabledBorder: OutlineInputBorder(borderRadius: AppDimensions.borderRadiusLarge, borderSide: BorderSide.none),
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 15),
        ),
        style: AppTextStyles.cardSubtitle.copyWith(fontSize: 15),
      ),
    );
  }

  Widget _buildAddBatchCard(InventoryCapabilities caps) {
    return Container(
      key: const ValueKey('adjust_add_batch_card'),
      margin: const EdgeInsets.only(bottom: 18),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: AppDimensions.borderRadiusLarge,
        border: Border.all(color: AppColors.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Batch & Expiry Details (Optional)',
            style: AppTextStyles.cardTitle.copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: 10),
          TextField(
            key: const ValueKey('adjust_batch_number_input'),
            controller: _batchNumberController,
            decoration: InputDecoration(
              labelText: 'Batch / Lot number',
              hintText: 'e.g. LOT-2026-04',
              filled: true,
              fillColor: Colors.white,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              border: OutlineInputBorder(
                borderRadius: AppDimensions.borderRadiusMedium,
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: AppDimensions.borderRadiusMedium,
                borderSide: const BorderSide(color: AppColors.cardBorder),
              ),
            ),
          ),
          const SizedBox(height: 10),
          InkWell(
            key: const ValueKey('adjust_batch_expiry_picker'),
            onTap: () async {
              final now = DateTime.now();
              final picked = await showDatePicker(
                context: context,
                initialDate:
                    _batchExpiryDate ?? now.add(const Duration(days: 30)),
                firstDate: now.subtract(const Duration(days: 365)),
                lastDate: now.add(const Duration(days: 3650)),
              );
              if (picked != null && mounted) {
                setState(() => _batchExpiryDate = picked);
              }
            },
            borderRadius: AppDimensions.borderRadiusMedium,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: AppDimensions.borderRadiusMedium,
                border: Border.all(color: AppColors.cardBorder),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.event_outlined,
                    size: 18,
                    color: AppColors.textSecondary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _batchExpiryDate != null
                          ? 'Expires ${DateFormat('dd MMM yyyy').format(_batchExpiryDate!)}'
                          : 'Set expiry date (optional)',
                      style: AppTextStyles.cardSubtitle.copyWith(
                        color: _batchExpiryDate != null
                            ? AppColors.textPrimary
                            : AppColors.textSecondary,
                      ),
                    ),
                  ),
                  if (_batchExpiryDate != null)
                    IconButton(
                      onPressed: () => setState(() => _batchExpiryDate = null),
                      icon: const Icon(Icons.close, size: 18),
                      padding: EdgeInsets.zero,
                      constraints: const BoxConstraints(),
                    ),
                ],
              ),
            ),
          ),
          if (caps.trackCostAndMargin) ...[
            const SizedBox(height: 10),
            TextField(
              key: const ValueKey('adjust_batch_cost_input'),
              controller: _unitCostController,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              decoration: InputDecoration(
                labelText: 'Batch purchase cost / ${widget.product.unit} (₹)',
                hintText: '0.00',
                filled: true,
                fillColor: Colors.white,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusMedium,
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: AppDimensions.borderRadiusMedium,
                  borderSide: const BorderSide(color: AppColors.cardBorder),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRemoveBatchDropdown() {
    return Container(
      margin: const EdgeInsets.only(bottom: 18),
      child: DropdownButtonFormField<String?>(
        key: const ValueKey('adjust_remove_batch_dropdown'),
        isExpanded: true,
        initialValue: _selectedBatchId,
        decoration: InputDecoration(
          labelText: 'Deduct from batch',
          filled: true,
          fillColor: AppColors.searchBarBg,
          border: OutlineInputBorder(
            borderRadius: AppDimensions.borderRadiusMedium,
            borderSide: const BorderSide(color: AppColors.cardBorder),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: AppDimensions.borderRadiusMedium,
            borderSide: const BorderSide(color: AppColors.cardBorder),
          ),
        ),
        items: [
          const DropdownMenuItem<String?>(
            value: null,
            child: Text(
              'Auto (FEFO — earliest expiry first)',
              overflow: TextOverflow.ellipsis,
            ),
          ),
          ..._batches.map((b) {
            final expStr = b.expiryDate != null
                ? ' · Exp ${DateFormat('d MMM yy').format(b.expiryDate!)}'
                : '';
            return DropdownMenuItem<String?>(
              value: b.id,
              child: Text(
                '${b.batchNumber} (${b.formattedQuantity} ${widget.product.unit})$expStr',
                overflow: TextOverflow.ellipsis,
              ),
            );
          }),
        ],
        onChanged: (val) => setState(() => _selectedBatchId = val),
      ),
    );
  }

  Future<void> _showAdjustmentTypeSheet() async {
    final selected = await showModalBottomSheet<bool>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.add_circle_outline, color: Color(0xFF16A34A)),
              title: const Text('Add stock'),
              subtitle: const Text('Purchase replenishment, opening balance, or return'),
              trailing: !_isRemoving ? const Icon(Icons.check, color: AppColors.primaryBlue) : null,
              onTap: () => Navigator.of(sheetCtx).pop(false),
            ),
            ListTile(
              leading: const Icon(Icons.remove_circle_outline, color: AppColors.statusOverdueText),
              title: const Text('Remove stock'),
              subtitle: const Text('Damaged, expired, lost, or manual write-off'),
              trailing: _isRemoving ? const Icon(Icons.check, color: AppColors.primaryBlue) : null,
              onTap: () => Navigator.of(sheetCtx).pop(true),
            ),
          ],
        ),
      ),
    );
    if (selected != null && mounted) {
      setState(() {
        _isRemoving = selected;
        _typeController.text = selected ? 'Remove stock' : 'Add stock';
        _errorMessage = null;
        _selectedReasonCode = null;
        _selectedBatchId = null;
      });
    }
  }

  Widget _summaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(top: 2, bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(label, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w400))),
          Text(value, style: AppTextStyles.cardTitle.copyWith(fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }

  Widget _buildNotice() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
      decoration: BoxDecoration(color: AppColors.statusPendingBg, borderRadius: AppDimensions.borderRadiusLarge),
      child: Text('Stock adjustments are kept in the product activity history.', style: AppTextStyles.cardSubtitle.copyWith(fontSize: 13)),
    );
  }

  void _saveAdjustment(InventoryCapabilities caps) {
    final qtyMilli = QuantityFormatter.tryParseMilli(
      _quantityController.text.trim(),
      allowFractional: caps.allowFractionalQuantities,
    );
    if (qtyMilli == null || qtyMilli <= 0) {
      setState(() {
        _errorMessage = 'Please enter a quantity greater than 0.';
      });
      return;
    }

    final deltaMilli = _isRemoving ? -qtyMilli : qtyMilli;
    final prevMilli = widget.product.effectiveStockMilli;
    final nextMilli = prevMilli + deltaMilli;
    if (!widget.product.isService && nextMilli < 0) {
      setState(() {
        _errorMessage =
            'Cannot remove ${QuantityFormatter.formatMilli(qtyMilli)} ${_pluralUnit(widget.product.unit)}; only ${widget.product.formattedStockQuantity} in stock.';
      });
      return;
    }

    final reasonText = _reasonController.text.trim().isNotEmpty
        ? _reasonController.text.trim()
        : (_isRemoving ? 'Stock removed' : 'New stock');
    final noteText = _referenceController.text.trim();
    final parsedCost = double.tryParse(_unitCostController.text.trim());
    final resolvedCode = _selectedReasonCode?.code ??
        (_isRemoving
            ? StockAdjustmentReasonCode.other.code
            : StockAdjustmentReasonCode.purchaseRestock.code);
    final nextInt = QuantityFormatter.toLegacyInt(
      nextMilli,
      minimumOneIfPositive: true,
    );
    final updatedProduct = widget.product.copyWith(
      stockQuantity: nextInt,
      stockMilli: nextMilli,
      costPrice: !_isRemoving && parsedCost != null
          ? parsedCost
          : widget.product.costPrice,
    );

    try {
      context.read<ProductsBloc>().add(
            AdjustStockEvent(
              productId: widget.product.id,
              delta: QuantityFormatter.toLegacyInt(deltaMilli),
              deltaMilli: deltaMilli,
              reason: reasonText,
              reasonCode: resolvedCode,
              note: noteText.isEmpty ? null : noteText,
              batchId: _isRemoving ? _selectedBatchId : null,
              batchNumber: !_isRemoving &&
                      _batchNumberController.text.trim().isNotEmpty
                  ? _batchNumberController.text.trim()
                  : null,
              expiryDate: !_isRemoving ? _batchExpiryDate : null,
              unitCost: !_isRemoving ? parsedCost : null,
            ),
          );
    } catch (_) {}

    final unitLabel = _pluralUnit(widget.product.unit);
    final formattedDate = DateFormat('d MMM yyyy').format(DateTime.now());
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => StockUpdatedPage(
          product: updatedProduct,
          productName: updatedProduct.name,
          availableStock: nextInt,
          availableStockMilli: nextMilli,
          stockUnit: unitLabel,
          previousStock: widget.product.stockQuantity,
          previousStockMilli: prevMilli,
          stockAdded: QuantityFormatter.toLegacyInt(deltaMilli),
          stockDeltaMilli: deltaMilli,
          reason: noteText.isEmpty ? reasonText : '$reasonText · $noteText',
          date: formattedDate,
        ),
      ),
    );
  }

  Widget _buildBottomBar(BuildContext context) {
    final caps = resolveInventoryCapabilities(
      context,
      isServiceItem: widget.product.isService,
      listen: false,
    );
    return ResponsiveBottomBar(
      child: SizedBox(
        width: double.infinity,
        height: 56,
        child: ElevatedButton(
          onPressed: () => _saveAdjustment(caps),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            shape: RoundedRectangleBorder(borderRadius: AppDimensions.borderRadiusLarge),
          ),
          child: Text('Save Stock', style: AppTextStyles.actionButtonText.copyWith(color: Colors.white, fontSize: 16)),
        ),
      ),
    );
  }

  int _stockAfterMilli(bool allowFractional) {
    final qtyMilli = QuantityFormatter.tryParseMilli(
          _quantityController.text.trim(),
          allowFractional: allowFractional,
        ) ??
        0;
    final deltaMilli = _isRemoving ? -qtyMilli : qtyMilli;
    final raw = widget.product.effectiveStockMilli + deltaMilli;
    return raw < 0 ? 0 : raw;
  }

  String _pluralUnit(String unit) {
    final u = unit.trim();
    if (u.isEmpty) return 'units';
    final lower = u.toLowerCase();
    if (lower.endsWith('s')) return lower;
    if (lower == 'box') return 'boxes';
    return '${lower}s';
  }

  String _capitalizedPluralUnit(String unit) {
    final plural = _pluralUnit(unit);
    return '${plural[0].toUpperCase()}${plural.substring(1)}';
  }

  void _refresh() {
    setState(() {
      if (_errorMessage != null) _errorMessage = null;
    });
  }
}
